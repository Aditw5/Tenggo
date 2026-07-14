import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return AiRepository(ref.watch(apiClientProvider));
});

class AiRepository {
  AiRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<String> chat(String token, String message) async {
    final response = await _apiClient
        .dio(token: token)
        .post('/ai/chat', data: {'message': message});
    final data = response.data as Map<String, dynamic>;
    return data['reply'] as String? ?? 'Saya belum bisa menjawab itu.';
  }
}
