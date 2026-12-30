import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';
import '../models/order_model.dart';
import '../logic/cloth_calc.dart';

class DashboardData {
  final int due, pending, ready;
  final List<OrderModel> dueOrders;
  const DashboardData(this.due, this.pending, this.ready, this.dueOrders);
}

class DatabaseHelper {
  static final instance = DatabaseHelper._();
  DatabaseHelper._();
  Future<Database>? _opening;

  Future<Database> get db => _opening ??= _open().catchError((Object error) {
    _opening = null;
    throw error;
  });

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'darzi.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE customers(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL CHECK(length(trim(name)) > 0),
          phone TEXT NOT NULL DEFAULT '',
          chest REAL NOT NULL DEFAULT 0, waist REAL NOT NULL DEFAULT 0,
          shoulder REAL NOT NULL DEFAULT 0, sleeve REAL NOT NULL DEFAULT 0,
          neck REAL NOT NULL DEFAULT 0, shirt_length REAL NOT NULL DEFAULT 0,
          trouser_length REAL NOT NULL DEFAULT 0, trouser_waist REAL NOT NULL DEFAULT 0
        )''');
        await d.execute('''CREATE TABLE orders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
          garment TEXT NOT NULL, quantity INTEGER NOT NULL CHECK(quantity > 0),
          cloth_meters REAL NOT NULL CHECK(cloth_meters >= 0),
          rate_per_meter REAL NOT NULL CHECK(rate_per_meter >= 0),
          stitching_charge REAL NOT NULL CHECK(stitching_charge >= 0),
          advance REAL NOT NULL CHECK(advance >= 0 AND advance <= ROUND(cloth_meters * rate_per_meter + stitching_charge, 2) + 0.000001),
          delivery_date TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'Pending' CHECK(status IN ('Pending','Ready','Delivered'))
        )''');
        await d.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value REAL NOT NULL CHECK(value >= 0))',
        );
        await d.execute(
          'CREATE INDEX idx_customer_name ON customers(name COLLATE NOCASE)',
        );
        await d.execute(
          'CREATE INDEX idx_orders_customer ON orders(customer_id, delivery_date)',
        );
        await d.execute(
          'CREATE INDEX idx_orders_status_date ON orders(status, delivery_date)',
        );
        await d.execute(
          'CREATE INDEX idx_orders_date ON orders(delivery_date)',
        );
      },
    );
  }

  Future<int> insertCustomer(Customer c) async =>
      (await db).insert('customers', c.toMap());

  Future<int> updateCustomer(Customer c) async => (await db).update(
    'customers',
    c.toMap()..remove('id'),
    where: 'id = ?',
    whereArgs: [c.id],
  );

  Future<int> deleteCustomer(int id) async =>
      (await db).delete('customers', where: 'id = ?', whereArgs: [id]);

  Future<Customer?> getCustomer(int id) async {
    final rows = await (await db).query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : Customer.fromMap(rows.first);
  }

  Future<List<Customer>> getCustomers([String query = '']) async {
    final search = query
        .trim()
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final rows = await (await db).query(
      'customers',
      where: search.isEmpty
          ? null
          : "name LIKE ? ESCAPE '\\' OR phone LIKE ? ESCAPE '\\'",
      whereArgs: search.isEmpty ? null : ['%$search%', '%$search%'],
      orderBy: 'name COLLATE NOCASE, id',
    );
    return rows.map(Customer.fromMap).toList();
  }

  Future<int> insertOrder(OrderModel order) async =>
      (await db).insert('orders', order.toMap());

  Future<List<OrderModel>> getOrders({String? status, int? customerId}) async {
    final conditions = <String>[];
    final args = <Object>[];
    if (status != null) {
      conditions.add('o.status = ?');
      args.add(status);
    }
    if (customerId != null) {
      conditions.add('o.customer_id = ?');
      args.add(customerId);
    }
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await (await db).rawQuery(
      'SELECT o.*, c.name AS customer_name FROM orders o JOIN customers c ON c.id=o.customer_id $where ORDER BY o.delivery_date ${status == OrderStatus.delivered ? 'DESC' : 'ASC'}, o.id DESC',
      args,
    );
    return rows.map(OrderModel.fromMap).toList();
  }

  Future<bool> advanceStatus(int id, String current) async {
    final next = OrderStatus.next(current);
    if (next == null) return false;
    final count = await (await db).update(
      'orders',
      {'status': next},
      where: 'id = ? AND status = ?',
      whereArgs: [id, current],
    );
    return count == 1;
  }

  Future<DashboardData> dashboard(String today) async {
    final database = await db;
    return database.transaction((txn) async {
      final counts = await txn.rawQuery(
        '''SELECT
        COUNT(CASE WHEN delivery_date = ? AND status != 'Delivered' THEN 1 END) AS due,
        COUNT(CASE WHEN status = 'Pending' THEN 1 END) AS pending,
        COUNT(CASE WHEN status = 'Ready' THEN 1 END) AS ready
        FROM orders''',
        [today],
      );
      final dueOrders = await txn.rawQuery(
        '''SELECT o.*, c.name AS customer_name
        FROM orders o JOIN customers c ON c.id=o.customer_id
        WHERE o.delivery_date = ? AND o.status != 'Delivered' ORDER BY o.id DESC''',
        [today],
      );
      final c = counts.first;
      return DashboardData(
        c['due'] as int,
        c['pending'] as int,
        c['ready'] as int,
        dueOrders.map(OrderModel.fromMap).toList(),
      );
    });
  }

  Future<GarmentDefaults> getDefaults() async {
    final rows = await (await db).query('settings');
    final values = {
      for (final r in rows) r['key'] as String: (r['value'] as num).toDouble(),
    };
    return GarmentDefaults(
      clothRates: {
        for (final g in GarmentDefaults.cloth.keys)
          g: values['cloth_$g'] ?? GarmentDefaults.cloth[g]!,
      },
      stitchRates: {
        for (final g in GarmentDefaults.stitch.keys)
          g: values['stitch_$g'] ?? GarmentDefaults.stitch[g]!,
      },
    );
  }

  Future<void> saveDefaults(GarmentDefaults defaults) async {
    final database = await db;
    final batch = database.batch();
    for (final g in GarmentDefaults.cloth.keys) {
      batch.insert('settings', {
        'key': 'cloth_$g',
        'value': defaults.clothRates[g]!,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      batch.insert('settings', {
        'key': 'stitch_$g',
        'value': defaults.stitchRates[g]!,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
