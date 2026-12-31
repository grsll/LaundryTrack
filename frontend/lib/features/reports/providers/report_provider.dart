import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/report_model.dart';
import '../data/report_repository.dart';

class SelectedPeriodNotifier extends Notifier<String> {
  @override
  String build() => 'month';

  void setPeriod(String period) {
    state = period;
  }
}

final selectedPeriodProvider = NotifierProvider<SelectedPeriodNotifier, String>(
  SelectedPeriodNotifier.new,
);

final reportSummaryProvider = FutureProvider.autoDispose<ReportSummaryModel>((ref) async {
  final period = ref.watch(selectedPeriodProvider);
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getSummary(period: period);
});

final paymentMethodsProvider = FutureProvider.autoDispose<List<PaymentMethodSummaryModel>>((ref) async {
  final period = ref.watch(selectedPeriodProvider);
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getPaymentMethods(period: period);
});

final topServicesProvider = FutureProvider.autoDispose<List<TopServiceSummaryModel>>((ref) async {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getTopServices(limit: 5);
});
