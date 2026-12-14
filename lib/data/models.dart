/// Plain data classes used across the app.
library;

double _d(Object? v) => v == null ? 0 : (v as num).toDouble();

class Item {
  final int? id;
  final String name;
  final String unit;
  final String category;
  final double buyPrice;
  final double sellPrice;
  final double minStock;
  final int color;
  final double stock; // calculated, not stored

  Item({
    this.id,
    required this.name,
    this.unit = 'pcs',
    this.category = '',
    this.buyPrice = 0,
    this.sellPrice = 0,
    this.minStock = 0,
    this.color = 0,
    this.stock = 0,
  });

  bool get isLow => minStock > 0 && stock <= minStock;
  bool get isOut => stock <= 0;
  double get stockValue => stock > 0 ? stock * buyPrice : 0;

  factory Item.fromMap(Map<String, Object?> m) => Item(
        id: m['id'] as int?,
        name: (m['name'] ?? '') as String,
        unit: (m['unit'] ?? 'pcs') as String,
        category: (m['category'] ?? '') as String,
        buyPrice: _d(m['buy_price']),
        sellPrice: _d(m['sell_price']),
        minStock: _d(m['min_stock']),
        color: (m['color'] ?? 0) as int,
        stock: _d(m['stock']),
      );

  Map<String, Object?> toMap() => {
        'name': name.trim(),
        'unit': unit.trim(),
        'category': category.trim(),
        'buy_price': buyPrice,
        'sell_price': sellPrice,
        'min_stock': minStock,
        'color': color,
      };
}

class Party {
  final int? id;
  final String name;
  final String phone;
  final String type; // customer | supplier
  final String address;
  final double openingBalance; // + they owe you, - you owe them
  final double balance; // calculated

  Party({
    this.id,
    required this.name,
    this.phone = '',
    this.type = 'customer',
    this.address = '',
    this.openingBalance = 0,
    this.balance = 0,
  });

  bool get isCustomer => type == 'customer';

  factory Party.fromMap(Map<String, Object?> m) => Party(
        id: m['id'] as int?,
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        type: (m['type'] ?? 'customer') as String,
        address: (m['address'] ?? '') as String,
        openingBalance: _d(m['opening_balance']),
        balance: _d(m['balance']),
      );

  Map<String, Object?> toMap() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'type': type,
        'address': address.trim(),
        'opening_balance': openingBalance,
      };
}

class OrderLine {
  final int? id;
  final int itemId;
  final String itemName;
  final String unit;
  double qty;
  double rate;
  final double buyPrice;

  OrderLine({
    this.id,
    required this.itemId,
    this.itemName = '',
    this.unit = '',
    required this.qty,
    required this.rate,
    this.buyPrice = 0,
  });

  double get amount => qty * rate;

  factory OrderLine.fromMap(Map<String, Object?> m) => OrderLine(
        id: m['id'] as int?,
        itemId: m['item_id'] as int,
        itemName: (m['item_name'] ?? '') as String,
        unit: (m['unit'] ?? '') as String,
        qty: _d(m['qty']),
        rate: _d(m['rate']),
        buyPrice: _d(m['buy_price']),
      );
}

class Order {
  final int? id;
  final String type; // sale | purchase
  final String number;
  final int? partyId;
  final String partyName;
  final DateTime date;
  final String status; // pending | completed | cancelled
  final double discount;
  final double total;
  final double paid;
  final String note;
  final List<OrderLine> lines;

  Order({
    this.id,
    required this.type,
    this.number = '',
    this.partyId,
    this.partyName = '',
    required this.date,
    this.status = 'pending',
    this.discount = 0,
    this.total = 0,
    this.paid = 0,
    this.note = '',
    this.lines = const [],
  });

  bool get isSale => type == 'sale';
  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  double get due => (total - paid) < 0 ? 0 : total - paid;

  factory Order.fromMap(Map<String, Object?> m, [List<OrderLine> lines = const []]) => Order(
        id: m['id'] as int?,
        type: m['type'] as String,
        number: (m['number'] ?? '') as String,
        partyId: m['party_id'] as int?,
        partyName: (m['party_name'] ?? '') as String,
        date: DateTime.parse(m['date'] as String),
        status: (m['status'] ?? 'pending') as String,
        discount: _d(m['discount']),
        total: _d(m['total']),
        paid: _d(m['paid']),
        note: (m['note'] ?? '') as String,
        lines: lines,
      );
}

class Payment {
  final int? id;
  final int partyId;
  final DateTime date;
  final double amount;
  final String direction; // in = received, out = paid
  final String mode;
  final String note;
  final int? orderId;

  Payment({
    this.id,
    required this.partyId,
    required this.date,
    required this.amount,
    required this.direction,
    this.mode = 'Cash',
    this.note = '',
    this.orderId,
  });
}

class StockMove {
  final int id;
  final DateTime date;
  final double qty;
  final String type;
  final String note;
  final double balance;

  StockMove({
    required this.id,
    required this.date,
    required this.qty,
    required this.type,
    required this.note,
    this.balance = 0,
  });

  String get label {
    switch (type) {
      case 'opening':
        return 'Opening stock';
      case 'purchase':
        return 'Purchased';
      case 'sale':
        return 'Sold';
      case 'adjust':
        return 'Stock adjusted';
      case 'wo_in':
        return 'Made (work order)';
      case 'wo_out':
        return 'Used (work order)';
      default:
        return type;
    }
  }
}

class LedgerEntry {
  final DateTime date;
  final String title;
  final String subtitle;
  final double change; // + increases what they owe you
  final double balance;
  final int? orderId;
  final int? paymentId;

  LedgerEntry({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.change,
    this.balance = 0,
    this.orderId,
    this.paymentId,
  });
}

class WorkOrder {
  final int? id;
  final String number;
  final DateTime date;
  final int outputItemId;
  final String outputName;
  final String outputUnit;
  final double outputQty;
  final String status;
  final String note;
  final List<OrderLine> inputs; // rate unused

  WorkOrder({
    this.id,
    this.number = '',
    required this.date,
    required this.outputItemId,
    this.outputName = '',
    this.outputUnit = '',
    required this.outputQty,
    this.status = 'pending',
    this.note = '',
    this.inputs = const [],
  });

  bool get isPending => status == 'pending';
}
