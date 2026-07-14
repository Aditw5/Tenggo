import 'package:flutter/material.dart';

class DocumentModel {
  const DocumentModel({
    required this.id,
    required this.name,
    required this.type,
    required this.expiresAt,
    required this.status,
    this.documentNumber,
    this.issuedAt,
    this.notes,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String type;
  final String? documentNumber;
  final DateTime? issuedAt;
  final DateTime expiresAt;
  final String? notes;
  final String? imageUrl;
  final String status;

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? '-',
      type: json['type'] as String? ?? 'OTHER',
      documentNumber: json['documentNumber'] as String?,
      issuedAt: json['issuedAt'] == null
          ? null
          : DateTime.parse(json['issuedAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      notes: json['notes'] as String?,
      imageUrl: json['imageUrl'] as String?,
      status: json['status'] as String? ?? 'ACTIVE',
    );
  }

  bool get isActive => status == 'ACTIVE';

  int get daysLeft {
    final now = DateTime.now();
    return expiresAt.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  IconData get icon {
    return switch (type) {
      'SIM' => Icons.badge_outlined,
      'STNK' => Icons.directions_car_outlined,
      'PASSPORT' => Icons.flight_takeoff_outlined,
      'ATM' => Icons.credit_card_outlined,
      'KTP' => Icons.assignment_ind_outlined,
      'DOMAIN' => Icons.language_outlined,
      'HOSTING' => Icons.dns_outlined,
      'VPS' => Icons.storage_outlined,
      'NETFLIX' => Icons.live_tv_outlined,
      'SPOTIFY' => Icons.music_note_outlined,
      _ => Icons.description_outlined,
    };
  }

  String get typeLabel {
    return switch (type) {
      'PASSPORT' => 'Paspor',
      'OTHER' => 'Lainnya',
      _ => type,
    };
  }
}
