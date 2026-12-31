import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import 'subscription_model.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return SubscriptionRepository(dio);
});

class SubscriptionRepository {
  final Dio _dio;

  SubscriptionRepository(this._dio);

  Future<SubscriptionUsageModel> getCurrentUsage() async {
    final response = await _dio.get('/api/v1/subscriptions/current');
    if (response.statusCode == 200) {
      return SubscriptionUsageModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception(response.data['error']?['message'] ?? 'Gagal memuat status langganan');
  }

  Future<SubscriptionUsageModel> changePlan(String plan) async {
    final response = await _dio.post(
      '/api/v1/subscriptions/change-plan',
      data: {'plan': plan},
    );
    if (response.statusCode == 200) {
      return SubscriptionUsageModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception(response.data['error']?['message'] ?? 'Gagal memperbarui paket langganan');
  }
}
