import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../orders/order_form_screen.dart';
import 'item_form_screen.dart';
import 'stock_adjust_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final int itemId;
  const ItemDetailScreen({super.key, required this.itemId});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> with AutoReload {
  Item? _item;
  List<StockMove> _moves = [];
  bool _loading = true;

  @override
  Future<void> reload() async {
    final item = await Db.I.item(widget.itemId);
    final moves = await Db.I.stockMoves(widget.itemId);
    if (!mounted) return;
    setState(() {
      _item = item;
      _moves = moves;
      _loading = false;
    });
  }

  void _open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final i = _item;
    if (i == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Item not found')));
    }
    final c = itemColor(i.color);
    final Color stockColor =
        i.isOut ? AppColors.red : (i.isLow ? AppColors.orange : AppColors.green);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Item details'),
        actions: [
          IconButton(
            onPressed: () => _open(ItemFormScreen(item: i)),
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Edit',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          SoftCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    LetterAvatar(name: i.name, color: c, size: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.name,
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                          if (i.category.isNotEmpty)
                            Text(i.category, style: const TextStyle(color: AppColors.textSoft)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: stockColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text('Stock in hand', style: TextStyle(color: AppColors.textSoft)),
                      Text('${qty(i.stock)} ${i.unit}',
                          style: TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w700, color: stockColor)),
                      if (i.isLow || i.isOut)
                        Text(
                          i.isOut ? 'Out of stock – buy more' : 'Low stock – buy more soon',
                          style: TextStyle(color: stockColor, fontWeight: FontWeight.w500),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InfoRow('Buy price', '${money(i.buyPrice)} / ${i.unit}'),
                InfoRow('Sell price', '${money(i.sellPrice)} / ${i.unit}'),
                InfoRow('Profit per ${i.unit}', money(i.sellPrice - i.buyPrice),
                    color: i.sellPrice >= i.buyPrice ? AppColors.green : AppColors.red),
                InfoRow('Stock value', money(i.stockValue), bold: true),
                if (i.minStock > 0) InfoRow('Low stock alert at', '${qty(i.minStock)} ${i.unit}'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _action('Buy', Icons.add_shopping_cart_rounded, AppColors.blue,
                    () => _open(OrderFormScreen(type: 'purchase', startItem: i))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _action('Sell', Icons.sell_rounded, AppColors.green,
                    () => _open(OrderFormScreen(type: 'sale', startItem: i))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _action('Adjust', Icons.tune_rounded, AppColors.orange,
                    () => _open(StockAdjustScreen(item: i))),
              ),
            ],
          ),
          const SectionTitle('Stock ledger (IN / OUT)'),
          if (_moves.isEmpty)
            const SoftCard(
              child: Text('No stock entries yet.', style: TextStyle(color: AppColors.textSoft)),
            )
          else
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var k = 0; k < _moves.length; k++) ...[
                    if (k > 0) const Divider(indent: 16, endIndent: 16),
                    _moveRow(_moves[k], i.unit),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _action(String label, IconData icon, Color color, VoidCallback onTap) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          IconBubble(icon: icon, color: color, size: 42),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _moveRow(StockMove m, String unit) {
    final inn = m.qty >= 0;
    final c = inn ? AppColors.green : AppColors.red;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconBubble(
            icon: inn ? Icons.south_west_rounded : Icons.north_east_rounded,
            color: c,
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.label, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(
                  '${dateText(m.date)}${m.note.isEmpty || m.note == m.label ? '' : ' • ${m.note}'}',
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${inn ? '+' : ''}${qty(m.qty)} $unit',
                  style: TextStyle(color: c, fontWeight: FontWeight.w700)),
              Text('Bal ${qty(m.balance)}',
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
