import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/document_model.dart';

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  return DocumentRepository(ref.watch(apiClientProvider));
});

final documentsProvider = FutureProvider.autoDispose<List<DocumentModel>>((
  ref,
) {
  final token = ref.watch(authControllerProvider).token;
  if (token == null) {
    return Future.value([]);
  }
  return ref.watch(documentRepositoryProvider).findAll(token);
});

class DocumentRepository {
  DocumentRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<DocumentModel>> findAll(String token) async {
    final response = await _apiClient.dio(token: token).get('/documents');
    final items = response.data as List<dynamic>;
    return items
        .map((item) => DocumentModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<DocumentModel> create(String token, Map<String, dynamic> body) async {
    final response = await _apiClient
        .dio(token: token)
        .post('/documents', data: body);
    return DocumentModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<DocumentModel> update(
    String token,
    String id,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient
        .dio(token: token)
        .patch('/documents/$id', data: body);
    return DocumentModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> delete(String token, String id) async {
    await _apiClient.dio(token: token).delete('/documents/$id');
  }
}
