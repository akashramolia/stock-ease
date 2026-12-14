import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Single place for all database work.
class Db {
  Db._();
  static final Db I = Db._();

  Database? _db;

  /// Increases every time data changes, so screens can refresh themselves.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// App settings kept in memory.
  final ValueNotifier<Map<String, String>> settings = ValueNotifier({});

  void _changed() => changes.value++;

  Database get db => _db!;

  Future<void> init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'stock_ease.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        final b = db.batch();
        b.execute('''CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT)''');
        b.execute('''CREATE TABLE items(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          unit TEXT DEFAULT 'pcs',
          category TEXT DEFAULT '',
          buy_price REAL DEFAULT 0,
          sell_price REAL DEFAULT 0,
          min_stock REAL DEFAULT 0,
          color INTEGER DEFAULT 0,
          created_at TEXT)''');
        b.execute('''CREATE TABLE parties(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          phone TEXT DEFAULT '',
          type TEXT DEFAULT 'customer',
          address TEXT DEFAULT '',
          opening_balance REAL DEFAULT 0,
          created_at TEXT)''');
        b.execute('''CREATE TABLE orders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          number TEXT,
          party_id INTEGER,
          date TEXT NOT NULL,
          status TEXT DEFAULT 'pending',
          discount REAL DEFAULT 0,
          total REAL DEFAULT 0,
          note TEXT DEFAULT '',
          created_at TEXT,
          completed_at TEXT)''');
        b.execute('''CREATE TABLE order_lines(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
          item_id INTEGER NOT NULL,
          qty REAL NOT NULL,
          rate REAL NOT NULL)''');
        b.execute('''CREATE TABLE payments(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          party_id INTEGER NOT NULL,
          date TEXT NOT NULL,
          amount REAL NOT NULL,
          direction TEXT NOT NULL,
          mode TEXT DEFAULT 'Cash',
          note TEXT DEFAULT '',
          order_id INTEGER)''');
        b.execute('''CREATE TABLE work_orders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          number TEXT,
          date TEXT NOT NULL,
          output_item_id INTEGER NOT NULL,
          output_qty REAL NOT NULL,
          status TEXT DEFAULT 'pending',
          note TEXT DEFAULT '')''');
        b.execute('''CREATE TABLE work_order_inputs(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          work_order_id INTEGER NOT NULL REFERENCES work_orders(id) ON DELETE CASCADE,
          item_id INTEGER NOT NULL,
          qty REAL NOT NULL)''');
        b.execute('''CREATE TABLE stock_moves(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          item_id INTEGER NOT NULL,
          date TEXT NOT NULL,
          qty REAL NOT NULL,
          type TEXT NOT NULL,
          ref_id INTEGER,
          note TEXT DEFAULT '')''');
        b.execute('CREATE INDEX idx_moves_item ON stock_moves(item_id)');
        b.execute('CREATE INDEX idx_lines_order ON order_lines(order_id)');
        b.execute('CREATE INDEX idx_pay_party ON payments(party_id)');
        await b.commit(noResult: true);
      },
    );
    await _loadSettings();
  }

  static String _now() => DateTime.now().toIso8601String();
  static String _iso(DateTime d) => d.toIso8601String();

  // ---------------------------------------------------------------- settings

  Future<void> _loadSettings() async {
    final rows = await db.query('settings');
    settings.value = {
      for (final r in rows) r['key'] as String: (r['value'] ?? '') as String,
    };
  }

  String setting(String key, [String fallback = '']) =>
      settings.value[key] ?? fallback;

  bool get workOrdersOn => setting('work_orders', '0') == '1';
  String get businessName => setting('business_name', 'My Shop');
  String get currency => setting('currency', '₹');

  Future<void> saveSetting(String key, String value) async {
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
    settings.value = {...settings.value, key: value};
    _changed();
  }

  // ------------------------------------------------------------------- items

  static const _stockSql =
      '(SELECT COALESCE(SUM(qty),0) FROM stock_moves m WHERE m.item_id = i.id)';

  Future<List<Item>> items({String search = ''}) async {
    final rows = await db.rawQuery(
      'SELECT i.*, $_stockSql AS stock FROM items i '
      'WHERE i.name LIKE ? OR i.category LIKE ? ORDER BY i.name COLLATE NOCASE',
      ['%$search%', '%$search%'],
    );
    return rows.map(Item.fromMap).toList();
  }

  Future<Item?> item(int id) async {
    final rows = await db.rawQuery(
        'SELECT i.*, $_stockSql AS stock FROM items i WHERE i.id = ?', [id]);
    return rows.isEmpty ? null : Item.fromMap(rows.first);
  }

  Future<List<String>> categories() async {
    final rows = await db.rawQuery(
        "SELECT DISTINCT category FROM items WHERE category <> '' ORDER BY category");
    return rows.map((r) => r['category'] as String).toList();
  }

  Future<int> saveItem(Item item, {double openingStock = 0}) async {
    if (item.id != null) {
      await db.update('items', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
      _changed();
      return item.id!;
    }
    final id = await db.transaction((txn) async {
      final newId = await txn.insert('items', {...item.toMap(), 'created_at': _now()});
      if (openingStock != 0) {
        await txn.insert('stock_moves', {
          'item_id': newId,
          'date': _now(),
          'qty': openingStock,
          'type': 'opening',
          'note': 'Opening stock',
        });
      }
      return newId;
    });
    _changed();
    return id;
  }

  /// Returns false when the item is used in orders and cannot be deleted.
  Future<bool> deleteItem(int id) async {
    final used = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT (SELECT COUNT(*) FROM order_lines WHERE item_id = ?) + '
            '(SELECT COUNT(*) FROM work_orders WHERE output_item_id = ?) + '
            '(SELECT COUNT(*) FROM work_order_inputs WHERE item_id = ?)',
            [id, id, id])) ??
        0;
    if (used > 0) return false;
    await db.transaction((txn) async {
      await txn.delete('stock_moves', where: 'item_id = ?', whereArgs: [id]);
      await txn.delete('items', where: 'id = ?', whereArgs: [id]);
    });
    _changed();
    return true;
  }

  Future<List<StockMove>> stockMoves(int itemId) async {
    final rows = await db.query('stock_moves',
        where: 'item_id = ?', whereArgs: [itemId], orderBy: 'date ASC, id ASC');
    double bal = 0;
    final list = <StockMove>[];
    for (final r in rows) {
      final q = (r['qty'] as num).toDouble();
      bal += q;
      list.add(StockMove(
        id: r['id'] as int,
        date: DateTime.parse(r['date'] as String),
        qty: q,
        type: r['type'] as String,
        note: (r['note'] ?? '') as String,
        balance: bal,
      ));
    }
    return list.reversed.toList();
  }

  Future<void> adjustStock(int itemId, double qty, String reason) async {
    await db.insert('stock_moves', {
      'item_id': itemId,
      'date': _now(),
      'qty': qty,
      'type': 'adjust',
      'note': reason,
    });
    _changed();
  }

  // ----------------------------------------------------------------- parties

  static const _balanceSql = '''(p.opening_balance
    + COALESCE((SELECT SUM(total) FROM orders o WHERE o.party_id = p.id AND o.status = 'completed' AND o.type = 'sale'), 0)
    - COALESCE((SELECT SUM(total) FROM orders o WHERE o.party_id = p.id AND o.status = 'completed' AND o.type = 'purchase'), 0)
    - COALESCE((SELECT SUM(amount) FROM payments y WHERE y.party_id = p.id AND y.direction = 'in'), 0)
    + COALESCE((SELECT SUM(amount) FROM payments y WHERE y.party_id = p.id AND y.direction = 'out'), 0))''';

  Future<List<Party>> parties({String? type, String search = ''}) async {
    final where = <String>['p.name LIKE ?'];
    final args = <Object>['%$search%'];
    if (type != null) {
      where.add('p.type = ?');
      args.add(type);
    }
    final rows = await db.rawQuery(
      'SELECT p.*, $_balanceSql AS balance FROM parties p '
      'WHERE ${where.join(' AND ')} ORDER BY p.name COLLATE NOCASE',
      args,
    );
    return rows.map(Party.fromMap).toList();
  }

  Future<Party?> party(int id) async {
    final rows = await db.rawQuery(
        'SELECT p.*, $_balanceSql AS balance FROM parties p WHERE p.id = ?', [id]);
    return rows.isEmpty ? null : Party.fromMap(rows.first);
  }

  Future<int> saveParty(Party party) async {
    int id;
    if (party.id != null) {
      await db.update('parties', party.toMap(), where: 'id = ?', whereArgs: [party.id]);
      id = party.id!;
    } else {
      id = await db.insert('parties', {...party.toMap(), 'created_at': _now()});
    }
    _changed();
    return id;
  }

  Future<bool> deleteParty(int id) async {
    final used = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT (SELECT COUNT(*) FROM orders WHERE party_id = ?) + '
            '(SELECT COUNT(*) FROM payments WHERE party_id = ?)',
            [id, id])) ??
        0;
    if (used > 0) return false;
    await db.delete('parties', where: 'id = ?', whereArgs: [id]);
    _changed();
    return true;
  }

  Future<List<LedgerEntry>> ledger(int partyId) async {
    final pt = await party(partyId);
    if (pt == null) return [];
    final entries = <LedgerEntry>[];

    final orders = await db.query('orders',
        where: "party_id = ? AND status = 'completed'", whereArgs: [partyId]);
    for (final o in orders) {
      final sale = o['type'] == 'sale';
      final total = (o['total'] as num).toDouble();
      entries.add(LedgerEntry(
        date: DateTime.parse((o['completed_at'] ?? o['date']) as String),
        title: sale ? 'Sale ${o['number']}' : 'Purchase ${o['number']}',
        subtitle: sale ? 'Goods given' : 'Goods taken',
        change: sale ? total : -total,
        orderId: o['id'] as int,
      ));
    }

    final pays = await db.query('payments', where: 'party_id = ?', whereArgs: [partyId]);
    for (final y in pays) {
      final inn = y['direction'] == 'in';
      final amt = (y['amount'] as num).toDouble();
      final note = (y['note'] ?? '') as String;
      entries.add(LedgerEntry(
        date: DateTime.parse(y['date'] as String),
        title: inn ? 'Payment received' : 'Payment given',
        subtitle: '${y['mode']}${note.isEmpty ? '' : ' • $note'}',
        change: inn ? -amt : amt,
        paymentId: y['id'] as int,
      ));
    }

    entries.sort((a, b) => a.date.compareTo(b.date));
    double bal = pt.openingBalance;
    final result = <LedgerEntry>[];
    if (pt.openingBalance != 0) {
      result.add(LedgerEntry(
        date: DateTime(2000),
        title: 'Opening balance',
        subtitle: 'Old balance',
        change: pt.openingBalance,
        balance: bal,
      ));
    }
    for (final e in entries) {
      bal += e.change;
      result.add(LedgerEntry(
        date: e.date,
        title: e.title,
        subtitle: e.subtitle,
        change: e.change,
        balance: bal,
        orderId: e.orderId,
        paymentId: e.paymentId,
      ));
    }
    return result.reversed.toList();
  }

  Future<void> addPayment(Payment pay) async {
    await db.insert('payments', {
      'party_id': pay.partyId,
      'date': _iso(pay.date),
      'amount': pay.amount,
      'direction': pay.direction,
      'mode': pay.mode,
      'note': pay.note,
      'order_id': pay.orderId,
    });
    _changed();
  }

  Future<void> deletePayment(int id) async {
    await db.delete('payments', where: 'id = ?', whereArgs: [id]);
    _changed();
  }

  // ------------------------------------------------------------------ orders

  static const _orderSelect = '''SELECT o.*, p.name AS party_name,
    COALESCE((SELECT SUM(amount) FROM payments y WHERE y.order_id = o.id), 0) AS paid
    FROM orders o LEFT JOIN parties p ON p.id = o.party_id''';

  Future<List<Order>> orders({String? type, String? status, int? partyId, int? limit}) async {
    final where = <String>[];
    final args = <Object>[];
    if (type != null) {
      where.add('o.type = ?');
      args.add(type);
    }
    if (status != null) {
      where.add('o.status = ?');
      args.add(status);
    }
    if (partyId != null) {
      where.add('o.party_id = ?');
      args.add(partyId);
    }
    final rows = await db.rawQuery(
      '$_orderSelect ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
      'ORDER BY o.date DESC, o.id DESC ${limit != null ? 'LIMIT $limit' : ''}',
      args,
    );
    return rows.map((r) => Order.fromMap(r)).toList();
  }

  Future<Order?> order(int id) async {
    final rows = await db.rawQuery('$_orderSelect WHERE o.id = ?', [id]);
    if (rows.isEmpty) return null;
    final lines = await db.rawQuery(
      'SELECT l.*, i.name AS item_name, i.unit AS unit, i.buy_price AS buy_price '
      'FROM order_lines l LEFT JOIN items i ON i.id = l.item_id '
      'WHERE l.order_id = ? ORDER BY l.id',
      [id],
    );
    return Order.fromMap(rows.first, lines.map(OrderLine.fromMap).toList());
  }

  Future<String> _nextNumber(DatabaseExecutor ex, String table, String prefix,
      [String? type]) async {
    final count = Sqflite.firstIntValue(await ex.rawQuery(
          type == null
              ? 'SELECT COUNT(*) FROM $table'
              : 'SELECT COUNT(*) FROM $table WHERE type = ?',
          type == null ? [] : [type],
        )) ??
        0;
    return '$prefix-${(count + 1).toString().padLeft(4, '0')}';
  }

  /// Saves an order. When [complete] is true the stock is updated now.
  /// [paidNow] creates a payment entry (needs a party).
  Future<int> saveOrder({
    required String type,
    int? partyId,
    required DateTime date,
    required List<OrderLine> lines,
    double discount = 0,
    String note = '',
    bool complete = false,
    double paidNow = 0,
  }) async {
    final subtotal = lines.fold<double>(0, (s, l) => s + l.amount);
    final total = (subtotal - discount) < 0 ? 0.0 : subtotal - discount;
    final id = await db.transaction((txn) async {
      final number = await _nextNumber(txn, 'orders', type == 'sale' ? 'SO' : 'PO', type);
      final newId = await txn.insert('orders', {
        'type': type,
        'number': number,
        'party_id': partyId,
        'date': _iso(date),
        'status': 'pending',
        'discount': discount,
        'total': total,
        'note': note,
        'created_at': _now(),
      });
      for (final l in lines) {
        await txn.insert('order_lines', {
          'order_id': newId,
          'item_id': l.itemId,
          'qty': l.qty,
          'rate': l.rate,
        });
      }
      if (complete) {
        await _completeOrder(txn, newId, type, number, lines, date);
      }
      if (paidNow > 0 && partyId != null) {
        await txn.insert('payments', {
          'party_id': partyId,
          'date': _iso(date),
          'amount': paidNow,
          'direction': type == 'sale' ? 'in' : 'out',
          'mode': 'Cash',
          'note': 'For $number',
          'order_id': newId,
        });
      }
      return newId;
    });
    _changed();
    return id;
  }

  Future<void> _completeOrder(Transaction txn, int id, String type, String number,
      List<OrderLine> lines, DateTime when) async {
    final sign = type == 'sale' ? -1 : 1;
    for (final l in lines) {
      await txn.insert('stock_moves', {
        'item_id': l.itemId,
        'date': _iso(when),
        'qty': l.qty * sign,
        'type': type,
        'ref_id': id,
        'note': number,
      });
    }
    await txn.update('orders', {'status': 'completed', 'completed_at': _iso(when)},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Marks a pending order as received (purchase) or delivered (sale).
  Future<void> completeOrder(int id, {double paidNow = 0}) async {
    final o = await order(id);
    if (o == null || !o.isPending) return;
    await db.transaction((txn) async {
      final now = DateTime.now();
      await _completeOrder(txn, id, o.type, o.number, o.lines, now);
      if (paidNow > 0 && o.partyId != null) {
        await txn.insert('payments', {
          'party_id': o.partyId,
          'date': _iso(now),
          'amount': paidNow,
          'direction': o.isSale ? 'in' : 'out',
          'mode': 'Cash',
          'note': 'For ${o.number}',
          'order_id': id,
        });
      }
    });
    _changed();
  }

  /// Cancels an order. If it was completed, stock and its payments are reversed.
  Future<void> cancelOrder(int id) async {
    await db.transaction((txn) async {
      await txn.delete('stock_moves',
          where: "ref_id = ? AND type IN ('sale','purchase')", whereArgs: [id]);
      await txn.delete('payments', where: 'order_id = ?', whereArgs: [id]);
      await txn.update('orders', {'status': 'cancelled'}, where: 'id = ?', whereArgs: [id]);
    });
    _changed();
  }

  Future<void> deleteOrder(int id) async {
    await db.transaction((txn) async {
      await txn.delete('stock_moves',
          where: "ref_id = ? AND type IN ('sale','purchase')", whereArgs: [id]);
      await txn.delete('payments', where: 'order_id = ?', whereArgs: [id]);
      await txn.delete('order_lines', where: 'order_id = ?', whereArgs: [id]);
      await txn.delete('orders', where: 'id = ?', whereArgs: [id]);
    });
    _changed();
  }

  // ------------------------------------------------------------- work orders

  Future<List<WorkOrder>> workOrders() async {
    final rows = await db.rawQuery(
      'SELECT w.*, i.name AS output_name, i.unit AS output_unit FROM work_orders w '
      'LEFT JOIN items i ON i.id = w.output_item_id ORDER BY w.date DESC, w.id DESC',
    );
    return rows
        .map((r) => WorkOrder(
              id: r['id'] as int,
              number: (r['number'] ?? '') as String,
              date: DateTime.parse(r['date'] as String),
              outputItemId: r['output_item_id'] as int,
              outputName: (r['output_name'] ?? '') as String,
              outputUnit: (r['output_unit'] ?? '') as String,
              outputQty: (r['output_qty'] as num).toDouble(),
              status: (r['status'] ?? 'pending') as String,
              note: (r['note'] ?? '') as String,
            ))
        .toList();
  }

  Future<WorkOrder?> workOrder(int id) async {
    final all = await workOrders();
    final w = all.where((e) => e.id == id).firstOrNull;
    if (w == null) return null;
    final rows = await db.rawQuery(
      'SELECT x.*, i.name AS item_name, i.unit AS unit FROM work_order_inputs x '
      'LEFT JOIN items i ON i.id = x.item_id WHERE x.work_order_id = ?',
      [id],
    );
    return WorkOrder(
      id: w.id,
      number: w.number,
      date: w.date,
      outputItemId: w.outputItemId,
      outputName: w.outputName,
      outputUnit: w.outputUnit,
      outputQty: w.outputQty,
      status: w.status,
      note: w.note,
      inputs: rows
          .map((r) => OrderLine(
                itemId: r['item_id'] as int,
                itemName: (r['item_name'] ?? '') as String,
                unit: (r['unit'] ?? '') as String,
                qty: (r['qty'] as num).toDouble(),
                rate: 0,
              ))
          .toList(),
    );
  }

  Future<int> saveWorkOrder({
    required int outputItemId,
    required double outputQty,
    required List<OrderLine> inputs,
    required DateTime date,
    String note = '',
    bool complete = false,
  }) async {
    final id = await db.transaction((txn) async {
      final number = await _nextNumber(txn, 'work_orders', 'WO');
      final newId = await txn.insert('work_orders', {
        'number': number,
        'date': _iso(date),
        'output_item_id': outputItemId,
        'output_qty': outputQty,
        'status': 'pending',
        'note': note,
      });
      for (final l in inputs) {
        await txn.insert('work_order_inputs',
            {'work_order_id': newId, 'item_id': l.itemId, 'qty': l.qty});
      }
      if (complete) {
        await _completeWorkOrder(txn, newId, number, outputItemId, outputQty, inputs);
      }
      return newId;
    });
    _changed();
    return id;
  }

  Future<void> _completeWorkOrder(Transaction txn, int id, String number,
      int outputItemId, double outputQty, List<OrderLine> inputs) async {
    final now = _now();
    for (final l in inputs) {
      await txn.insert('stock_moves', {
        'item_id': l.itemId,
        'date': now,
        'qty': -l.qty,
        'type': 'wo_out',
        'ref_id': id,
        'note': number,
      });
    }
    await txn.insert('stock_moves', {
      'item_id': outputItemId,
      'date': now,
      'qty': outputQty,
      'type': 'wo_in',
      'ref_id': id,
      'note': number,
    });
    await txn.update('work_orders', {'status': 'completed'},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> completeWorkOrder(int id) async {
    final w = await workOrder(id);
    if (w == null || !w.isPending) return;
    await db.transaction((txn) async {
      await _completeWorkOrder(txn, id, w.number, w.outputItemId, w.outputQty, w.inputs);
    });
    _changed();
  }

  Future<void> deleteWorkOrder(int id) async {
    await db.transaction((txn) async {
      await txn.delete('stock_moves',
          where: "ref_id = ? AND type IN ('wo_in','wo_out')", whereArgs: [id]);
      await txn.delete('work_order_inputs', where: 'work_order_id = ?', whereArgs: [id]);
      await txn.delete('work_orders', where: 'id = ?', whereArgs: [id]);
    });
    _changed();
  }

  // --------------------------------------------------------------- dashboard

  Future<Map<String, double>> totals(DateTime from, DateTime to) async {
    final f = _iso(from);
    final t = _iso(to);
    Future<double> one(String sql, List<Object> args) async {
      final r = await db.rawQuery(sql, args);
      final v = r.first.values.first;
      return v == null ? 0 : (v as num).toDouble();
    }

    final sales = await one(
        "SELECT SUM(total) FROM orders WHERE type='sale' AND status='completed' AND completed_at >= ? AND completed_at < ?",
        [f, t]);
    final purchases = await one(
        "SELECT SUM(total) FROM orders WHERE type='purchase' AND status='completed' AND completed_at >= ? AND completed_at < ?",
        [f, t]);
    final cost = await one(
        "SELECT SUM(l.qty * COALESCE(i.buy_price,0)) FROM order_lines l JOIN orders o ON o.id = l.order_id "
        "LEFT JOIN items i ON i.id = l.item_id "
        "WHERE o.type='sale' AND o.status='completed' AND o.completed_at >= ? AND o.completed_at < ?",
        [f, t]);
    final discount = await one(
        "SELECT SUM(discount) FROM orders WHERE type='sale' AND status='completed' AND completed_at >= ? AND completed_at < ?",
        [f, t]);
    final received = await one(
        "SELECT SUM(amount) FROM payments WHERE direction='in' AND date >= ? AND date < ?", [f, t]);
    final paid = await one(
        "SELECT SUM(amount) FROM payments WHERE direction='out' AND date >= ? AND date < ?", [f, t]);
    final saleCount = await one(
        "SELECT COUNT(*) FROM orders WHERE type='sale' AND status='completed' AND completed_at >= ? AND completed_at < ?",
        [f, t]);
    return {
      'sales': sales,
      'purchases': purchases,
      'profit': sales - cost,
      'discount': discount,
      'received': received,
      'paid': paid,
      'saleCount': saleCount,
    };
  }

  /// Daily sales for the last [days] days, oldest first.
  Future<List<double>> dailySales(int days) async {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day).subtract(Duration(days: days - 1));
    final rows = await db.rawQuery(
      "SELECT substr(completed_at,1,10) AS d, SUM(total) AS s FROM orders "
      "WHERE type='sale' AND status='completed' AND completed_at >= ? GROUP BY d",
      [_iso(start)],
    );
    final map = {for (final r in rows) r['d'] as String: (r['s'] as num).toDouble()};
    return List.generate(days, (i) {
      final d = start.add(Duration(days: i));
      final key = d.toIso8601String().substring(0, 10);
      return map[key] ?? 0;
    });
  }

  Future<List<Map<String, Object?>>> topItems(DateTime from, DateTime to, {int limit = 5}) {
    return db.rawQuery(
      "SELECT i.name AS name, i.unit AS unit, SUM(l.qty) AS qty, SUM(l.qty * l.rate) AS amount "
      "FROM order_lines l JOIN orders o ON o.id = l.order_id JOIN items i ON i.id = l.item_id "
      "WHERE o.type='sale' AND o.status='completed' AND o.completed_at >= ? AND o.completed_at < ? "
      "GROUP BY l.item_id ORDER BY amount DESC LIMIT $limit",
      [_iso(from), _iso(to)],
    );
  }

  Future<Map<String, double>> balances() async {
    final list = await parties();
    double get = 0, give = 0;
    for (final p in list) {
      if (p.balance > 0) get += p.balance;
      if (p.balance < 0) give += -p.balance;
    }
    return {'get': get, 'give': give};
  }

  Future<int> pendingCount() async {
    return Sqflite.firstIntValue(
            await db.rawQuery("SELECT COUNT(*) FROM orders WHERE status='pending'")) ??
        0;
  }

  // -------------------------------------------------------------------- misc

  Future<void> clearAll() async {
    await db.transaction((txn) async {
      for (final t in [
        'stock_moves',
        'work_order_inputs',
        'work_orders',
        'payments',
        'order_lines',
        'orders',
        'parties',
        'items',
      ]) {
        await txn.delete(t);
      }
    });
    _changed();
  }

  /// Fills the app with example data so a new user can see how it works.
  Future<void> loadDemoData() async {
    final now = DateTime.now();
    final rice = await saveItem(
        Item(name: 'Basmati Rice', unit: 'kg', category: 'Grocery', buyPrice: 80, sellPrice: 95, minStock: 20, color: 0),
        openingStock: 60);
    final sugar = await saveItem(
        Item(name: 'Sugar', unit: 'kg', category: 'Grocery', buyPrice: 40, sellPrice: 46, minStock: 25, color: 2),
        openingStock: 30);
    final oil = await saveItem(
        Item(name: 'Sunflower Oil 1L', unit: 'pcs', category: 'Grocery', buyPrice: 135, sellPrice: 155, minStock: 10, color: 3),
        openingStock: 24);
    final soap = await saveItem(
        Item(name: 'Bath Soap', unit: 'pcs', category: 'Personal care', buyPrice: 28, sellPrice: 35, minStock: 15, color: 6),
        openingStock: 8);
    final tea = await saveItem(
        Item(name: 'Tea Powder 250g', unit: 'pcs', category: 'Grocery', buyPrice: 110, sellPrice: 130, minStock: 10, color: 7),
        openingStock: 40);

    final ramesh = await saveParty(Party(name: 'Ramesh Traders', phone: '9876543210', type: 'supplier'));
    final sunita = await saveParty(Party(name: 'Sunita Patel', phone: '9123456780', type: 'customer'));
    final mohan = await saveParty(Party(name: 'Mohan Kirana', phone: '9988776655', type: 'customer', openingBalance: 500));

    await saveOrder(
      type: 'purchase',
      partyId: ramesh,
      date: now.subtract(const Duration(days: 5)),
      lines: [OrderLine(itemId: sugar, qty: 50, rate: 40), OrderLine(itemId: oil, qty: 12, rate: 135)],
      complete: true,
      paidNow: 2000,
    );
    for (var d = 6; d >= 0; d--) {
      await saveOrder(
        type: 'sale',
        partyId: d.isEven ? sunita : mohan,
        date: now.subtract(Duration(days: d, hours: 2)),
        lines: [
          OrderLine(itemId: rice, qty: (3 + d).toDouble(), rate: 95),
          OrderLine(itemId: tea, qty: (1 + d % 3).toDouble(), rate: 130),
          if (d % 2 == 1) OrderLine(itemId: oil, qty: 2, rate: 155),
        ],
        complete: true,
        paidNow: d.isEven ? 500 : 0,
      );
    }
    await saveOrder(
      type: 'purchase',
      partyId: ramesh,
      date: now,
      lines: [OrderLine(itemId: soap, qty: 48, rate: 28)],
      note: 'Deliver by Friday',
    );
    await saveOrder(
      type: 'sale',
      partyId: mohan,
      date: now,
      lines: [OrderLine(itemId: rice, qty: 10, rate: 92), OrderLine(itemId: sugar, qty: 10, rate: 45)],
      note: 'Home delivery',
    );
  }
}
