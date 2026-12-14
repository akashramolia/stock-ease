import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import 'items/item_detail_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with AutoReload {
  int _period = 2; // 0 today, 1 week, 2 month, 3 year
  Map<String, double> _t = {};
  List<Map<String, Object?>> _top = [];
  List<Item> _items = [];
  bool _loading = true;

  static const _periods = ['Today', 'This week', 'This month', 'This year'];

  (DateTime, DateTime) get _range {
    final now = DateTime.now();
    final today = startOfDay(now);
    final end = today.add(const Duration(days: 1));
    switch (_period) {
      case 0:
        return (today, end);
      case 1:
        return (today.subtract(Duration(days: today.weekday - 1)), end);
      case 2:
        return (DateTime(now.year, now.month, 1), end);
      default:
        return (DateTime(now.year, 1, 1), end);
    }
  }

  @override
  Future<void> reload() async {
    final (from, to) = _range;
    final t = await Db.I.totals(from, to);
    final top = await Db.I.topItems(from, to);
    final items = await Db.I.items();
    if (!mounted) return;
    setState(() {
      _t = t;
      _top = top;
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final stockValue = _items.fold<double>(0, (s, i) => s + i.stockValue);
    final sellValue =
        _items.fold<double>(0, (s, i) => s + (i.stock > 0 ? i.stock * i.sellPrice : 0));
    final profit = (_t['profit'] ?? 0) - (_t['discount'] ?? 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
              children: [
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: List.generate(_periods.length, (i) {
                      final on = i == _period;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_periods[i]),
                          selected: on,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              color: on ? Colors.white : AppColors.text,
                              fontWeight: FontWeight.w500),
                          onSelected: (_) {
                            setState(() => _period = i);
                            reload();
                          },
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                SoftCard(
                  gradient: AppColors.headerGradient,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Profit (${_periods[_period].toLowerCase()})',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                      Text(money(profit),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('Sales minus buying cost of the items sold',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _box('Sales', money(_t['sales'] ?? 0), AppColors.green,
                            Icons.trending_up_rounded)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _box('Purchases', money(_t['purchases'] ?? 0), AppColors.blue,
                            Icons.shopping_cart_rounded)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _box('Money received', money(_t['received'] ?? 0),
                            AppColors.green, Icons.south_west_rounded)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _box('Money given', money(_t['paid'] ?? 0), AppColors.red,
                            Icons.north_east_rounded)),
                  ],
                ),
                const SizedBox(height: 12),
                SoftCard(
                  child: InfoRow('Number of sales', qty(_t['saleCount'] ?? 0), bold: true),
                ),
                const SectionTitle('Top selling items'),
                if (_top.isEmpty)
                  const SoftCard(
                      child: Text('No sales in this time.',
                          style: TextStyle(color: AppColors.textSoft)))
                else
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: List.generate(_top.length, (k) {
                        final r = _top[k];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: k == 0 ? AppColors.gold : AppColors.purpleSoft,
                            foregroundColor: k == 0 ? Colors.white : AppColors.primary,
                            child: Text('${k + 1}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          title: Text('${r['name']}',
                              style: const TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: Text('${qty((r['qty'] as num?) ?? 0)} ${r['unit']} sold'),
                          trailing: Text(money((r['amount'] as num?) ?? 0),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        );
                      }),
                    ),
                  ),
                const SectionTitle('Stock summary (today)'),
                SoftCard(
                  child: Column(
                    children: [
                      InfoRow('Total items', '${_items.length}'),
                      InfoRow('Low / out of stock',
                          '${_items.where((i) => i.isLow || (i.minStock > 0 && i.isOut)).length}',
                          color: AppColors.orange),
                      InfoRow('Stock value (buy price)', money(stockValue), bold: true),
                      InfoRow('Stock value (sell price)', money(sellValue),
                          color: AppColors.green),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_items.isNotEmpty)
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (var k = 0; k < _items.length; k++) ...[
                          if (k > 0) const Divider(indent: 16, endIndent: 16),
                          ListTile(
                            dense: true,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => ItemDetailScreen(itemId: _items[k].id!))),
                            title: Text(_items[k].name,
                                style: const TextStyle(fontWeight: FontWeight.w500)),
                            subtitle: Text('${qty(_items[k].stock)} ${_items[k].unit}'),
                            trailing: Text(money(_items[k].stockValue),
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _box(String label, String value, Color c, IconData icon) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(icon: icon, color: c, size: 36),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c)),
          ),
        ],
      ),
    );
  }
}
