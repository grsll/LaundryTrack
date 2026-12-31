import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/portal/data/portal_model.dart';
import 'package:frontend/features/portal/presentation/portal_login_screen.dart';

void main() {
  group('Customer Portal Models & Parsing', () {
    test('CustomerOrder parses json correctly with items and status helpers', () {
      final json = {
        'id': '98765432-1111-2222-3333-444455556666',
        'order_number': 'ORD-20261103-001',
        'status': 'washing',
        'payment_status': 'unpaid',
        'total_amount': 35000.0,
        'paid_amount': 0.0,
        'remaining_amount': 35000.0,
        'total_weight': 5.0,
        'total_pieces': 0,
        'created_at': '2026-11-03T10:00:00Z',
        'tracking_token': 'TRK-sample123',
        'business_name': 'Harum Laundry',
        'outlet_name': 'Cabang 1',
        'item_count': 1,
        'items': [
          {
            'id': 'item-1',
            'service_name': 'Cuci Komplit',
            'unit': 'kg',
            'unit_price': 7000.0,
            'quantity': 5.0,
            'subtotal': 35000.0,
          }
        ],
        'timeline': [
          {
            'id': 'tl-1',
            'new_status': 'washing',
            'notes': 'Sedang diproses',
            'created_at': '2026-11-03T10:05:00Z',
          }
        ],
      };

      final order = CustomerOrder.fromJson(json);
      expect(order.orderNumber, equals('ORD-20261103-001'));
      expect(order.statusDisplay, equals('Sedang Dicuci'));
      expect(order.paymentStatusDisplay, equals('Belum Lunas'));
      expect(order.items.length, equals(1));
      expect(order.items.first.serviceName, equals('Cuci Komplit'));
      expect(order.timeline.first.newStatus, equals('washing'));
    });
  });

  group('Customer Portal Login Screen UI', () {
    testWidgets('renders portal login form and toggle', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PortalLoginScreen(),
          ),
        ),
      );

      expect(find.text('Portal Pelanggan Laundry'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar Baru'), findsOneWidget);
      expect(find.text('Nomor WhatsApp / Telepon'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
    });
  });
}
