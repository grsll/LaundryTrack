import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/reports/data/report_model.dart';
import 'package:frontend/features/reports/presentation/reports_screen.dart';
import 'package:frontend/features/reports/providers/report_provider.dart';
import 'package:frontend/features/subscriptions/data/subscription_model.dart';
import 'package:frontend/features/subscriptions/presentation/subscription_dialog.dart';
import 'package:frontend/features/subscriptions/providers/subscription_provider.dart';

void main() {
  group('Reports & Subscription Model Unit Tests', () {
    test('ReportSummaryModel parses json correctly', () {
      final json = {
        'period': 'month',
        'total_revenue': 750000.0,
        'total_receivables': 120000.0,
        'total_orders': 25,
        'active_orders': 5,
        'completed_orders': 19,
        'cancelled_orders': 1,
        'total_weight_kg': 85.5,
        'total_pieces': 42,
      };

      final model = ReportSummaryModel.fromJson(json);
      expect(model.period, equals('month'));
      expect(model.totalRevenue, equals(750000.0));
      expect(model.totalReceivables, equals(120000.0));
      expect(model.totalOrders, equals(25));
      expect(model.activeOrders, equals(5));
      expect(model.completedOrders, equals(19));
      expect(model.cancelledOrders, equals(1));
      expect(model.totalWeightKg, equals(85.5));
      expect(model.totalPieces, equals(42));
    });

    test('PaymentMethodSummaryModel and TopServiceSummaryModel parse json correctly', () {
      final pmJson = {
        'method': 'cash',
        'label': 'Tunai / Cash',
        'transaction_count': 15,
        'total_amount': 450000.0,
      };
      final pm = PaymentMethodSummaryModel.fromJson(pmJson);
      expect(pm.method, equals('cash'));
      expect(pm.label, equals('Tunai / Cash'));
      expect(pm.transactionCount, equals(15));
      expect(pm.totalAmount, equals(450000.0));

      final svcJson = {
        'service_name': 'Cuci Setrika Reguler',
        'order_count': 12,
        'total_quantity': 48.0,
        'total_revenue': 384000.0,
      };
      final svc = TopServiceSummaryModel.fromJson(svcJson);
      expect(svc.serviceName, equals('Cuci Setrika Reguler'));
      expect(svc.orderCount, equals(12));
      expect(svc.totalQuantity, equals(48.0));
      expect(svc.totalRevenue, equals(384000.0));
    });

    test('SubscriptionUsageModel parses json correctly and calculates limits', () {
      final json = {
        'plan': 'starter',
        'status': 'active',
        'plan_name': 'Starter',
        'price_formatted': 'Rp39.000/bln',
        'orders_used_this_month': 150,
        'max_orders_per_month': 300,
        'usage_percentage': 50.0,
        'max_outlets': 2,
        'outlets_count': 1,
        'expires_at': '2026-12-01T00:00:00Z',
        'is_limit_reached': false,
      };

      final sub = SubscriptionUsageModel.fromJson(json);
      expect(sub.plan, equals('starter'));
      expect(sub.planName, equals('Starter'));
      expect(sub.ordersUsedThisMonth, equals(150));
      expect(sub.maxOrdersPerMonth, equals(300));
      expect(sub.usagePercentage, equals(50.0));
      expect(sub.isLimitReached, isFalse);
    });
  });

  group('Reports & Subscription Presentation Widget Tests', () {
    testWidgets('ReportsScreen renders KPI headers and period filters', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportSummaryProvider.overrideWith((ref) async => const ReportSummaryModel(
              period: 'month',
              totalRevenue: 500000.0,
              totalReceivables: 50000.0,
              totalOrders: 10,
              activeOrders: 2,
              completedOrders: 8,
              cancelledOrders: 0,
              totalWeightKg: 40.0,
              totalPieces: 10,
            )),
            paymentMethodsProvider.overrideWith((ref) async => [
              const PaymentMethodSummaryModel(
                method: 'cash',
                label: 'Tunai / Cash',
                transactionCount: 8,
                totalAmount: 400000.0,
              ),
            ]),
            topServicesProvider.overrideWith((ref) async => [
              const TopServiceSummaryModel(
                serviceName: 'Cuci Express',
                orderCount: 5,
                totalQuantity: 20.0,
                totalRevenue: 250000.0,
              ),
            ]),
            subscriptionUsageProvider.overrideWith((ref) async => const SubscriptionUsageModel(
              plan: 'starter',
              status: 'active',
              planName: 'Starter',
              priceFormatted: 'Rp39.000/bln',
              ordersUsedThisMonth: 10,
              maxOrdersPerMonth: 300,
              usagePercentage: 3.3,
              maxOutlets: 2,
              outletsCount: 1,
              isLimitReached: false,
            )),
          ],
          child: const MaterialApp(
            home: ReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Laporan & Analitik Bisnis'), findsOneWidget);
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('7 Hari'), findsOneWidget);
      expect(find.text('30 Hari'), findsOneWidget);
      expect(find.text('Ekspor Transaksi (CSV)'), findsOneWidget);
      expect(find.text('Total Omzet (Masuk)'), findsOneWidget);
      expect(find.text('Layanan Terpopuler (Top 5)'), findsOneWidget);
      expect(find.text('Cuci Express'), findsOneWidget);
    });

    testWidgets('SubscriptionDialog renders plan options and usage info', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            subscriptionUsageProvider.overrideWith((ref) async => const SubscriptionUsageModel(
              plan: 'free',
              status: 'active',
              planName: 'Free Trial',
              priceFormatted: 'Rp0',
              ordersUsedThisMonth: 15,
              maxOrdersPerMonth: 50,
              usagePercentage: 30.0,
              maxOutlets: 1,
              outletsCount: 1,
              isLimitReached: false,
            )),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SubscriptionDialog(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Paket Langganan SaaS'), findsOneWidget);
      expect(find.text('Penggunaan Pesanan Bulan Ini'), findsOneWidget);
      expect(find.text('15 / 50 (30.0%)'), findsOneWidget);
      expect(find.text('Free Trial'), findsAtLeastNWidgets(1));
      expect(find.text('Starter'), findsOneWidget);
      expect(find.text('Business Pro'), findsOneWidget);
      expect(find.text('Aktif Saat Ini'), findsOneWidget);
    });
  });
}
