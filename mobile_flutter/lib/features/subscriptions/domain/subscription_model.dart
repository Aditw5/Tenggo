class SubscriptionModel {
  const SubscriptionModel({
    required this.id,
    required this.serviceName,
    required this.monthlyCost,
    required this.nextBillingAt,
    required this.status,
    this.category,
    this.reminderDays = const [],
  });

  final String id;
  final String serviceName;
  final double monthlyCost;
  final DateTime nextBillingAt;
  final String? category;
  final String status;
  final List<int> reminderDays;

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: json['id'] as String,
      serviceName: json['serviceName'] as String? ?? '-',
      monthlyCost: double.tryParse(json['monthlyCost'].toString()) ?? 0,
      nextBillingAt: DateTime.parse(json['nextBillingAt'] as String),
      category: json['category'] as String?,
      status: json['status'] as String? ?? 'ACTIVE',
      reminderDays:
          (json['reminders'] as List<dynamic>? ?? const [])
              .map((item) => (item as Map<String, dynamic>)['daysBefore'])
              .whereType<num>()
              .map((value) => value.toInt())
              .toSet()
              .toList()
            ..sort(),
    );
  }
}
