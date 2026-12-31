import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../data/portal_model.dart';
import '../providers/portal_provider.dart';

class PortalDashboardScreen extends ConsumerWidget {
  const PortalDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(portalAuthProvider);
    final user = authState.user;
    final ordersAsync = ref.watch(customerOrdersProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.local_laundry_service, color: AppTheme.primaryBlue),
            const SizedBox(width: 8),
            Text(
              'Portal Pelanggan',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Data',
            onPressed: () => ref.refresh(customerOrdersProvider),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () {
              ref.read(portalAuthProvider.notifier).logout();
              context.go('/portal/login');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppTheme.errorRed),
                const SizedBox(height: 12),
                Text('Gagal memuat pesanan: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(customerOrdersProvider),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (orders) {
          final activeOrders = orders.where((o) => o.status != 'completed' && o.status != 'cancelled').toList();
          final historyOrders = orders.where((o) => o.status == 'completed' || o.status == 'cancelled').toList();

          return DefaultTabController(
            length: 2,
            child: Column(
              children: [
                // User Welcome Banner
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryBlue.withAlpha(25),
                        child: const Icon(Icons.person, color: AppTheme.primaryBlue),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${user?.fullName ?? "Pelanggan"}!',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                            ),
                            Text(
                              'No. WhatsApp: ${user?.phone ?? "-"}',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Tabs: Aktif vs Riwayat
                Container(
                  color: Colors.white,
                  child: TabBar(
                    labelColor: AppTheme.primaryBlue,
                    unselectedLabelColor: AppTheme.textSecondary,
                    indicatorColor: AppTheme.primaryBlue,
                    tabs: [
                      Tab(text: 'Cucian Aktif (${activeOrders.length})'),
                      Tab(text: 'Riwayat Selesai (${historyOrders.length})'),
                    ],
                  ),
                ),

                // Tab Views
                Expanded(
                  child: TabBarView(
                    children: [
                      _OrderListView(orders: activeOrders, isActiveTab: true),
                      _OrderListView(orders: historyOrders, isActiveTab: false),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OrderListView extends StatelessWidget {
  final List<CustomerOrder> orders;
  final bool isActiveTab;

  const _OrderListView({required this.orders, required this.isActiveTab});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActiveTab ? Icons.check_circle_outline : Icons.history_toggle_off,
                size: 54,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                isActiveTab ? 'Tidak ada cucian yang sedang diproses.' : 'Belum ada riwayat pesanan selesai.',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                isActiveTab
                    ? 'Pesanan laundry baru yang dicatat kasir akan otomatis muncul di sini.'
                    : 'Pesanan yang telah Anda ambil akan tersimpan di riwayat ini.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, idx) {
        final order = orders[idx];
        return _CustomerOrderCard(order: order);
      },
    );
  }
}

class _CustomerOrderCard extends ConsumerWidget {
  final CustomerOrder order;

  const _CustomerOrderCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Color statusColor;
    switch (order.status) {
      case 'ready':
      case 'completed':
        statusColor = AppTheme.successGreen;
        break;
      case 'cancelled':
        statusColor = AppTheme.errorRed;
        break;
      default:
        statusColor = AppTheme.primaryBlue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Business name + Order number
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.businessName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary),
                      ),
                      Text(
                        '${order.outletName} • #${order.orderNumber}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withAlpha(80)),
                  ),
                  child: Text(
                    order.statusDisplay,
                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // Summary stats
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Tagihan', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                      Text(
                        'Rp${order.totalAmount.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status Bayar', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                      Text(
                        order.paymentStatusDisplay,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: order.paymentStatus == 'paid' ? AppTheme.successGreen : AppTheme.warningOrange,
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.remainingAmount > 0)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Sisa Tagihan', style: TextStyle(fontSize: 11, color: AppTheme.errorRed)),
                        Text(
                          'Rp${order.remainingAmount.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.errorRed),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Actions: Detail Cucian & Tracking/Nota
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDetailModal(context, ref, order.id),
                    icon: const Icon(Icons.info_outline, size: 16),
                    label: const Text('Rincian Cucian', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/track/${order.trackingToken}'),
                    icon: const Icon(Icons.receipt_long, size: 16),
                    label: const Text('Nota & QR', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailModal(BuildContext context, WidgetRef ref, String orderId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Consumer(
              builder: (context, ref, _) {
                final detailAsync = ref.watch(customerOrderDetailProvider(orderId));
                return detailAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text('Gagal memuat: $err')),
                  data: (detail) {
                    return ListView(
                      controller: controller,
                      padding: const EdgeInsets.all(20),
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Rincian Pesanan #${detail.orderNumber}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text('${detail.businessName} • ${detail.outletName}', style: const TextStyle(color: AppTheme.textSecondary)),
                        const Divider(height: 24),

                        const Text('Layanan Laundry:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        ...detail.items.map((it) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${it.serviceName} (${it.quantity} ${it.unit})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('Rp${it.subtotal.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            )),
                        const Divider(height: 24),

                        const Text('Riwayat Pengerjaan (Timeline):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        if (detail.timeline.isEmpty)
                          const Text('Belum ada pembaruan status pengerjaan.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))
                        else
                          ...detail.timeline.map((tl) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.circle, size: 8, color: AppTheme.primaryBlue),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Status: ${tl.newStatus.toUpperCase()}${tl.notes != null ? " (${tl.notes})" : ""}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
