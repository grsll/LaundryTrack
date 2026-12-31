import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/subscription_model.dart';
import '../data/subscription_repository.dart';

final subscriptionUsageProvider = FutureProvider.autoDispose<SubscriptionUsageModel>((ref) async {
  final repo = ref.watch(subscriptionRepositoryProvider);
  return repo.getCurrentUsage();
});

class SubscriptionActionNotifier extends Notifier<AsyncValue<SubscriptionUsageModel?>> {
  @override
  AsyncValue<SubscriptionUsageModel?> build() {
    return const AsyncValue.data(null);
  }

  SubscriptionRepository get _repository => ref.read(subscriptionRepositoryProvider);

  Future<void> upgradePlan(String newPlan) async {
    state = const AsyncValue.loading();
    try {
      final updated = await _repository.changePlan(newPlan);
      state = AsyncValue.data(updated);
      ref.invalidate(subscriptionUsageProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final subscriptionActionProvider = NotifierProvider<SubscriptionActionNotifier, AsyncValue<SubscriptionUsageModel?>>(
  SubscriptionActionNotifier.new,
);
