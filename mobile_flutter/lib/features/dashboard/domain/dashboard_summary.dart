class DashboardSummary {
  const DashboardSummary({
    required this.totalDocuments,
    required this.expiringDocuments,
    required this.activeSubscriptions,
    required this.totalMonthlyCost,
    this.nearestReminderTitle,
    this.nearestReminderDate,
  });

  final int totalDocuments;
  final int expiringDocuments;
  final int activeSubscriptions;
  final double totalMonthlyCost;
  final String? nearestReminderTitle;
  final DateTime? nearestReminderDate;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final reminder = json['nearestReminder'] as Map<String, dynamic>?;
    return DashboardSummary(
      totalDocuments: json['totalDocuments'] as int? ?? 0,
      expiringDocuments: json['expiringDocuments'] as int? ?? 0,
      activeSubscriptions: json['activeSubscriptions'] as int? ?? 0,
      totalMonthlyCost: NumberParser.toDouble(json['totalMonthlyCost']),
      nearestReminderTitle: reminder?['title'] as String?,
      nearestReminderDate: reminder?['remindAt'] == null
          ? null
          : DateTime.parse(reminder!['remindAt'] as String),
    );
  }
}

class NumberParser {
  static double toDouble(Object? value) {
    if (value == null) {
      return 0;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString()) ?? 0;
  }
}
