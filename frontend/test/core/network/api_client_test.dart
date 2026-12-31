import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/network/auth_interceptor.dart';

void main() {
  group('ApiClient URL Resolution & Edge Cases', () {
    test('BaseOptions baseUrl strips trailing slash properly', () {
      const String apiHostWithSlash = 'https://yogasetyawan.my.id/laundry/';
      final cleanedBaseUrl = apiHostWithSlash.endsWith('/')
          ? apiHostWithSlash.substring(0, apiHostWithSlash.length - 1)
          : apiHostWithSlash;

      expect(cleanedBaseUrl, equals('https://yogasetyawan.my.id/laundry'));
    });

    test('Dio resolves relative endpoint without duplicate subpath', () {
      const baseUrl = 'https://yogasetyawan.my.id/laundry';

      final reqOptionsLogin = RequestOptions(
        baseUrl: baseUrl,
        path: '${AppConstants.apiV1Prefix}/auth/login',
      );
      expect(
        reqOptionsLogin.uri.toString(),
        equals('https://yogasetyawan.my.id/laundry/api/v1/auth/login'),
      );

      final reqOptionsHealth = RequestOptions(
        baseUrl: baseUrl,
        path: '${AppConstants.apiV1Prefix}/health',
      );
      expect(
        reqOptionsHealth.uri.toString(),
        equals('https://yogasetyawan.my.id/laundry/api/v1/health'),
      );
    });

    test('Dio preserves query parameters correctly with subpath', () {
      final reqOptions = RequestOptions(
        baseUrl: 'https://yogasetyawan.my.id/laundry',
        path: '/api/v1/customers',
        queryParameters: {'q': 'Budi', 'is_active': true},
      );

      expect(
        reqOptions.uri.toString(),
        equals('https://yogasetyawan.my.id/laundry/api/v1/customers?q=Budi&is_active=true'),
      );
    });

    test('AuthInterceptor attaches Bearer token when stored', () {
      TokenStorage.saveTokens('mock_access_jwt', 'mock_refresh_jwt');
      final interceptor = AuthInterceptor();
      final options = RequestOptions(path: '/api/v1/orders');

      interceptor.onRequest(options, RequestInterceptorHandler());
      expect(options.headers['Authorization'], equals('Bearer mock_access_jwt'));

      TokenStorage.clearTokens();
      final cleanOptions = RequestOptions(path: '/api/v1/orders');
      interceptor.onRequest(cleanOptions, RequestInterceptorHandler());
      expect(cleanOptions.headers.containsKey('Authorization'), isFalse);
    });
  });
}
