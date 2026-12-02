import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

class Db {
  static Database? _db;

  static Future<Database> get _d async {
    return _db ??= await _open();
  }

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'mywallet.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount REAL NOT NULL,
            type TEXT NOT NULL,
            category TEXT NOT NULL,
            note TEXT,
            date TEXT NOT NULL,
            source TEXT NOT NULL,
            raw_sms TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE bills(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount REAL NOT NULL,
            day_of_month INTEGER NOT NULL,
            is_income INTEGER NOT NULL,
            last_paid TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE settings(
            k TEXT PRIMARY KEY,
            v TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_tx_date ON transactions(date)');
        await db.execute('CREATE INDEX idx_tx_raw ON transactions(raw_sms)');
      },
    );
  }

  // ---- transactions ----

  static Future<int> insertTx(WalletTx t) async {
    return (await _d).insert('transactions', t.toMap());
  }

  static Future<void> deleteTx(int id) async {
    await (await _d).delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<WalletTx>> txBetween(DateTime start, DateTime end) async {
    final rows = await (await _d).query(
      'transactions',
      where: 'date >= ? AND date < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(WalletTx.fromMap).toList();
  }

  static Future<List<WalletTx>> recentTx(int n) async {
    final rows = await (await _d).query(
      'transactions',
      orderBy: 'date DESC, id DESC',
      limit: n,
    );
    return rows.map(WalletTx.fromMap).toList();
  }

  static Future<double> sumType(TxType type,
      {DateTime? start, DateTime? end}) async {
    final where = StringBuffer('type = ?');
    final args = <Object?>[type.name];
    if (start != null) {
      where.write(' AND date >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.write(' AND date < ?');
      args.add(end.toIso8601String());
    }
    final r = await (await _d).rawQuery(
        'SELECT COALESCE(SUM(amount), 0) AS s FROM transactions WHERE $where',
        args);
    return (r.first['s'] as num).toDouble();
  }

  static Future<bool> smsExists(String raw) async {
    final r = await (await _d).query('transactions',
        columns: ['id'], where: 'raw_sms = ?', whereArgs: [raw], limit: 1);
    return r.isNotEmpty;
  }

  // ---- bills ----

  static Future<List<Bill>> allBills() async {
    final rows = await (await _d).query('bills', orderBy: 'day_of_month ASC');
    return rows.map(Bill.fromMap).toList();
  }

  static Future<int> insertBill(Bill b) async {
    return (await _d).insert('bills', b.toMap());
  }

  static Future<void> deleteBill(int id) async {
    await (await _d).delete('bills', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> markBillPaid(int id, String month) async {
    await (await _d).update('bills', {'last_paid': month},
        where: 'id = ?', whereArgs: [id]);
  }

  // ---- settings ----

  static Future<String?> getSetting(String key) async {
    final rows = await (await _d)
        .query('settings', where: 'k = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['v'] as String?;
  }

  static Future<void> setSetting(String key, String value) async {
    await (await _d).insert('settings', {'k': key, 'v': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}