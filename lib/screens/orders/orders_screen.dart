import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/order_tile.dart';
import 'order_form_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with AutoReload {
  int _tab = 0; // 0 sales, 1 purchase
  String _status = 'all';
  List<Order> _all = [];
  bool _loading = true;

  @override
  Future<void> reload() async {
    final list = await Db.I.orders();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  String get _type => _tab == 0 ? 'sale' : 'purchase';

  List<Order> get _shown => _all.where((o) {
        if (o.type != _type) return false;
        if (_status != 'all' && o.status != _status) return false;
        return true;
      }).toList();

  int _pending(String type) => _all.where((o) => o.type == type && o.isPending).length;

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final sale = _tab == 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'orders_fab',
        backgroundColor: sale ? AppColors.green : AppColors.blue,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderFormScreen(type: _type)),
        ),
        icon: Icon(sale ? Icons.sell_rounded : Icons.add_shopping_cart_rounded),
        label: Text(sale ? 'New sale' : 'New purchase'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: ChoiceTabs(
              options: [
                'Sales${_pending('sale') > 0 ? ' (${_pending('sale')})' : ''}',
                'Purchases${_pending('purchase') > 0 ? ' (${_pending('purchase')})' : ''}',
              ],
              icons: const [Icons.sell_rounded, Icons.add_shopping_cart_rounded],
              colors: const [AppColors.green, AppColors.blue],
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('all', 'All'),
                _chip('pending', sale ? 'To deliver' : 'To receive'),
                _chip('completed', 'Done'),
                _chip('cancelled', 'Cancelled'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : shown.isEmpty
                    ? EmptyState(
                        icon: sale ? Icons.sell_rounded : Icons.add_shopping_cart_rounded,
                        title: sale ? 'No sales here' : 'No purchases here',
                        message: sale
                            ? 'When you sell items, they will show here.'
                            : 'When you buy items, they will show here.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: shown.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => OrderTile(order: shown[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    final on = value == _status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: on,
        showCheckmark: false,
        labelStyle: TextStyle(color: on ? Colors.white : AppColors.text, fontWeight: FontWeight.w500),
        onSelected: (_) => setState(() => _status = value),
      ),
    );
  }
}
