import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/subscription_model.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(ref.watch(apiClientProvider));
});

final subscriptionsProvider =
    FutureProvider.autoDispose<List<SubscriptionModel>>((ref) {
      final token = ref.watch(authControllerProvider).token;
      if (token == null) {
        return Future.value([]);
      }
      return ref.watch(subscriptionRepositoryProvider).findAll(token);
    });

class SubscriptionRepository {
  SubscriptionRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<SubscriptionModel>> findAll(String token) async {
    final response = await _apiClient.dio(token: token).get('/subscriptions');
    final items = response.data as List<dynamic>;
    return items
        .map((item) => SubscriptionModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> create(String token, Map<String, dynamic> body) async {
    await _apiClient.dio(token: token).post('/subscriptions', data: body);
  }

  Future<void> update(
    String token,
    String id,
    Map<String, dynamic> body,
  ) async {
    await _apiClient.dio(token: token).patch('/subscriptions/$id', data: body);
  }

  Future<void> delete(String token, String id) async {
    await _apiClient.dio(token: token).delete('/subscriptions/$id');
  }
}
