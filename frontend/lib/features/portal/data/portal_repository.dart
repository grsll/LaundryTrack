import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import 'portal_model.dart';

class CustomerTokenStorage {
  static String? _token;

  static void saveToken(String token) {
    _token = token;
  }

  static void clearToken() {
    _token = null;
  }

  static String? get token => _token;
  static bool get hasToken => _token != null && _token!.isNotEmpty;
}

final portalRepositoryProvider = Provider<PortalRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return PortalRepository(dio);
});

class PortalRepository {
  final Dio _dio;

  PortalRepository(this._dio);

  Options _authOptions() {
    final token = CustomerTokenStorage.token;
    return Options(
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
  }

  Future<CustomerUser> register({
    required String fullName,
    required String phone,
    String? email,
    required String password,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiV1Prefix}/portal/auth/register',
      data: {
        'full_name': fullName,
        'phone': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        'password': password,
      },
    );

    final data = response.data['data'] as Map<String, dynamic>;
    final token = data['access_token'] as String;
    CustomerTokenStorage.saveToken(token);
    return CustomerUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<CustomerUser> login({
    required String phoneOrEmail,
    required String password,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiV1Prefix}/portal/auth/login',
      data: {
        'phone_or_email': phoneOrEmail,
        'password': password,
      },
    );

    final data = response.data['data'] as Map<String, dynamic>;
    final token = data['access_token'] as String;
    CustomerTokenStorage.saveToken(token);
    return CustomerUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<CustomerUser> getProfile() async {
    final response = await _dio.get(
      '${AppConstants.apiV1Prefix}/portal/me',
      options: _authOptions(),
    );
    return CustomerUser.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<CustomerOrder>> getOrders() async {
    final response = await _dio.get(
      '${AppConstants.apiV1Prefix}/portal/orders',
      options: _authOptions(),
    );
    final list = response.data as List<dynamic>;
    return list.map((json) => CustomerOrder.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<CustomerOrder> getOrderDetail(String orderId) async {
    final response = await _dio.get(
      '${AppConstants.apiV1Prefix}/portal/orders/$orderId',
      options: _authOptions(),
    );
    return CustomerOrder.fromJson(response.data as Map<String, dynamic>);
  }

  void logout() {
    CustomerTokenStorage.clearToken();
  }
}
