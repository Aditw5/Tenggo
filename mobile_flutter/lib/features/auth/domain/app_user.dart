import 'user_profile.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.firebaseUid,
    required this.name,
    required this.email,
    required this.subscriptionPlan,
    this.photoUrl,
    this.premiumType,
    this.premiumExpiredAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String firebaseUid;
  final String name;
  final String email;
  final String subscriptionPlan;
  final String? photoUrl;
  final String? premiumType;
  final DateTime? premiumExpiredAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPremiumActive {
    if (subscriptionPlan != 'PREMIUM') {
      return false;
    }
    final expiredAt = premiumExpiredAt;
    return expiredAt == null || expiredAt.isAfter(DateTime.now());
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      firebaseUid: json['firebaseUid'] as String,
      name: json['name'] as String? ?? 'Tenggo User',
      email: json['email'] as String? ?? '',
      photoUrl: json['photoUrl'] as String?,
      subscriptionPlan: json['subscriptionPlan'] as String? ?? 'FREE',
      premiumType: json['premiumType'] as String?,
      premiumExpiredAt: _dateFrom(json['premiumExpiredAt']),
      createdAt: _dateFrom(json['createdAt']),
      updatedAt: _dateFrom(json['updatedAt']),
    );
  }

  static DateTime? _dateFrom(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
    required this.firebaseReady,
    this.profile,
    this.emailVerified = true,
    this.isEmailPasswordUser = false,
  });

  final AppUser user;
  final String token;
  final bool firebaseReady;
  final UserProfile? profile;
  final bool emailVerified;
  final bool isEmailPasswordUser;
}
