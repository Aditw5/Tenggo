import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../firebase_options.dart';
import '../domain/app_user.dart';
import '../domain/user_profile.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this._apiClient);

  static const _devSessionKey = 'tenggo.dev_session_active';
  static const _transientFirestoreCodes = {
    'aborted',
    'deadline-exceeded',
    'unavailable',
  };

  final ApiClient _apiClient;
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  bool _firebaseReady = false;
  bool _googleInitialized = false;

  bool get firebaseReady => _firebaseReady;
  firebase_auth.FirebaseAuth get _auth => firebase_auth.FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _firebaseReady = true;
      await _initializeGoogle();
    } catch (_) {
      _firebaseReady = false;
    }
    return _firebaseReady;
  }

  Future<AuthSession?> restoreSession() async {
    if (!_firebaseReady) {
      if (kDebugMode && await _preferences.getBool(_devSessionKey) == true) {
        return signInAsDev();
      }
      return null;
    }

    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      if (kDebugMode && await _preferences.getBool(_devSessionKey) == true) {
        return signInAsDev();
      }
      return null;
    }

    await currentUser.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) {
      return null;
    }

    return _sessionFromFirebaseUser(refreshedUser, forceRefresh: true);
  }

  Future<AuthSession> signInWithGoogle() async {
    if (!_firebaseReady) {
      throw StateError('Firebase belum dikonfigurasi. Gunakan mode dev lokal.');
    }

    await _initializeGoogle();
    final account = await GoogleSignIn.instance.authenticate();
    final googleAuth = account.authentication;
    final credential = firebase_auth.GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );
    final userCredential = await firebase_auth.FirebaseAuth.instance
        .signInWithCredential(credential);
    final idToken = await userCredential.user?.getIdToken();

    if (idToken == null) {
      throw StateError('Firebase ID token tidak tersedia.');
    }

    await _preferences.remove(_devSessionKey);

    final user = await _syncUser({'idToken': idToken});
    final profile = await _ensureUserProfile(userCredential.user!, user);
    return AuthSession(
      user: user,
      token: idToken,
      firebaseReady: true,
      profile: profile,
      emailVerified: userCredential.user?.emailVerified ?? true,
      isEmailPasswordUser: _isEmailPasswordUser(userCredential.user),
    );
  }

  Future<AuthSession> registerWithEmailPassword({
    required String displayName,
    required String email,
    required String password,
  }) async {
    return _handleFirebaseAuth(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthFailure('Registrasi gagal. Coba lagi.');
      }

      await firebaseUser.updateDisplayName(displayName.trim());
      await firebaseUser.reload();

      await _preferences.remove(_devSessionKey);
      return _sessionFromFirebaseUser(
        _auth.currentUser ?? firebaseUser,
        forceRefresh: true,
      );
    });
  }

  Future<AuthSession> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    return _handleFirebaseAuth(() async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthFailure('Login gagal. Coba lagi.');
      }

      await _preferences.remove(_devSessionKey);
      return _sessionFromFirebaseUser(firebaseUser, forceRefresh: true);
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _handleFirebaseAuth(() async {
      await _auth.sendPasswordResetEmail(email: email.trim());
    });
  }

  Future<int> requestEmailOtp() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const AuthFailure('Sesi login tidak ditemukan.');
    }
    final idToken = await currentUser.getIdToken();
    if (idToken == null) {
      throw const AuthFailure('Token login tidak tersedia.');
    }
    try {
      final response = await _apiClient
          .dio(token: idToken)
          .post<Map<String, dynamic>>('/auth/email-otp/request');
      return response.data?['retryAfterSeconds'] as int? ?? 60;
    } on DioException catch (error) {
      throw AuthFailure(_apiErrorMessage(error));
    }
  }

  Future<AuthSession> verifyEmailOtp(String code) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const AuthFailure('Sesi login tidak ditemukan.');
    }
    final idToken = await currentUser.getIdToken();
    if (idToken == null) {
      throw const AuthFailure('Token login tidak tersedia.');
    }
    try {
      await _apiClient
          .dio(token: idToken)
          .post<void>('/auth/email-otp/verify', data: {'code': code});
    } on DioException catch (error) {
      throw AuthFailure(_apiErrorMessage(error));
    }
    await currentUser.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null || !refreshedUser.emailVerified) {
      throw const AuthFailure(
        'Verifikasi berhasil, tetapi sesi belum diperbarui. Coba lagi.',
      );
    }
    return _sessionFromFirebaseUser(refreshedUser, forceRefresh: true);
  }

  Future<AuthSession> reloadSession() async {
    final restored = await restoreSession();
    if (restored == null) {
      throw const AuthFailure(
        'Sesi login sudah berakhir. Silakan login ulang.',
      );
    }
    return restored;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _handleFirebaseAuth(() async {
      final currentUser = _auth.currentUser;
      if (currentUser == null || !_isEmailPasswordUser(currentUser)) {
        throw const AuthFailure(
          'Ubah password hanya tersedia untuk akun email/password.',
        );
      }

      final email = currentUser.email;
      if (email == null || email.isEmpty) {
        throw const AuthFailure('Email akun tidak tersedia.');
      }

      final credential = firebase_auth.EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await currentUser.reauthenticateWithCredential(credential);
      await currentUser.updatePassword(newPassword);
    });
  }

  Future<AuthSession> signInAsDev() async {
    if (!kDebugMode) {
      throw const AuthFailure('Mode dev tidak tersedia pada aplikasi rilis.');
    }
    if (_firebaseReady) {
      await _auth.signOut();
      await GoogleSignIn.instance.signOut();
    }
    const token = 'dev:local-user';
    final user = await _syncUser({
      'idToken': token,
      'name': 'Local Dev User',
      'email': 'local-user@dev.local',
    });
    final profile = UserProfile(
      uid: 'local-user',
      email: 'local-user@dev.local',
      displayName: 'Local Dev User',
      isPremium: user.subscriptionPlan == 'PREMIUM',
      premiumType: user.premiumType,
      premiumExpiredAt: user.premiumExpiredAt,
      createdAt: user.createdAt ?? DateTime.now(),
      updatedAt: user.updatedAt ?? DateTime.now(),
    );

    await _preferences.setBool(_devSessionKey, true);
    return AuthSession(
      user: user,
      token: token,
      firebaseReady: _firebaseReady,
      profile: profile,
      emailVerified: true,
    );
  }

  Future<void> signOut() async {
    await _preferences.remove(_devSessionKey);
    if (_firebaseReady) {
      await _auth.signOut();
      await GoogleSignIn.instance.signOut();
    }
  }

  Future<void> deleteAccount({String? password}) async {
    if (!_firebaseReady) {
      throw const AuthFailure(
        'Mode dev lokal tidak bisa menghapus akun Firebase.',
      );
    }

    await _handleFirebaseAuth(() async {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw const AuthFailure('Sesi login tidak ditemukan.');
      }

      await _reauthenticateForDelete(currentUser, password: password);
      final idToken = await currentUser.getIdToken(true);
      if (idToken == null) {
        throw const AuthFailure('Token login tidak tersedia.');
      }

      await _apiClient.dio(token: idToken).delete('/auth/account');
      await _deleteUserFirestoreData(currentUser.uid);
      await currentUser.delete();
      await GoogleSignIn.instance.signOut();
    });
  }

  Future<AppUser> _syncUser(Map<String, dynamic> body) async {
    final response = await _apiClient.dio().post('/auth/sync-user', data: body);
    return AppUser.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthSession> _sessionFromFirebaseUser(
    firebase_auth.User firebaseUser, {
    bool forceRefresh = false,
  }) async {
    final idToken = await firebaseUser.getIdToken(forceRefresh);
    if (idToken == null) {
      throw const AuthFailure('Firebase ID token tidak tersedia.');
    }

    final user = await _syncUser({'idToken': idToken});
    UserProfile profile;
    try {
      profile = await _ensureUserProfile(firebaseUser, user);
    } on FirebaseException catch (error) {
      if (!_transientFirestoreCodes.contains(error.code)) {
        rethrow;
      }
      profile = _profileFromBackend(firebaseUser, user);
    }
    return AuthSession(
      user: user,
      token: idToken,
      firebaseReady: true,
      profile: profile,
      emailVerified: firebaseUser.emailVerified,
      isEmailPasswordUser: _isEmailPasswordUser(firebaseUser),
    );
  }

  Future<UserProfile> _ensureUserProfile(
    firebase_auth.User firebaseUser,
    AppUser backendUser,
  ) async {
    final ref = _firestore.collection('users').doc(firebaseUser.uid);
    final snapshot = await ref.get();
    final existing = snapshot.data() == null
        ? null
        : UserProfile.fromFirestore(snapshot.data()!);
    final profileFromBackend = _profileFromBackend(
      firebaseUser,
      backendUser,
      createdAt: existing?.createdAt,
    );

    if (snapshot.exists) {
      await ref.set({
        'email': profileFromBackend.email,
        'displayName': profileFromBackend.displayName,
        'photoUrl': profileFromBackend.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await ref.set({
        'uid': profileFromBackend.uid,
        'email': profileFromBackend.email,
        'displayName': profileFromBackend.displayName,
        'photoUrl': profileFromBackend.photoUrl,
        'isPremium': false,
        'premiumType': null,
        'premiumExpiredAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final updatedSnapshot = await ref.get();
    final firestoreProfile = updatedSnapshot.data() == null
        ? profileFromBackend
        : UserProfile.fromFirestore(updatedSnapshot.data()!);
    return firestoreProfile.copyWith(
      isPremium: profileFromBackend.isPremium,
      premiumType: profileFromBackend.premiumType,
      premiumExpiredAt: profileFromBackend.premiumExpiredAt,
    );
  }

  UserProfile _profileFromBackend(
    firebase_auth.User firebaseUser,
    AppUser backendUser, {
    DateTime? createdAt,
  }) {
    final displayName = firebaseUser.displayName?.trim().isNotEmpty == true
        ? firebaseUser.displayName!.trim()
        : backendUser.name;
    final premiumActive = backendUser.isPremiumActive;
    return UserProfile(
      uid: firebaseUser.uid,
      email: firebaseUser.email ?? backendUser.email,
      displayName: displayName,
      photoUrl: firebaseUser.photoURL ?? backendUser.photoUrl,
      isPremium: premiumActive,
      premiumType: premiumActive ? backendUser.premiumType ?? 'MONTHLY' : null,
      premiumExpiredAt: premiumActive ? backendUser.premiumExpiredAt : null,
      createdAt: createdAt ?? backendUser.createdAt,
      updatedAt: backendUser.updatedAt,
    );
  }

  Future<void> _deleteUserFirestoreData(String uid) async {
    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(uid);
    batch.delete(userRef);

    for (final collectionName in ['subscriptions', 'purchase_history']) {
      final query = await _firestore
          .collection(collectionName)
          .where('uid', isEqualTo: uid)
          .get();
      for (final doc in query.docs) {
        batch.delete(doc.reference);
      }
    }

    await batch.commit();
  }

  Future<void> _reauthenticateForDelete(
    firebase_auth.User currentUser, {
    String? password,
  }) async {
    if (_isEmailPasswordUser(currentUser)) {
      final email = currentUser.email;
      if (email == null || email.isEmpty) {
        throw const AuthFailure('Email akun tidak tersedia.');
      }
      if (password == null || password.isEmpty) {
        throw const AuthFailure('Masukkan password untuk menghapus akun.');
      }

      await currentUser.reauthenticateWithCredential(
        firebase_auth.EmailAuthProvider.credential(
          email: email,
          password: password,
        ),
      );
      return;
    }

    final providerIds = currentUser.providerData
        .map((provider) => provider.providerId)
        .toSet();
    if (providerIds.contains('google.com')) {
      await _initializeGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final googleAuth = account.authentication;
      await currentUser.reauthenticateWithCredential(
        firebase_auth.GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        ),
      );
    }
  }

  bool _isEmailPasswordUser(firebase_auth.User? user) {
    if (user == null) {
      return false;
    }
    return user.providerData.any(
      (provider) => provider.providerId == 'password',
    );
  }

  Future<T> _handleFirebaseAuth<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on firebase_auth.FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseErrorMessage(error));
    }
  }

  String _firebaseErrorMessage(firebase_auth.FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 8 karakter.';
      case 'requires-recent-login':
        return 'Sesi terlalu lama. Logout lalu login ulang sebelum melanjutkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'network-request-failed':
        return 'Firebase tidak dapat dijangkau. Periksa internet atau DNS perangkat, lalu coba lagi.';
      default:
        return error.message ?? 'Terjadi kesalahan autentikasi.';
    }
  }

  String _apiErrorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
      if (message is List && message.isNotEmpty) {
        return message.first.toString();
      }
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Server Tenggo tidak dapat dijangkau. Periksa koneksi lalu coba lagi.';
    }
    return 'Permintaan tidak dapat diproses. Coba lagi.';
  }

  Future<void> _initializeGoogle() async {
    if (_googleInitialized) {
      return;
    }

    await GoogleSignIn.instance.initialize(
      serverClientId: AppConfig.googleServerClientId.isEmpty
          ? null
          : AppConfig.googleServerClientId,
    );
    _googleInitialized = true;
  }
}
