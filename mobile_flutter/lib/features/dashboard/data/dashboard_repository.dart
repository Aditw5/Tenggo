import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/dashboard_summary.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.watch(apiClientProvider));
});

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((
  ref,
) {
  final token = ref.watch(authControllerProvider).token;
  if (token == null) {
    return Future.value(
      const DashboardSummary(
        totalDocuments: 0,
        expiringDocuments: 0,
        activeSubscriptions: 0,
        totalMonthlyCost: 0,
      ),
    );
  }
  return ref.watch(dashboardRepositoryProvider).summary(token);
});

class DashboardRepository {
  DashboardRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<DashboardSummary> summary(String token) async {
    final response = await _apiClient
        .dio(token: token)
        .get('/dashboard/summary');
    return DashboardSummary.fromJson(response.data as Map<String, dynamic>);
  }
}
