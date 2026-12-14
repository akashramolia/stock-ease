import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

const kUnits = ['pcs', 'kg', 'gram', 'litre', 'ml', 'box', 'packet', 'dozen', 'metre', 'bag'];

class ItemFormScreen extends StatefulWidget {
  final Item? item;
  const ItemFormScreen({super.key, this.item});

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _category = TextEditingController(text: widget.item?.category ?? '');
  late final _buy = TextEditingController(text: _n(widget.item?.buyPrice));
  late final _sell = TextEditingController(text: _n(widget.item?.sellPrice));
  late final _min = TextEditingController(text: _n(widget.item?.minStock));
  final _opening = TextEditingController();
  late String _unit = widget.item?.unit ?? 'pcs';
  late int _color = widget.item?.color ?? DateTime.now().millisecond % AppColors.itemColors.length;
  List<String> _cats = [];

  bool get _edit => widget.item != null;

  static String _n(double? v) =>
      (v == null || v == 0) ? '' : (v == v.roundToDouble() ? v.toInt().toString() : v.toString());

  @override
  void initState() {
    super.initState();
    Db.I.categories().then((c) {
      if (mounted) setState(() => _cats = c);
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final item = Item(
      id: widget.item?.id,
      name: _name.text,
      unit: _unit,
      category: _category.text,
      buyPrice: parseNum(_buy.text),
      sellPrice: parseNum(_sell.text),
      minStock: parseNum(_min.text),
      color: _color,
    );
    await Db.I.saveItem(item, openingStock: parseNum(_opening.text));
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, _edit ? 'Item updated' : '${item.name} added');
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete item?',
        message: 'This will remove ${widget.item!.name} from your list.',
        yes: 'Delete',
        danger: true);
    if (!ok) return;
    final done = await Db.I.deleteItem(widget.item!.id!);
    if (!mounted) return;
    if (done) {
      Navigator.of(context)
        ..pop()
        ..pop();
      showMsg(context, 'Item deleted');
    } else {
      showMsg(context, 'This item is used in orders, so it cannot be deleted.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_edit ? 'Edit item' : 'New item'),
        actions: [
          if (_edit)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_edit ? 'Save changes' : 'Save item'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: LetterAvatar(
                name: _name.text.isEmpty ? '?' : _name.text,
                color: itemColor(_color),
                size: 76,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(AppColors.itemColors.length, (i) {
                return GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.itemColors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: i == _color ? AppColors.text : Colors.transparent, width: 2.5),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            Field(
              controller: _name,
              label: 'Item name',
              icon: Icons.inventory_2_rounded,
              mandatory: true,
              hint: 'Example: Sugar',
              onChanged: (_) => setState(() {}),
            ),
            const Text('Unit (how you count it)',
                style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...{...kUnits, _unit}.map((u) {
                  final on = u == _unit;
                  return ChoiceChip(
                    label: Text(u),
                    selected: on,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                        color: on ? Colors.white : AppColors.text, fontWeight: FontWeight.w500),
                    onSelected: (_) => setState(() => _unit = u),
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Other'),
                  onPressed: _customUnit,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Field(
                    controller: _buy,
                    label: 'Buy price',
                    number: true,
                    icon: Icons.south_west_rounded,
                    hint: '0',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Field(
                    controller: _sell,
                    label: 'Sell price',
                    number: true,
                    icon: Icons.north_east_rounded,
                    hint: '0',
                  ),
                ),
              ],
            ),
            if (!_edit)
              Field(
                controller: _opening,
                label: 'Stock you have now',
                number: true,
                icon: Icons.warehouse_rounded,
                suffix: _unit,
                hint: '0',
              ),
            Field(
              controller: _min,
              label: 'Alert me when stock is below',
              number: true,
              icon: Icons.notifications_active_rounded,
              suffix: _unit,
              hint: 'Optional',
            ),
            Field(
              controller: _category,
              label: 'Category',
              icon: Icons.category_rounded,
              hint: 'Optional, e.g. Grocery',
            ),
            if (_cats.isNotEmpty)
              Wrap(
                spacing: 8,
                children: _cats
                    .map((c) => ActionChip(
                          label: Text(c),
                          onPressed: () => setState(() => _category.text = c),
                        ))
                    .toList(),
              ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Future<void> _customUnit() async {
    final c = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New unit'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Example: bottle'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    if (r != null && r.isNotEmpty) setState(() => _unit = r);
  }
}
