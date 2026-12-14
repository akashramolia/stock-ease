import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';

/// Record money received from or given to a party.
class PaymentFormScreen extends StatefulWidget {
  final int? partyId;
  final String direction; // in | out
  final int? orderId;
  final double? amount;

  const PaymentFormScreen({
    super.key,
    this.partyId,
    this.direction = 'in',
    this.orderId,
    this.amount,
  });

  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  Party? _party;
  late int _dir = widget.direction == 'in' ? 0 : 1;
  late final _amount = TextEditingController(
      text: widget.amount == null ? '' : widget.amount!.toStringAsFixed(0));
  final _note = TextEditingController();
  String _mode = 'Cash';
  DateTime _date = DateTime.now();

  static const _modes = ['Cash', 'UPI', 'Bank', 'Cheque'];

  @override
  void initState() {
    super.initState();
    if (widget.partyId != null) {
      Db.I.party(widget.partyId!).then((p) {
        if (mounted) setState(() => _party = p);
      });
    }
  }

  Future<void> _save() async {
    final a = parseNum(_amount.text);
    if (_party == null) {
      showMsg(context, 'Please choose a person', error: true);
      return;
    }
    if (a <= 0) {
      showMsg(context, 'Please write the amount', error: true);
      return;
    }
    await Db.I.addPayment(Payment(
      partyId: _party!.id!,
      date: _date,
      amount: a,
      direction: _dir == 0 ? 'in' : 'out',
      mode: _mode,
      note: _note.text.trim(),
      orderId: widget.orderId,
    ));
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, _dir == 0 ? 'Money received saved' : 'Money given saved');
  }

  @override
  Widget build(BuildContext context) {
    final c = _dir == 0 ? AppColors.green : AppColors.red;
    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: c),
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: Text(_dir == 0 ? 'Save money received' : 'Save money given'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ChoiceTabs(
            options: const ['I got money', 'I gave money'],
            icons: const [Icons.south_west_rounded, Icons.north_east_rounded],
            colors: const [AppColors.green, AppColors.red],
            selected: _dir,
            onChanged: (v) => setState(() => _dir = v),
          ),
          const SizedBox(height: 16),
          SoftCard(
            onTap: widget.partyId != null
                ? null
                : () async {
                    final p = await pickParty(context);
                    if (p != null) setState(() => _party = p);
                  },
            child: Row(
              children: [
                _party == null
                    ? IconBubble(icon: Icons.person_search_rounded, color: c)
                    : LetterAvatar(name: _party!.name, color: c, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_dir == 0 ? 'From' : 'To',
                          style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
                      Text(_party?.name ?? 'Tap to choose person',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      if (_party != null && _party!.balance.abs() > 0.009)
                        Text(
                          _party!.balance > 0
                              ? 'You will get ${money(_party!.balance)}'
                              : 'You will give ${money(-_party!.balance)}',
                          style: TextStyle(
                              fontSize: 12.5,
                              color: _party!.balance > 0 ? AppColors.green : AppColors.red),
                        ),
                    ],
                  ),
                ),
                if (widget.partyId == null)
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSoft),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            autofocus: widget.amount == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: c),
            decoration: InputDecoration(
              hintText: '0',
              prefixText: '${Db.I.currency} ',
              prefixStyle: TextStyle(fontSize: 26, color: c, fontWeight: FontWeight.w600),
              contentPadding: const EdgeInsets.symmetric(vertical: 22),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Paid by', style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _modes.map((m) {
              final on = m == _mode;
              return ChoiceChip(
                label: Text(m),
                selected: on,
                showCheckmark: false,
                labelStyle: TextStyle(color: on ? Colors.white : AppColors.text),
                onSelected: (_) => setState(() => _mode = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SoftCard(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (d != null) {
                final n = DateTime.now();
                setState(() => _date = DateTime(d.year, d.month, d.day, n.hour, n.minute));
              }
            },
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
          const SizedBox(height: 14),
          Field(controller: _note, label: 'Note (optional)', icon: Icons.notes_rounded),
        ],
      ),
    );
  }
}
