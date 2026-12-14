import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> with AutoReload {
  List<Item> _all = [];
  String _search = '';
  String _filter = 'All';
  bool _loading = true;

  @override
  Future<void> reload() async {
    final list = await Db.I.items();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  List<String> get _filters {
    final cats = _all.map((i) => i.category).where((c) => c.isNotEmpty).toSet().toList()..sort();
    return ['All', 'Low stock', ...cats];
  }

  List<Item> get _shown {
    final s = _search.toLowerCase();
    return _all.where((i) {
      if (s.isNotEmpty &&
          !i.name.toLowerCase().contains(s) &&
          !i.category.toLowerCase().contains(s)) {
        return false;
      }
      if (_filter == 'Low stock') return i.isLow || i.isOut;
      if (_filter != 'All') return i.category == _filter;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final value = _all.fold<double>(0, (s, i) => s + i.stockValue);
    return Scaffold(
      appBar: AppBar(title: const Text('Items')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'items_fab',
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ItemFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _all.isEmpty
              ? EmptyState(
                  icon: Icons.inventory_2_rounded,
                  title: 'No items yet',
                  message: 'Add the things you buy and sell, like rice, soap or oil.',
                  buttonText: 'Add first item',
                  onButton: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const ItemFormScreen())),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: SoftCard(
                        gradient: AppColors.headerGradient,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Stock value',
                                      style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.75),
                                          fontSize: 13)),
                                  Text(money(value),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text('${_all.length} items',
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: SearchBox(
                          hint: 'Search item…', onChanged: (v) => setState(() => _search = v)),
                    ),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: _filters.map((f) {
                          final on = f == _filter;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f),
                              selected: on,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                color: on ? Colors.white : AppColors.text,
                                fontWeight: FontWeight.w500,
                              ),
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    Expanded(
                      child: shown.isEmpty
                          ? const EmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'Nothing found',
                              message: 'Try another name.')
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                              itemCount: shown.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) => ItemTile(item: shown[i]),
                            ),
                    ),
                  ],
                ),
    );
  }
}

class ItemTile extends StatelessWidget {
  final Item item;
  final VoidCallback? onTap;
  const ItemTile({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final i = item;
    final Color stockColor =
        i.isOut ? AppColors.red : (i.isLow ? AppColors.orange : AppColors.green);
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap ??
          () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ItemDetailScreen(itemId: i.id!))),
      child: Row(
        children: [
          LetterAvatar(name: i.name, color: itemColor(i.color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(i.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Text('Sell ${money(i.sellPrice)} / ${i.unit}',
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${qty(i.stock)} ${i.unit}',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15, color: stockColor)),
              const SizedBox(height: 2),
              Text(
                i.isOut ? 'Out of stock' : (i.isLow ? 'Low stock' : 'In stock'),
                style: TextStyle(color: stockColor, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
