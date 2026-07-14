import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class ApiClient {
  Dio dio({String? token}) {
    final client = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );
    if (token != null && !token.startsWith('dev:')) {
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            try {
              final freshToken = await FirebaseAuth.instance.currentUser
                  ?.getIdToken();
              if (freshToken != null && freshToken.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $freshToken';
              }
            } catch (_) {
              // Keep the current token; the API will return 401 when invalid.
            }
            handler.next(options);
          },
        ),
      );
    }
    return client;
  }
}
