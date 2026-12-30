import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:darzi_manager/models/order_model.dart';
import 'package:darzi_manager/screens/customer_form_screen.dart';
import 'package:darzi_manager/widgets/order_tile.dart';
import 'package:darzi_manager/widgets/common.dart';

void main() {
  testWidgets('Customer form blocks empty name', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CustomerFormScreen()));
    await tester.ensureVisible(find.text('Save customer'));
    await tester.tap(find.text('Save customer'));
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);
  });
  testWidgets('Quantity buttons and invalid values', (tester) async {
    final controller = TextEditingController(text: '1');
    final key = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: key,
            child: QuantityField(controller: controller, changed: () {}),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Decrease quantity'));
    expect(controller.text, '1');
    await tester.tap(find.byTooltip('Increase quantity'));
    expect(controller.text, '2');
    await tester.enterText(find.byType(TextFormField), '0');
    expect(key.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Enter 1–999'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  testWidgets('Ready order requires confirmation before Delivered', (
    tester,
  ) async {
    var updates = 0;
    const order = OrderModel(
      id: 1,
      customerId: 1,
      customerName: 'Ali Khan',
      garment: 'Kurta',
      quantity: 1,
      clothMeters: 2.5,
      ratePerMeter: 800,
      stitchingCharge: 1500,
      advance: 1000,
      deliveryDate: '2026-12-19',
      status: OrderStatus.ready,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              OrderTile(
                order: order,
                onAdvance: (_) async {
                  updates++;
                },
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Rs 2,500'), findsOneWidget);
    await tester.tap(find.text('Mark as Delivered'));
    await tester.pumpAndSettle();
    expect(find.text('Mark as delivered?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(updates, 0);
    await tester.tap(find.text('Mark as Delivered'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(updates, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Delivered has no further status action', (tester) async {
    const order = OrderModel(
      id: 2,
      customerId: 1,
      customerName:
          'A very long customer name that should wrap within the card',
      garment: 'Shirt',
      quantity: 1,
      clothMeters: 2,
      ratePerMeter: 700,
      stitchingCharge: 1000,
      deliveryDate: '2026-12-19',
      status: OrderStatus.delivered,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [OrderTile(order: order, onAdvance: (_) async {})],
          ),
        ),
      ),
    );
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.textContaining('Mark as'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
