import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/portal_model.dart';
import '../data/portal_repository.dart';

class PortalAuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final CustomerUser? user;
  final String? errorMessage;

  const PortalAuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.errorMessage,
  });

  PortalAuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    CustomerUser? user,
    String? errorMessage,
  }) {
    return PortalAuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

class PortalAuthNotifier extends Notifier<PortalAuthState> {
  @override
  PortalAuthState build() {
    return const PortalAuthState();
  }

  PortalRepository get _repository => ref.read(portalRepositoryProvider);

  Future<bool> login(String phoneOrEmail, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _repository.login(
        phoneOrEmail: phoneOrEmail.trim(),
        password: password,
      );
      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        user: user,
      );
      ref.invalidate(customerOrdersProvider);
      return true;
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: _extractError(e));
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Terjadi kesalahan: $e');
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String phone,
    String? email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _repository.register(
        fullName: fullName.trim(),
        phone: phone.trim(),
        email: email?.trim(),
        password: password,
      );
      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        user: user,
      );
      ref.invalidate(customerOrdersProvider);
      return true;
    } on DioException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: _extractError(e));
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Gagal mendaftar: $e');
      return false;
    }
  }

  void logout() {
    _repository.logout();
    state = const PortalAuthState();
  }

  String _extractError(DioException e) {
    if (e.response?.data != null) {
      final dynamic data = e.response!.data;
      if (data is Map) {
        if (data['error'] is Map && data['error']['message'] is String) {
          return data['error']['message'] as String;
        }
        if (data['detail'] is String) {
          return data['detail'] as String;
        }
      }
    }
    if (e.response?.statusCode == 401) {
      return 'Nomor telepon atau kata sandi tidak sesuai.';
    }
    return e.message ?? 'Gagal menghubungi server.';
  }
}

final portalAuthProvider = NotifierProvider<PortalAuthNotifier, PortalAuthState>(() {
  return PortalAuthNotifier();
});

final customerOrdersProvider = FutureProvider.autoDispose<List<CustomerOrder>>((ref) async {
  final repo = ref.watch(portalRepositoryProvider);
  return repo.getOrders();
});

final customerOrderDetailProvider =
    FutureProvider.autoDispose.family<CustomerOrder, String>((ref, orderId) async {
  final repo = ref.watch(portalRepositoryProvider);
  return repo.getOrderDetail(orderId);
});
