import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);

class NotificationRepository {
  NotificationRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<NotificationRegistration> registerDeviceToken(
    String authToken, {
    bool requestPermission = true,
  }) async {
    if (requestPermission) {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        throw StateError(
          'Izin notifikasi ditolak. Aktifkan dari Pengaturan perangkat.',
        );
      }
    }

    final fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken == null || fcmToken.isEmpty) {
      throw StateError('Token pengingat perangkat belum tersedia.');
    }
    return registerToken(authToken, fcmToken);
  }

  Future<NotificationRegistration> registerToken(
    String authToken,
    String fcmToken,
  ) async {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'unknown',
    };
    final response = await _apiClient
        .dio(token: authToken)
        .post(
          '/notifications/register-token',
          data: {
            'token': fcmToken,
            'platform': platform,
            'deviceName': '${defaultTargetPlatform.name} device',
          },
        );
    return NotificationRegistration.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<List<ReminderItem>> upcoming(String authToken) async {
    final response = await _apiClient
        .dio(token: authToken)
        .get('/reminders/upcoming', queryParameters: {'days': 365});
    return (response.data as List<dynamic>)
        .map((item) => ReminderItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<NotificationLogItem>> logs(String authToken) async {
    final response = await _apiClient
        .dio(token: authToken)
        .get('/notifications/logs');
    return (response.data as List<dynamic>)
        .map(
          (item) => NotificationLogItem.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<NotificationRegistration> deviceStatus(String authToken) async {
    final response = await _apiClient
        .dio(token: authToken)
        .get('/notifications/devices');
    return NotificationRegistration.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<TestNotificationResult> sendTest(
    String authToken, {
    required String title,
    required String body,
  }) async {
    final response = await _apiClient
        .dio(token: authToken)
        .post(
          '/notifications/test',
          data: {'title': title.trim(), 'body': body.trim()},
        );
    return TestNotificationResult.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> markDone(String authToken, String reminderId) async {
    await _apiClient.dio(token: authToken).patch('/reminders/$reminderId/done');
  }
}

class NotificationRegistration {
  const NotificationRegistration({required this.devices});

  final int devices;

  factory NotificationRegistration.fromJson(Map<String, dynamic> json) {
    return NotificationRegistration(
      devices: (json['devices'] as num?)?.toInt() ?? 1,
    );
  }
}

class TestNotificationResult {
  const TestNotificationResult({
    required this.success,
    required this.message,
    required this.sent,
    required this.failed,
  });

  final bool success;
  final String message;
  final int sent;
  final int failed;

  factory TestNotificationResult.fromJson(Map<String, dynamic> json) {
    return TestNotificationResult(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? 'Pengingat tes selesai.',
      sent: (json['sent'] as num?)?.toInt() ?? 0,
      failed: (json['failed'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.title,
    required this.body,
    required this.remindAt,
    required this.dueAt,
    required this.daysBefore,
    this.sentAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime remindAt;
  final DateTime dueAt;
  final int daysBefore;
  final DateTime? sentAt;

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Pengingat Tenggo',
      body: json['body'] as String? ?? '',
      remindAt: DateTime.parse(json['remindAt'] as String).toLocal(),
      dueAt: DateTime.parse(json['dueAt'] as String).toLocal(),
      daysBefore: (json['daysBefore'] as num?)?.toInt() ?? 0,
      sentAt: json['sentAt'] == null
          ? null
          : DateTime.parse(json['sentAt'] as String).toLocal(),
    );
  }
}

class NotificationLogItem {
  const NotificationLogItem({
    required this.id,
    required this.title,
    required this.body,
    required this.status,
    required this.createdAt,
    this.error,
  });

  final String id;
  final String title;
  final String body;
  final String status;
  final DateTime createdAt;
  final String? error;

  factory NotificationLogItem.fromJson(Map<String, dynamic> json) {
    return NotificationLogItem(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Pengingat Tenggo',
      body: json['body'] as String? ?? '',
      status: json['status'] as String? ?? 'SKIPPED',
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      error: json['error'] as String?,
    );
  }
}
