import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/order_tile.dart';
import 'home_shell.dart';
import 'items/item_detail_screen.dart';
import 'items/item_form_screen.dart';
import 'orders/order_form_screen.dart';
import 'parties/payment_form_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with AutoReload {
  bool _loading = true;
  Map<String, double> _today = {};
  Map<String, double> _bal = {};
  List<double> _week = [];
  List<Item> _items = [];
  List<Order> _recent = [];
  int _pending = 0;

  @override
  Future<void> reload() async {
    final now = DateTime.now();
    final start = startOfDay(now);
    final today = await Db.I.totals(start, start.add(const Duration(days: 1)));
    final bal = await Db.I.balances();
    final week = await Db.I.dailySales(7);
    final items = await Db.I.items();
    final recent = await Db.I.orders(limit: 5);
    final pending = await Db.I.pendingCount();
    if (!mounted) return;
    setState(() {
      _today = today;
      _bal = bal;
      _week = week;
      _items = items;
      _recent = recent;
      _pending = pending;
      _loading = false;
    });
  }

  double get _stockValue => _items.fold(0, (s, i) => s + i.stockValue);
  List<Item> get _low => _items.where((i) => i.isLow || (i.minStock > 0 && i.isOut)).toList();

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: reload,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _quickActions(),
                const SectionTitle('Today'),
                Row(
                  children: [
                    Expanded(
                      child: _statCard('Sales', money(_today['sales'] ?? 0),
                          Icons.trending_up_rounded, AppColors.green),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard('Purchase', money(_today['purchases'] ?? 0),
                          Icons.shopping_cart_rounded, AppColors.blue),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _statCard('You will get', money(_bal['get'] ?? 0),
                          Icons.south_west_rounded, AppColors.green,
                          onTap: () => HomeShell.tab.value = 3),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard('You will give', money(_bal['give'] ?? 0),
                          Icons.north_east_rounded, AppColors.red,
                          onTap: () => HomeShell.tab.value = 3),
                    ),
                  ],
                ),
                const SectionTitle('Sales – last 7 days'),
                _weekChart(),
                if (_pending > 0) ...[
                  const SizedBox(height: 16),
                  SoftCard(
                    onTap: () => HomeShell.tab.value = 2,
                    color: AppColors.orangeSoft,
                    child: Row(
                      children: [
                        const IconBubble(
                            icon: Icons.pending_actions_rounded,
                            color: AppColors.orange,
                            background: Colors.white),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('$_pending order${_pending == 1 ? '' : 's'} waiting',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              const Text('Tap to receive or deliver',
                                  style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.orange),
                      ],
                    ),
                  ),
                ],
                if (_low.isNotEmpty) ...[
                  SectionTitle('Low stock  ⚠️',
                      trailing: TextButton(
                          onPressed: () => HomeShell.tab.value = 1,
                          child: const Text('See all'))),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: _low.take(5).map((i) {
                        return ListTile(
                          onTap: () => _open(ItemDetailScreen(itemId: i.id!)),
                          leading: LetterAvatar(name: i.name, color: itemColor(i.color), size: 40),
                          title: Text(i.name,
                              style: const TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: Text('Keep at least ${qty(i.minStock)} ${i.unit}'),
                          trailing: StatusChip(
                              '${qty(i.stock)} ${i.unit} left',
                              i.isOut ? AppColors.red : AppColors.orange),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                if (_recent.isNotEmpty) ...[
                  SectionTitle('Recent orders',
                      trailing: TextButton(
                          onPressed: () => HomeShell.tab.value = 2,
                          child: const Text('See all'))),
                  ..._recent.map((o) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OrderTile(order: o),
                      )),
                ],
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: EmptyState(
                      icon: Icons.inventory_2_rounded,
                      title: 'Add your first item',
                      message: 'Items are the things you buy and sell.',
                      buttonText: 'Add item',
                      onButton: () => _open(const ItemFormScreen()),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    final owner = Db.I.setting('owner_name');
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 26),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.storefront_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.isEmpty ? greeting() : '${greeting()}, $owner',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
                    ),
                    Text(
                      Db.I.businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 19, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _open(const SettingsScreen()),
                icon: const Icon(Icons.settings_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('Total stock value',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
          const SizedBox(height: 2),
          Text(
            money(_stockValue),
            style: const TextStyle(
                color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _headerPill(Icons.inventory_2_rounded, '${_items.length} items'),
              const SizedBox(width: 8),
              _headerPill(Icons.warning_amber_rounded, '${_low.length} low stock',
                  color: _low.isEmpty ? null : AppColors.goldLight),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerPill(IconData icon, String text, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color ?? Colors.white),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: color ?? Colors.white, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _quickActions() {
    Widget btn(String label, IconData icon, Gradient g, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: g,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: g.colors.last.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      );
    }

    return Transform.translate(
      offset: const Offset(0, -14),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
        child: Row(
          children: [
            btn('Sell', Icons.sell_rounded, AppColors.greenGradient,
                () => _open(const OrderFormScreen(type: 'sale'))),
            btn('Buy', Icons.add_shopping_cart_rounded, AppColors.blueGradient,
                () => _open(const OrderFormScreen(type: 'purchase'))),
            btn('New Item', Icons.add_box_rounded, AppColors.goldGradient,
                () => _open(const ItemFormScreen())),
            btn('Payment', Icons.currency_rupee_rounded, AppColors.headerGradient,
                () => _open(const PaymentFormScreen())),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color,
      {VoidCallback? onTap}) {
    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(icon: icon, color: color, size: 38),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(color: AppColors.textSoft, fontSize: 13)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _weekChart() {
    final maxV = _week.fold<double>(0, (m, v) => v > m ? v : m);
    final total = _week.fold<double>(0, (s, v) => s + v);
    final now = DateTime.now();
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(money(total),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              const Text('this week', style: TextStyle(color: AppColors.textSoft)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(_week.length, (i) {
                final v = _week[i];
                final h = maxV == 0 ? 4.0 : (v / maxV) * 100 + 4;
                final day = now.subtract(Duration(days: _week.length - 1 - i));
                final isToday = i == _week.length - 1;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        decoration: BoxDecoration(
                          gradient: isToday ? AppColors.goldGradient : AppColors.headerGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(shortDay(day),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isToday ? AppColors.text : AppColors.textSoft,
                            fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                          )),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
