import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Add or remove stock without an order (damaged, lost, found, counting fix).
class StockAdjustScreen extends StatefulWidget {
  final Item item;
  const StockAdjustScreen({super.key, required this.item});

  @override
  State<StockAdjustScreen> createState() => _StockAdjustScreenState();
}

class _StockAdjustScreenState extends State<StockAdjustScreen> {
  int _mode = 0; // 0 add, 1 remove
  final _qty = TextEditingController();
  String _reason = 'Counting correction';

  static const _addReasons = ['Counting correction', 'Found extra', 'Returned by customer'];
  static const _removeReasons = ['Damaged', 'Expired', 'Lost', 'Own use', 'Counting correction'];

  Future<void> _save() async {
    final q = parseNum(_qty.text);
    if (q <= 0) {
      showMsg(context, 'Please write the quantity', error: true);
      return;
    }
    await Db.I.adjustStock(widget.item.id!, _mode == 0 ? q : -q, _reason);
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, 'Stock updated');
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final reasons = _mode == 0 ? _addReasons : _removeReasons;
    if (!reasons.contains(_reason)) _reason = reasons.first;
    final q = parseNum(_qty.text);
    final after = i.stock + (_mode == 0 ? q : -q);
    return Scaffold(
      appBar: AppBar(title: const Text('Adjust stock')),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: _mode == 0 ? AppColors.green : AppColors.red),
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_mode == 0 ? 'Add stock' : 'Remove stock'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Row(
              children: [
                LetterAvatar(name: i.name, color: itemColor(i.color)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(i.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                Text('${qty(i.stock)} ${i.unit}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ChoiceTabs(
            options: const ['Add stock', 'Remove stock'],
            icons: const [Icons.add_rounded, Icons.remove_rounded],
            colors: const [AppColors.green, AppColors.red],
            selected: _mode,
            onChanged: (v) => setState(() => _mode = v),
          ),
          const SizedBox(height: 18),
          Field(
            controller: _qty,
            label: 'Quantity',
            number: true,
            autofocus: true,
            suffix: i.unit,
            icon: Icons.numbers_rounded,
            onChanged: (_) => setState(() {}),
          ),
          const Text('Reason', style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: reasons.map((r) {
              final on = r == _reason;
              return ChoiceChip(
                label: Text(r),
                selected: on,
                showCheckmark: false,
                labelStyle: TextStyle(color: on ? Colors.white : AppColors.text),
                onSelected: (_) => setState(() => _reason = r),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SoftCard(
            color: AppColors.purpleSoft,
            child: InfoRow('Stock after this', '${qty(after)} ${i.unit}', bold: true),
          ),
        ],
      ),
    );
  }
}
