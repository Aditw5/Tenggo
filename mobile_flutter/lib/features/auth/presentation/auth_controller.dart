import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/user_profile.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    return AuthController(ref.watch(authRepositoryProvider));
  },
);

class AuthState {
  const AuthState({
    this.initializing = true,
    this.loading = false,
    this.firebaseReady = false,
    this.user,
    this.token,
    this.profile,
    this.emailVerified = true,
    this.isEmailPasswordUser = false,
    this.error,
    this.message,
  });

  final bool initializing;
  final bool loading;
  final bool firebaseReady;
  final AppUser? user;
  final String? token;
  final UserProfile? profile;
  final bool emailVerified;
  final bool isEmailPasswordUser;
  final String? error;
  final String? message;

  bool get isAuthenticated => user != null && token != null;
  bool get requiresEmailVerification =>
      isAuthenticated && isEmailPasswordUser && !emailVerified;
  bool get isPremium =>
      profile?.isPremiumActive == true || user?.isPremiumActive == true;
  String get planLabel => isPremium ? profile?.planLabel ?? 'PREMIUM' : 'FREE';

  AuthState copyWith({
    bool? initializing,
    bool? loading,
    bool? firebaseReady,
    AppUser? user,
    String? token,
    UserProfile? profile,
    bool? emailVerified,
    bool? isEmailPasswordUser,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
    bool clearSession = false,
  }) {
    return AuthState(
      initializing: initializing ?? this.initializing,
      loading: loading ?? this.loading,
      firebaseReady: firebaseReady ?? this.firebaseReady,
      user: clearSession ? null : user ?? this.user,
      token: clearSession ? null : token ?? this.token,
      profile: clearSession ? null : profile ?? this.profile,
      emailVerified: clearSession ? true : emailVerified ?? this.emailVerified,
      isEmailPasswordUser: clearSession
          ? false
          : isEmailPasswordUser ?? this.isEmailPasswordUser,
      error: clearError ? null : error ?? this.error,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository) : super(const AuthState()) {
    initialize();
  }

  final AuthRepository _repository;

  Future<void> initialize() async {
    final firebaseReady = await _repository.initialize();
    AuthSession? restored;
    String? error;
    if (firebaseReady) {
      try {
        restored = await _repository.restoreSession();
      } catch (restoreError) {
        error = _messageFrom(restoreError);
      }
    }
    state = state.copyWith(
      initializing: false,
      firebaseReady: firebaseReady,
      user: restored?.user,
      token: restored?.token,
      profile: restored?.profile,
      emailVerified: restored?.emailVerified,
      isEmailPasswordUser: restored?.isEmailPasswordUser,
      error: error,
      clearError: error == null,
    );
  }

  Future<void> signInWithGoogle() async {
    await _signIn(_repository.signInWithGoogle);
  }

  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    await _signIn(
      () =>
          _repository.signInWithEmailPassword(email: email, password: password),
    );
  }

  Future<void> registerWithEmailPassword({
    required String displayName,
    required String email,
    required String password,
  }) async {
    await _signIn(
      () => _repository.registerWithEmailPassword(
        displayName: displayName,
        email: email,
        password: password,
      ),
      successMessage: 'Akun berhasil dibuat. Masukkan OTP dari email kamu.',
    );
  }

  Future<void> signInAsDev() async {
    await _signIn(_repository.signInAsDev);
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = state.copyWith(
      clearSession: true,
      clearError: true,
      clearMessage: true,
    );
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _runAction(
      () => _repository.sendPasswordResetEmail(email),
      successMessage: 'Link reset password sudah dikirim.',
    );
  }

  Future<bool> requestEmailOtp() async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      await _repository.requestEmailOtp();
      state = state.copyWith(
        loading: false,
        message: 'Kode OTP sudah dikirim ke email kamu.',
        clearError: true,
      );
      return true;
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
      return false;
    }
  }

  Future<void> verifyEmailOtp(String code) async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      final session = await _repository.verifyEmailOtp(code);
      _applySession(
        session,
        loading: false,
        message: 'Email berhasil diverifikasi.',
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
    }
  }

  Future<void> reloadSession() async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      final session = await _repository.reloadSession();
      _applySession(session, loading: false);
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _runAction(
      () => _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
      successMessage: 'Password berhasil diperbarui.',
    );
  }

  Future<void> deleteAccount({String? password}) async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      await _repository.deleteAccount(password: password);
      state = state.copyWith(
        loading: false,
        clearSession: true,
        clearError: true,
        clearMessage: true,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
    }
  }

  Future<void> _signIn(
    Future<AuthSession> Function() action, {
    String? successMessage,
  }) async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      final session = await action();
      _applySession(session, loading: false, message: successMessage);
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
    }
  }

  Future<void> _runAction(
    Future<void> Function() action, {
    required String successMessage,
  }) async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      await action();
      state = state.copyWith(
        loading: false,
        message: successMessage,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: _messageFrom(error));
    }
  }

  void _applySession(
    AuthSession session, {
    required bool loading,
    String? message,
  }) {
    state = state.copyWith(
      loading: loading,
      user: session.user,
      token: session.token,
      firebaseReady: session.firebaseReady,
      profile: session.profile,
      emailVerified: session.emailVerified,
      isEmailPasswordUser: session.isEmailPasswordUser,
      message: message,
      clearError: true,
    );
  }

  String _messageFrom(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
