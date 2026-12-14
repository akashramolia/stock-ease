import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';
import 'order_detail_screen.dart';

/// One screen for Sell and Buy. type = 'sale' or 'purchase'.
class OrderFormScreen extends StatefulWidget {
  final String type;
  final Item? startItem;
  final Party? startParty;
  const OrderFormScreen({super.key, required this.type, this.startItem, this.startParty});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  Party? _party;
  final List<OrderLine> _lines = [];
  final Map<int, Item> _itemInfo = {};
  final _discount = TextEditingController();
  final _paid = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();
  int _when = 0; // 0 = now, 1 = later (order)
  bool _saving = false;

  bool get _sale => widget.type == 'sale';
  Color get _color => _sale ? AppColors.green : AppColors.blue;

  double get _subtotal => _lines.fold(0, (s, l) => s + l.amount);
  double get _total {
    final t = _subtotal - parseNum(_discount.text);
    return t < 0 ? 0 : t;
  }

  @override
  void initState() {
    super.initState();
    _party = widget.startParty;
    if (widget.startItem != null) _addItem(widget.startItem!);
  }

  void _addItem(Item i) {
    final existing = _lines.where((l) => l.itemId == i.id).firstOrNull;
    if (existing != null) {
      existing.qty += 1;
    } else {
      _lines.add(OrderLine(
        itemId: i.id!,
        itemName: i.name,
        unit: i.unit,
        qty: 1,
        rate: _sale ? i.sellPrice : i.buyPrice,
      ));
    }
    _itemInfo[i.id!] = i;
  }

  Future<void> _chooseItem() async {
    final i = await pickItem(context, showBuyPrice: !_sale);
    if (i != null) setState(() => _addItem(i));
  }

  Future<void> _chooseParty() async {
    final p = await pickParty(context, type: _sale ? 'customer' : 'supplier');
    if (p != null) setState(() => _party = p);
  }

  Future<void> _editLine(OrderLine l) async {
    final q = TextEditingController(text: qty(l.qty).replaceAll(',', ''));
    final r = TextEditingController(text: l.rate.toString().replaceAll(RegExp(r'\.0$'), ''));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(l.itemName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Field(controller: q, label: 'Quantity', number: true, suffix: l.unit, autofocus: true),
            Field(controller: r, label: 'Price per ${l.unit}', number: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() {
        l.qty = parseNum(q.text);
        l.rate = parseNum(r.text);
        if (l.qty <= 0) _lines.remove(l);
      });
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      final n = DateTime.now();
      setState(() => _date = DateTime(d.year, d.month, d.day, n.hour, n.minute));
    }
  }

