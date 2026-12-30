"""Test-only host SQLite bridge for sqflite's Flutter platform channel.
No dependencies beyond Python 3's sqlite3 module. Never included in the app.
"""
import json
import sqlite3
import sys

connection = None

def handle(method, args):
    global connection
    if method == 'getDatabasesPath':
        return sys.argv[1]
    if method == 'openDatabase':
        connection = sqlite3.connect(args['path'], isolation_level=None)
        connection.row_factory = sqlite3.Row
        return {'id': 1}
    if method == 'closeDatabase':
        connection.close()
        connection = None
        return None
    if method == 'batch':
        results = [{'result': handle(op['method'], op)} for op in args['operations']]
        return None if args.get('noResult') else results
    if method in ('execute', 'query', 'insert', 'update'):
        cursor = connection.execute(args['sql'], args.get('arguments') or [])
        if method == 'query':
            return [dict(row) for row in cursor.fetchall()]
        if method == 'insert':
            return cursor.lastrowid
        if method == 'update':
            return cursor.rowcount
        return None
    raise ValueError('Unsupported platform method: ' + method)

for line in sys.stdin:
    try:
        request = json.loads(line)
        result = handle(request['method'], request.get('arguments') or {})
        print(json.dumps({'result': result}), flush=True)
    except Exception as error:
        print(json.dumps({'error': str(error)}), flush=True)
if connection is not None:
    connection.close()
