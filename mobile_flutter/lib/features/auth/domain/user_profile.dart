import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    this.isPremium = false,
    this.premiumType,
    this.premiumExpiredAt,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final bool isPremium;
  final String? premiumType;
  final DateTime? premiumExpiredAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isPremiumActive {
    if (!isPremium) {
      return false;
    }
    final expiredAt = premiumExpiredAt;
    return expiredAt == null || expiredAt.isAfter(DateTime.now());
  }

  String get planLabel {
    if (!isPremiumActive) {
      return 'FREE';
    }
    return premiumType == 'YEARLY' ? 'PREMIUM YEARLY' : 'PREMIUM MONTHLY';
  }

  factory UserProfile.fromFirestore(Map<String, dynamic> data) {
    return UserProfile(
      uid: data['uid'] as String? ?? '',
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? 'Tenggo User',
      photoUrl: data['photoUrl'] as String?,
      isPremium: data['isPremium'] as bool? ?? false,
      premiumType: data['premiumType'] as String?,
      premiumExpiredAt: _dateFrom(data['premiumExpiredAt']),
      createdAt: _dateFrom(data['createdAt']),
      updatedAt: _dateFrom(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore({bool includeCreatedAt = false}) {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'isPremium': isPremium,
      'premiumType': premiumType,
      'premiumExpiredAt': premiumExpiredAt,
      if (includeCreatedAt)
        'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
    bool? isPremium,
    String? premiumType,
    DateTime? premiumExpiredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      isPremium: isPremium ?? this.isPremium,
      premiumType: premiumType ?? this.premiumType,
      premiumExpiredAt: premiumExpiredAt ?? this.premiumExpiredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _dateFrom(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is Timestamp) {
      return value.toDate();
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
