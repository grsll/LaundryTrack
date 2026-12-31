import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../subscriptions/presentation/subscription_dialog.dart';
import '../../subscriptions/providers/subscription_provider.dart';
import '../data/report_model.dart';
import '../data/report_repository.dart';
import '../providers/report_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  bool _isExporting = false;

  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  final NumberFormat _numFormat = NumberFormat.decimalPattern('id_ID');

  Future<void> _handleExportCsv(String period) async {
    setState(() => _isExporting = true);
    try {
      final repo = ref.read(reportRepositoryProvider);
      final csvData = await repo.exportCsv(period: period);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.file_download_done, color: Colors.green),
                SizedBox(width: 8),
                Text('Ekspor CSV Berhasil'),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Data laporan transaksi berhasil di-generate:'),
                  const SizedBox(height: 12),
                  Container(
                    height: 150,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        csvData,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal ekspor: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(selectedPeriodProvider);
    final summaryAsync = ref.watch(reportSummaryProvider);
    final paymentMethodsAsync = ref.watch(paymentMethodsProvider);
    final topServicesAsync = ref.watch(topServicesProvider);
    final subscriptionAsync = ref.watch(subscriptionUsageProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Analitik Bisnis'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        actions: [
          // Subscription Quota Button
          subscriptionAsync.when(
            data: (sub) => Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ActionChip(
                avatar: Icon(
                  Icons.workspace_premium,
                  size: 18,
                  color: sub.isLimitReached ? Colors.red : Colors.amber.shade800,
                ),
                label: Text(
                  '${sub.planName} (${sub.ordersUsedThisMonth}/${sub.maxOrdersPerMonth ?? '∞'})',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: () => SubscriptionDialog.show(context),
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          IconButton(
            tooltip: 'Refresh Laporan',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(reportSummaryProvider);
              ref.invalidate(paymentMethodsProvider);
              ref.invalidate(topServicesProvider);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Filter Period Bar & Export
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'today', label: Text('Hari Ini')),
                    ButtonSegment(value: 'week', label: Text('7 Hari')),
                    ButtonSegment(value: 'month', label: Text('30 Hari')),
                    ButtonSegment(value: 'all', label: Text('Semua')),
                  ],
                  selected: {period},
                  onSelectionChanged: (val) {
                    ref.read(selectedPeriodProvider.notifier).setPeriod(val.first);
                  },
                ),
                FilledButton.tonalIcon(
                  onPressed: _isExporting ? null : () => _handleExportCsv(period),
                  icon: _isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download, size: 18),
                  label: const Text('Ekspor Transaksi (CSV)'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Summary KPI Cards
            summaryAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text('Gagal memuat ringkasan: $err', style: TextStyle(color: Colors.red.shade900)),
                ),
              ),
              data: (summary) => _buildSummaryKpiGrid(summary),
            ),
            const SizedBox(height: 24),

            // Secondary Metrics & Tables
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 700;
                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildPaymentMethodsCard(paymentMethodsAsync),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTopServicesCard(topServicesAsync),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPaymentMethodsCard(paymentMethodsAsync),
                    const SizedBox(height: 16),
                    _buildTopServicesCard(topServicesAsync),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryKpiGrid(ReportSummaryModel s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 900
            ? 4
            : constraints.maxWidth > 500
                ? 2
                : 1;

        final items = [
          _KpiData(
            title: 'Total Omzet (Masuk)',
            value: _currencyFormat.format(s.totalRevenue),
            subtitle: 'Uang diterima',
            icon: Icons.payments,
            color: Colors.green,
          ),
          _KpiData(
            title: 'Piutang Belum Lunas',
            value: _currencyFormat.format(s.totalReceivables),
            subtitle: 'Sisa tagihan aktif',
            icon: Icons.pending_actions,
            color: Colors.orange,
          ),
          _KpiData(
            title: 'Total Transaksi',
            value: '${s.totalOrders} Pesanan',
            subtitle: '${s.activeOrders} Aktif • ${s.completedOrders} Selesai • ${s.cancelledOrders} Batal',
            icon: Icons.receipt_long,
            color: Colors.blue,
          ),
          _KpiData(
            title: 'Beban Cucian',
            value: '${_numFormat.format(s.totalWeightKg)} Kg',
            subtitle: '${s.totalPieces} Satuan (Pcs)',
            icon: Icons.local_laundry_service,
            color: Colors.purple,
          ),
        ];

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: crossAxisCount == 1 ? 2.8 : (crossAxisCount == 2 ? 1.6 : 1.4),
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Card(
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: item.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(item.icon, size: 20, color: item.color),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.value,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.subtitle,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentMethodsCard(AsyncValue<List<PaymentMethodSummaryModel>> asyncVal) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.pie_chart, color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rincian Berdasarkan Metode Bayar',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            asyncVal.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator())),
              error: (err, _) => Text('Gagal memuat: $err', style: const TextStyle(color: Colors.red)),
              data: (list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: Text('Belum ada data pembayaran pada periode ini.')),
                  );
                }
                return Column(
                  children: list.map((m) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${m.transactionCount} transaksi', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                              ],
                            ),
                          ),
                          Text(
                            _currencyFormat.format(m.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopServicesCard(AsyncValue<List<TopServiceSummaryModel>> asyncVal) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.leaderboard, color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Layanan Terpopuler (Top 5)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            asyncVal.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator())),
              error: (err, _) => Text('Gagal memuat: $err', style: const TextStyle(color: Colors.red)),
              data: (list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: Text('Belum ada pesanan layanan pada periode ini.')),
                  );
                }
                return Column(
                  children: list.asMap().entries.map((entry) {
                    final rank = entry.key + 1;
                    final s = entry.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: rank == 1 ? Colors.amber.shade100 : Colors.grey.shade200,
                            child: Text(
                              '$rank',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: rank == 1 ? Colors.amber.shade900 : Colors.grey.shade800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.serviceName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(
                                  '${s.orderCount} pesanan • ${_numFormat.format(s.totalQuantity)} Qty',
                                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _currencyFormat.format(s.totalRevenue),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _KpiData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
