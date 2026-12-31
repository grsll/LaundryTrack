import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import 'report_model.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ReportRepository(dio);
});

class ReportRepository {
  final Dio _dio;

  ReportRepository(this._dio);

  Future<ReportSummaryModel> getSummary({String period = 'month'}) async {
    final response = await _dio.get(
      '/api/v1/reports/summary',
      queryParameters: {'period': period},
    );

    if (response.statusCode == 200) {
      return ReportSummaryModel.fromJson(response.data as Map<String, dynamic>);
    }
    throw Exception(response.data['error']?['message'] ?? 'Gagal memuat ringkasan laporan');
  }

  Future<List<PaymentMethodSummaryModel>> getPaymentMethods({String period = 'month'}) async {
    final response = await _dio.get(
      '/api/v1/reports/payment-methods',
      queryParameters: {'period': period},
    );

    if (response.statusCode == 200) {
      final List rawList = response.data as List;
      return rawList.map((item) => PaymentMethodSummaryModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception(response.data['error']?['message'] ?? 'Gagal memuat rincian pembayaran');
  }

  Future<List<TopServiceSummaryModel>> getTopServices({int limit = 5}) async {
    final response = await _dio.get(
      '/api/v1/reports/top-services',
      queryParameters: {'limit': limit},
    );

    if (response.statusCode == 200) {
      final List rawList = response.data as List;
      return rawList.map((item) => TopServiceSummaryModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception(response.data['error']?['message'] ?? 'Gagal memuat layanan terpopuler');
  }

  Future<String> exportCsv({String period = 'month'}) async {
    final response = await _dio.get(
      '/api/v1/reports/export',
      queryParameters: {'period': period},
      options: Options(responseType: ResponseType.plain),
    );

    if (response.statusCode == 200) {
      return response.data.toString();
    }
    throw Exception('Gagal mengunduh laporan CSV');
  }
}
