import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_model.dart';
import '../data/auth_repository.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final AuthDataModel? authData;
  final String? errorMessage;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.authData,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    AuthDataModel? authData,
    String? errorMessage,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      authData: authData ?? this.authData,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<bool> login(String emailOrPhone, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final authData = await _repository.login(
        emailOrPhone: emailOrPhone.trim(),
        password: password,
      );
      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        authData: authData,
      );
      return true;
    } on DioException catch (e) {
      final message = _extractErrorMessage(e);
      state = state.copyWith(isLoading: false, errorMessage: message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Terjadi kesalahan sistem: $e');
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String businessName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final authData = await _repository.registerBusiness(
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
        businessName: businessName.trim(),
        outletName: outletName?.trim(),
        outletAddress: outletAddress?.trim(),
        outletPhone: outletPhone?.trim(),
      );
      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        authData: authData,
      );
      return true;
    } on DioException catch (e) {
      final message = _extractErrorMessage(e);
      state = state.copyWith(isLoading: false, errorMessage: message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Gagal mendaftar: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState();
  }

  String _extractErrorMessage(DioException e) {
    // 1. Prioritize structured error payload from backend
    if (e.response?.data != null) {
      final dynamic data = e.response!.data;
      if (data is Map) {
        if (data['error'] is Map && data['error']['message'] is String) {
          return data['error']['message'] as String;
        }
        final detail = data['detail'];
        if (detail is Map && detail['error'] is Map && detail['error']['message'] is String) {
          return detail['error']['message'] as String;
        }
        if (detail is String && detail.trim().isNotEmpty) {
          return detail;
        }
        if (detail is List && detail.isNotEmpty) {
          final first = detail.first;
          if (first is Map && first.containsKey('msg')) {
            final loc = (first['loc'] as List?)?.join('.') ?? '';
            return '${first['msg']}${loc.isNotEmpty ? ' ($loc)' : ''}';
          }
        }
        if (data['message'] is String && (data['message'] as String).trim().isNotEmpty) {
          return data['message'] as String;
        }
      } else if (data is String && data.trim().isNotEmpty && data.length < 200) {
        return data.trim();
      }
    }

    // 2. Fall back to status code heuristics if body has no specific message
    if (e.response?.statusCode == 401) {
      return 'Email/nomor telepon atau kata sandi tidak sesuai.';
    }
    if (e.response?.statusCode == 403) {
      return 'Akses ditolak. Akun Anda tidak memiliki izin untuk tindakan ini.';
    }
    if (e.response?.statusCode == 404) {
      return 'Layanan atau data yang diminta tidak ditemukan.';
    }
    if (e.response?.statusCode == 500) {
      return 'Terjadi kesalahan internal pada server backend.';
    }

    // 3. Network connection issues
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server backend VPS. Periksa koneksi internet Anda.';
    }

    return e.message ?? 'Gagal menghubungi server. Periksa koneksi Anda.';
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
