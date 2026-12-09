import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_app/screens/auth_screens.dart';
import 'package:pos_app/screens/cashier.dart';
import 'package:pos_app/session.dart';

void main() {
  setUp(() {
    app.status = {'setupCompleted': true, 'adminClaimed': true, 'store': {'store_name': 'Demo Store'}};
    app.ctx = {
      'store': {'id': 's1', 'store_name': 'Demo Store', 'currency': 'PHP', 'store_address': 'Manila'},
      'user': {'fullName': 'Ana'}, 'permissions': ['pos.use'],
    };
  });

  testWidgets('login screen renders', (t) async {
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Create a store account'), findsWidgets);
  });

  testWidgets('register screen renders', (t) async {
    await t.pumpWidget(const MaterialApp(home: RegisterScreen(finishing: false)));
    await t.pump();
    expect(find.byType(TextFormField), findsWidgets);
  });

  testWidgets('receipt shows totals', (t) async {
    final sale = {
      'transaction_number': 'TXN-1', 'created_at': '2026-12-09T03:00:00Z', 'cashier_name': 'Ana',
      'items': [{'product_name': 'Coke', 'quantity': 2, 'unit_price': '20.00', 'subtotal': '40.00'}],
      'subtotal': '40.00', 'discount': '0', 'tax_amount': '0', 'total_amount': '40.00',
      'payment_method': 'cash', 'amount_received': '50.00', 'change_amount': '10.00',
    };
    await t.pumpWidget(MaterialApp(home: ReceiptScreen(sale: sale)));
    expect(find.textContaining('TOTAL: ₱40.00'), findsOneWidget);
    expect(find.textContaining('Change: ₱10.00'), findsOneWidget);
  });
}
