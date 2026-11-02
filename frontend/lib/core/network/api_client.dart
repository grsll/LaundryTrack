import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import 'auth_interceptor.dart';

final dioProvider = Provider<Dio>((ref) {
  const String apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: AppConstants.defaultApiHost,
  );

  final dio = Dio(
    BaseOptions(
      baseUrl: apiHost,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  // Subpath preservation interceptor (e.g. for /laundry prefix on reverse proxies)
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (!options.path.startsWith('http')) {
          final uri = Uri.parse(apiHost);
          if (uri.path.isNotEmpty && uri.path != '/') {
            final prefix = uri.path.endsWith('/')
                ? uri.path.substring(0, uri.path.length - 1)
                : uri.path;
            if (!options.path.startsWith(prefix)) {
              options.path =
                  '$prefix${options.path.startsWith('/') ? options.path : '/${options.path}'}';
            }
          }
        }
        return handler.next(options);
      },
    ),
  );

  // Attach Auth Interceptor
  dio.interceptors.add(AuthInterceptor());

  // Attach Logging Interceptor (without logging sensitive credentials/bodies)
  dio.interceptors.add(
    LogInterceptor(
      requestBody: false,
      responseBody: false,
      logPrint: (obj) => debugPrint('[Dio] $obj'),
    ),
  );

  return dio;
});
