import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/models.dart';
import '../screens/items/item_form_screen.dart';
import '../screens/parties/party_form_screen.dart';
import '../theme.dart';
import '../utils.dart';
import 'common.dart';

/// Bottom sheet to choose an item. Returns null if closed.
Future<Item?> pickItem(BuildContext context, {bool showBuyPrice = false}) {
  return showModalBottomSheet<Item>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _ItemPicker(showBuyPrice: showBuyPrice),
  );
}

class _ItemPicker extends StatefulWidget {
  final bool showBuyPrice;
  const _ItemPicker({required this.showBuyPrice});

  @override
  State<_ItemPicker> createState() => _ItemPickerState();
}

class _ItemPickerState extends State<_ItemPicker> {
  List<Item> _items = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Db.I.items();
    if (mounted) setState(() => _items = list);
  }

  @override
  Widget build(BuildContext context) {
    final s = _search.toLowerCase();
    final shown = _items.where((i) => i.name.toLowerCase().contains(s)).toList();
    return _SheetFrame(
      title: 'Choose item',
      onAdd: () async {
        await Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ItemFormScreen()));
        _load();
      },
      addLabel: 'New item',
      onSearch: (v) => setState(() => _search = v),
      child: shown.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(30),
              child: Text('No items. Tap "New item" to add one.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSoft)),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, k) {
                final i = shown[k];
                final price = widget.showBuyPrice ? i.buyPrice : i.sellPrice;
                return SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => Navigator.pop(context, i),
                  child: Row(
                    children: [
                      LetterAvatar(name: i.name, color: itemColor(i.color), size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(i.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${money(price)} / ${i.unit}',
                                style:
                                    const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      StatusChip('${qty(i.stock)} ${i.unit}',
                          i.isOut ? AppColors.red : (i.isLow ? AppColors.orange : AppColors.green)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

/// Bottom sheet to choose a customer or supplier.
Future<Party?> pickParty(BuildContext context, {String? type}) {
  return showModalBottomSheet<Party>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _PartyPicker(type: type),
  );
}

class _PartyPicker extends StatefulWidget {
  final String? type;
  const _PartyPicker({this.type});

  @override
  State<_PartyPicker> createState() => _PartyPickerState();
}

class _PartyPickerState extends State<_PartyPicker> {
  List<Party> _list = [];
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Db.I.parties(type: widget.type);
    if (mounted) setState(() => _list = list);
  }

  @override
  Widget build(BuildContext context) {
    final s = _search.toLowerCase();
    final shown = _list
        .where((p) => p.name.toLowerCase().contains(s) || p.phone.contains(s))
        .toList();
    final word = widget.type == 'supplier'
        ? 'supplier'
        : (widget.type == 'customer' ? 'customer' : 'party');
    return _SheetFrame(
      title: 'Choose $word',
      addLabel: 'New $word',
      onAdd: () async {
        final id = await Navigator.push<int>(
          context,
          MaterialPageRoute(builder: (_) => PartyFormScreen(type: widget.type ?? 'customer')),
        );
        if (id != null) {
          final p = await Db.I.party(id);
          if (mounted && p != null) Navigator.pop(context, p);
        }
      },
      onSearch: (v) => setState(() => _search = v),
      child: shown.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(30),
              child: Text('No $word found. Tap "New $word" to add one.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSoft)),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, k) {
                final p = shown[k];
                return SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => Navigator.pop(context, p),
                  child: Row(
                    children: [
                      LetterAvatar(
                          name: p.name,
                          color: p.isCustomer ? AppColors.green : AppColors.blue,
                          size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            if (p.phone.isNotEmpty)
                              Text(p.phone,
                                  style: const TextStyle(
                                      color: AppColors.textSoft, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      if (p.balance.abs() > 0.009)
                        Text(money(p.balance.abs()),
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: p.balance > 0 ? AppColors.green : AppColors.red)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _SheetFrame extends StatelessWidget {
  final String title;
  final String addLabel;
  final VoidCallback onAdd;
  final ValueChanged<String> onSearch;
  final Widget child;

  const _SheetFrame({
    required this.title,
    required this.addLabel,
    required this.onAdd,
    required this.onSearch,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(addLabel),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SearchBox(hint: 'Search…', onChanged: onSearch),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
