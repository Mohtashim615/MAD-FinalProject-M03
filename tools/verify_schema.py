"""Host-side SQLite schema regression checks (standard-library Python only).
Runs SQL taken directly from database_helper.dart; does not emulate the Android plugin.
"""
import re
import sqlite3
import tempfile
from pathlib import Path

source = (Path(__file__).resolve().parents[1] / 'lib/db/database_helper.dart').read_text()
schema = re.findall(r"'''(CREATE TABLE [\s\S]*?)'''", source)
schema += re.findall(r"'(CREATE TABLE settings[^']*)'", source)
schema += re.findall(r"'(CREATE INDEX [^']*)'", source)
assert len(schema) == 7, f"Expected 3 tables and 4 indexes, got {len(schema)}"
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / 'darzi-test.db'
    with sqlite3.connect(path) as db:
        db.execute('PRAGMA foreign_keys=ON')
        for stmt in schema:
            db.execute(stmt)
        customer_id = db.execute("INSERT INTO customers(name,phone,chest) VALUES (?,?,?)", ('Ali Khan', '03001234567', 39.5)).lastrowid
        assert db.execute("SELECT name FROM customers WHERE name LIKE ? OR phone LIKE ?", ('%Ali%', '%1234%')).fetchone() == ('Ali Khan',)
        db.execute('UPDATE customers SET chest=? WHERE id=?', (40.5, customer_id))
        assert db.execute('SELECT chest FROM customers WHERE id=?', (customer_id,)).fetchone() == (40.5,)
        order_fields = '(customer_id,garment,quantity,cloth_meters,rate_per_meter,stitching_charge,advance,delivery_date)'
        order = (customer_id, 'Shalwar Kameez', 2, 10.5, 800, 4000, 3000, '2026-12-19')
        order_id = db.execute(f'INSERT INTO orders{order_fields} VALUES (?,?,?,?,?,?,?,?)', order).lastrowid
        assert db.execute('SELECT status FROM orders WHERE id=?', (order_id,)).fetchone() == ('Pending',)
        assert db.execute("SELECT count(*) FROM orders WHERE delivery_date=? AND status!='Delivered'", ('2026-12-19',)).fetchone() == (1,)
        assert db.execute('SELECT ROUND(cloth_meters*rate_per_meter+stitching_charge-advance,2) FROM orders WHERE id=?', (order_id,)).fetchone() == (9400.0,)
        assert db.execute("UPDATE orders SET status='Ready' WHERE id=? AND status='Pending'", (order_id,)).rowcount == 1
        assert db.execute("UPDATE orders SET status='Ready' WHERE id=? AND status='Pending'", (order_id,)).rowcount == 0
        assert db.execute("UPDATE orders SET status='Delivered' WHERE id=? AND status='Ready'", (order_id,)).rowcount == 1
        assert db.execute("SELECT count(*) FROM orders WHERE delivery_date=? AND status!='Delivered'", ('2026-12-19',)).fetchone() == (0,)
        for bad in ((999,'Kurta',1,2.5,800,1500,0,'2026-12-19'), (customer_id,'Kurta',1,2.5,800,1500,9999,'2026-12-19')):
            try:
                db.execute(f'INSERT INTO orders{order_fields} VALUES (?,?,?,?,?,?,?,?)', bad)
            except sqlite3.IntegrityError:
                pass
            else:
                raise AssertionError('Invalid data accepted')
        db.execute('INSERT OR REPLACE INTO settings VALUES (?,?)', ('cloth_Shalwar Kameez', 5.25))
        db.execute('INSERT OR REPLACE INTO settings VALUES (?,?)', ('cloth_Shalwar Kameez', 5.5))
    # Close/reopen another connection: persisted history and settings.
    with sqlite3.connect(path) as db:
        db.execute('PRAGMA foreign_keys=ON')
        assert db.execute('SELECT value FROM settings').fetchone() == (5.5,)
        assert db.execute('SELECT status FROM orders WHERE customer_id=?', (customer_id,)).fetchone() == ('Delivered',)
        db.execute('DELETE FROM customers WHERE id=?', (customer_id,))
        assert db.execute('SELECT count(*) FROM orders').fetchone() == (0,)
print('PASS: schema, search/edit, status transitions, calculations, due count, constraints, settings, persistence, cascade.')
