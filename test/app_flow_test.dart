import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:darzi_manager/main.dart';

/// The platform channel is mocked only for this widget test. SQLite schema and
/// persistence are separately exercised by tools/verify_schema.py.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Phone layout, navigation, calculator, and prefilled order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    databaseFactory = databaseFactorySqflitePlugin;
    const channel = MethodChannel('com.tekartik.sqflite');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/test';
        case 'openDatabase':
          return {'id': 1};
        case 'execute':
          return null;
        case 'query':
          final sql = (call.arguments as Map)['sql'] as String;
          if (sql.contains('PRAGMA user_version'))
            return [
              {'user_version': 1},
            ];
          if (sql.contains('COUNT(CASE'))
            return [
              {'due': 0, 'pending': 0, 'ready': 0},
            ];
          if (sql.contains('FROM customers'))
            return [
              {'id': 1, 'name': 'Ali Khan', 'phone': '03001234567'},
            ];
          return <Map<String, Object?>>[];
        default:
          throw StateError('Unexpected database method: ${call.method}');
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const DarziApp());
    await tester.pumpAndSettle();
    expect(find.text('Your shop at a glance'), findsOneWidget);
    expect(find.text('Nothing due today'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Calculator'));
    await tester.pumpAndSettle();
    expect(find.text('5.00 m'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Cloth rate per meter'),
      '800',
    );
    await tester.pumpAndSettle();
    expect(find.text('Rs 4,000'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(find.text('5.25 m'), findsOneWidget);
    expect(find.text('Rs 4,200'), findsOneWidget);
    await tester.ensureVisible(find.text('Save as order'));
    await tester.tap(find.text('Save as order'));
    await tester.pumpAndSettle();
    expect(find.text('New order'), findsOneWidget);
    expect(find.text('5.25 m'), findsOneWidget);
    expect(find.text('Rs 6,200'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Select customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali Khan'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Khan'), findsOneWidget);
    final advanceField = find.widgetWithText(TextFormField, 'Advance paid');
    await tester.ensureVisible(advanceField);
    await tester.enterText(advanceField, '8000');
    await tester.pumpAndSettle();
    expect(find.text('Advance exceeds the total bill.'), findsOneWidget);
    await tester.ensureVisible(find.text('Save order'));
    await tester.tap(find.text('Save order'));
    await tester.pumpAndSettle();
    expect(find.text('Advance cannot exceed total bill'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customers'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Khan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '999999');
    await tester.pumpAndSettle();
    expect(find.text('No matching customers'), findsOneWidget);
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('No pending orders'), findsOneWidget);
    await tester.tap(find.text('Ready'));
    await tester.pumpAndSettle();
    expect(find.text('No ready orders'), findsOneWidget);

    // Rotate to landscape and revisit every main tab.
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    for (final label in ['Home', 'Calculator', 'Customers', 'Orders']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Landscape: $label');
    }
  });
}