  Future<void> _save() async {
    if (_lines.isEmpty) {
      showMsg(context, 'Please add at least one item', error: true);
      return;
    }
    final now = _when == 0;
    if (_sale && now) {
      final short = <String>[];
      for (final l in _lines) {
        final fresh = await Db.I.item(l.itemId);
        if (fresh != null && l.qty > fresh.stock) {
          short.add('${l.itemName}: only ${qty(fresh.stock)} ${l.unit}');
        }
      }
      if (short.isNotEmpty && mounted) {
        final go = await confirm(context,
            title: 'Not enough stock',
            message: '${short.join('\n')}\n\nSell anyway?',
            yes: 'Sell anyway');
        if (!go) return;
      }
    }
    setState(() => _saving = true);
    final paid = _party == null ? 0.0 : parseNum(_paid.text);
    final id = await Db.I.saveOrder(
      type: widget.type,
      partyId: _party?.id,
      date: _date,
      lines: _lines,
      discount: parseNum(_discount.text),
      note: _note.text.trim(),
      complete: now,
      paidNow: paid > _total ? _total : paid,
    );
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: id)));
    showMsg(
      context,
      now
          ? (_sale ? 'Sale saved. Stock reduced.' : 'Purchase saved. Stock added.')
          : (_sale ? 'Sales order saved' : 'Purchase order saved'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _sale ? 'Sell items' : 'Buy items';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: BottomBar(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total', style: TextStyle(color: AppColors.textSoft)),
                  FittedBox(
                    child: Text(money(_total),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 170,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _color),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          // ---------- party
          SoftCard(
            onTap: _chooseParty,
            child: Row(
              children: [
                _party == null
                    ? IconBubble(icon: Icons.person_add_alt_1_rounded, color: _color)
                    : LetterAvatar(name: _party!.name, color: _color, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_sale ? 'Customer' : 'Supplier',
                          style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
                      Text(
                        _party?.name ?? (_sale ? 'Cash customer (tap to choose)' : 'Cash (tap to choose)'),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                if (_party != null)
                  IconButton(
                    onPressed: () => setState(() => _party = null),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSoft),
                  )
                else
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSoft),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ---------- date
          SoftCard(
            onTap: _pickDate,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text('Date: ${dateText(_date)}')),
                const Text('Change', style: TextStyle(color: AppColors.primary)),
              ],
            ),
          ),
          // ---------- items
          SectionTitle('Items (${_lines.length})',
              trailing: TextButton.icon(
                onPressed: _chooseItem,
                icon: const Icon(Icons.add_circle_rounded),
                label: const Text('Add item'),
              )),
          if (_lines.isEmpty)
            SoftCard(
              onTap: _chooseItem,
              padding: const EdgeInsets.all(26),
              child: Column(
                children: [
                  IconBubble(icon: Icons.add_rounded, color: _color, size: 54),
                  const SizedBox(height: 10),
                  const Text('Tap here to add items',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                ],
              ),
            )
          else
            ..._lines.map(_lineCard),
          // ---------- when
          const SectionTitle('When?'),
          ChoiceTabs(
            options: _sale ? const ['Give now', 'Deliver later'] : const ['Got goods now', 'Receive later'],
            icons: const [Icons.flash_on_rounded, Icons.schedule_rounded],
            colors: [_color, AppColors.orange],
            selected: _when,
            onChanged: (v) => setState(() => _when = v),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _when == 0
                  ? (_sale
                      ? 'Stock will go down now.'
                      : 'Stock will go up now.')
                  : (_sale
                      ? 'Saved as a Sales Order. Stock goes down when you mark it Delivered.'
                      : 'Saved as a Purchase Order. Stock goes up when you mark it Received.'),
              style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5),
            ),
          ),
          // ---------- money
          const SectionTitle('Money'),
          SoftCard(
            child: Column(
              children: [
                InfoRow('Items total', money(_subtotal)),
                const SizedBox(height: 8),
                Field(
                  controller: _discount,
                  label: 'Discount',
                  number: true,
                  icon: Icons.local_offer_rounded,
                  hint: '0',
                  onChanged: (_) => setState(() {}),
                ),
                if (_party != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Field(
                          controller: _paid,
                          label: _sale ? 'Money received now' : 'Money paid now',
                          number: true,
                          icon: Icons.payments_rounded,
                          hint: '0',
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(70, 46)),
                          onPressed: () => setState(() =>
                              _paid.text = _total.toStringAsFixed(2).replaceAll(RegExp(r'\.00$'), '')),
                          child: const Text('Full'),
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _sale ? 'Cash sale – full money received.' : 'Cash purchase – full money paid.',
                      style: const TextStyle(color: AppColors.green, fontSize: 13),
                    ),
                  ),
                if (_party != null && _total - parseNum(_paid.text) > 0.009)
                  InfoRow(
                    _sale ? 'Customer will owe you' : 'You will owe supplier',
                    money(_total - parseNum(_paid.text)),
                    color: _sale ? AppColors.green : AppColors.red,
                    bold: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Field(controller: _note, label: 'Note (optional)', icon: Icons.notes_rounded),
        ],
      ),
    );
  }

  Widget _lineCard(OrderLine l) {
    final info = _itemInfo[l.itemId];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        padding: const EdgeInsets.all(12),
        onTap: () => _editLine(l),
        child: Row(
          children: [
            LetterAvatar(name: l.itemName, color: itemColor(info?.color ?? 0), size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${money(l.rate)} × ${qty(l.qty)} = ${money(l.amount)}',
                      style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
                ],
              ),
            ),
            _roundBtn(Icons.remove_rounded, () {
              setState(() {
                if (l.qty > 1) {
                  l.qty -= 1;
                } else {
                  _lines.remove(l);
                }
              });
            }),
            SizedBox(
              width: 44,
              child: Text(qty(l.qty),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            _roundBtn(Icons.add_rounded, () => setState(() => l.qty += 1)),
          ],
        ),
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _color, size: 20),
      ),
    );
  }
}
