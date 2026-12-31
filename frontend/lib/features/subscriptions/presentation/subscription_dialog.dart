import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/subscription_model.dart';
import '../providers/subscription_provider.dart';

class SubscriptionDialog extends ConsumerStatefulWidget {
  const SubscriptionDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const SubscriptionDialog(),
    );
  }

  @override
  ConsumerState<SubscriptionDialog> createState() => _SubscriptionDialogState();
}

class _SubscriptionDialogState extends ConsumerState<SubscriptionDialog> {
  String? _selectedPlan;
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _tiers = [
    {
      'id': 'free',
      'name': 'Free Trial',
      'price': 'Rp0',
      'limit': '50 pesanan / bulan',
      'outlet': '1 Outlet',
      'color': Colors.blueGrey,
    },
    {
      'id': 'starter',
      'name': 'Starter',
      'price': 'Rp39.000 / bln',
      'limit': '300 pesanan / bulan',
      'outlet': '2 Outlet',
      'color': Colors.blue,
    },
    {
      'id': 'business',
      'name': 'Business Pro',
      'price': 'Rp79.000 / bln',
      'limit': 'Unlimited pesanan',
      'outlet': '10 Outlet',
      'color': Colors.indigo,
    },
  ];

  Future<void> _handleChangePlan(String newPlan) async {
    setState(() => _isSubmitting = true);
    try {
      await ref.read(subscriptionActionProvider.notifier).upgradePlan(newPlan);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paket berhasil diubah ke ${newPlan.toUpperCase()}'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengubah paket: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usageAsync = ref.watch(subscriptionUsageProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: usageAsync.when(
            loading: () => const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text('Gagal memuat status langganan:\n$err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
            data: (usage) {
              final activePlan = _selectedPlan ?? usage.plan;

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.workspace_premium,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Paket Langganan SaaS',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Kelola kuota operasional dan skalabilitas bisnis',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Quota usage container
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Penggunaan Pesanan Bulan Ini',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                usage.maxOrdersPerMonth != null
                                    ? '${usage.ordersUsedThisMonth} / ${usage.maxOrdersPerMonth} (${usage.usagePercentage}%)'
                                    : '${usage.ordersUsedThisMonth} (Unlimited)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: usage.isLimitReached ? Colors.red : Colors.grey.shade900,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (usage.usagePercentage / 100).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade300,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              usage.isLimitReached
                                  ? Colors.red
                                  : usage.usagePercentage > 80
                                      ? Colors.orange
                                      : Colors.blue,
                            ),
                          ),
                        ),
                        if (usage.isLimitReached)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              '⚠️ Kuota pesanan bulan ini telah habis. Silakan tingkatkan paket Anda.',
                              style: TextStyle(fontSize: 12, color: Colors.red.shade700, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Pilih Paket:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                  ),
                  const SizedBox(height: 10),

                  // Plans selection list
                  ..._tiers.map((tier) {
                    final isCurrent = usage.plan == tier['id'];
                    final isSelected = activePlan == tier['id'];

                    return InkWell(
                      onTap: () {
                        setState(() => _selectedPlan = tier['id'] as String);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.blue.shade50 : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? Colors.blue.shade600 : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Radio<String>(
                              value: tier['id'] as String,
                              groupValue: activePlan,
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedPlan = val);
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        tier['name'] as String,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                      if (isCurrent)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade100,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'Aktif Saat Ini',
                                            style: TextStyle(fontSize: 11, color: Colors.green.shade800, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${tier['limit']} • ${tier['outlet']}',
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              tier['price'] as String,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _isSubmitting || activePlan == usage.plan
                            ? null
                            : () => _handleChangePlan(activePlan),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Simpan Perubahan'),
                      ),
                    ],
                  ),
                ],
              ),
            );
            },
          ),
        ),
      ),
    );
  }
}
