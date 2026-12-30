import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:darzi_manager/db/database_helper.dart';
import 'package:darzi_manager/logic/cloth_calc.dart';
import 'package:darzi_manager/models/customer.dart';
import 'package:darzi_manager/models/order_model.dart';

/// Optional host integration test: the sqflite platform channel is redirected
/// to a fresh real SQLite file opened by Python (not the Android plugin).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Customer, order, settings, search, status and database persistence',
    () async {
      final directory = await Directory.systemTemp.createTemp('darzi_db_test_');
      final process = await Process.start(
        Platform.isWindows ? 'python' : 'python3',
        ['tools/sqlite_bridge.py', directory.path],
      );
      final lines = StreamIterator(
        process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      unawaited(process.stderr.drain<void>());
      const channel = MethodChannel('com.tekartik.sqflite');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      databaseFactory = databaseFactorySqflitePlugin;
      messenger.setMockMethodCallHandler(channel, (call) async {
        process.stdin.writeln(
          jsonEncode({'method': call.method, 'arguments': call.arguments}),
        );
        await process.stdin.flush();
        if (!await lines.moveNext()) throw StateError('SQLite bridge stopped');
        final reply = jsonDecode(lines.current) as Map<String, dynamic>;
        if (reply.containsKey('error'))
          throw PlatformException(
            code: 'sqlite_error',
            message: reply['error'] as String,
          );
        return reply['result'];
      });
      final db = DatabaseHelper.instance;
      try {
        expect(await db.getCustomers(), isEmpty);
        final id = await db.insertCustomer(
          const Customer(name: 'Ali Khan', phone: '03001234567', chest: 40.25),
        );
        expect((await db.getCustomers('ali')).single.id, id);
        expect((await db.getCustomers('1234')).single.name, 'Ali Khan');
        expect(await db.getCustomers('%'), isEmpty); // LIKE wildcard escaped.
        expect((await db.getCustomer(id))!.chest, 40.25);
        await db.updateCustomer(
          Customer(id: id, name: 'Ali Ahmed', phone: '03001234567', chest: 41),
        );
        expect((await db.getCustomer(id))!.name, 'Ali Ahmed');

        const date = '2026-12-19';
        final orderId = await db.insertOrder(
          OrderModel(
            customerId: id,
            garment: 'Shalwar Kameez',
            quantity: 2,
            clothMeters: 10.5,
            ratePerMeter: 800,
            stitchingCharge: 4000,
            advance: 3000,
            deliveryDate: date,
          ),
        );
        final pending = (await db.getOrders(
          status: OrderStatus.pending,
        )).single;
        expect(pending.customerName, 'Ali Ahmed');
        expect(pending.total, 12400);
        expect(pending.balance, 9400);
        expect((await db.dashboard(date)).due, 1);
        expect((await db.dashboard(date)).pending, 1);
        expect(await db.advanceStatus(orderId, OrderStatus.pending), isTrue);
        expect(await db.advanceStatus(orderId, OrderStatus.pending), isFalse);
        expect((await db.dashboard(date)).ready, 1);
        expect(await db.advanceStatus(orderId, OrderStatus.ready), isTrue);
        expect((await db.dashboard(date)).due, 0);
        expect(
          (await db.getOrders(customerId: id)).single.status,
          OrderStatus.delivered,
        );

        final defaults = await db.getDefaults();
        expect(defaults.clothRates['Kurta'], 2.5);
        await db.saveDefaults(
          GarmentDefaults(
            clothRates: {...defaults.clothRates, 'Kurta': 3.0},
            stitchRates: {...defaults.stitchRates, 'Kurta': 1700},
          ),
        );
        expect((await db.getDefaults()).clothRates['Kurta'], 3.0);
        expect((await db.getDefaults()).stitchRates['Kurta'], 1700);
        expect((await db.getOrders(customerId: id)).single.clothMeters, 10.5);

        // Close and reopen via the same test bridge to verify the physical file.
        final original = await db.db;
        await original.close();
        final reopened = await openDatabase(
          '${directory.path}${Platform.pathSeparator}darzi.db',
          version: 1,
        );
        final persistedCustomer = (await reopened.query('customers')).single;
        expect(persistedCustomer['name'], 'Ali Ahmed');
        expect(
          (await reopened.query('orders')).single['status'],
          OrderStatus.delivered,
        );
        await reopened.execute('PRAGMA foreign_keys=ON');
        await reopened.delete('customers', where: 'id = ?', whereArgs: [id]);
        expect(await reopened.query('orders'), isEmpty);
        await reopened.close();
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await process.stdin.close();
        await lines.cancel();
        await process.exitCode;
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
