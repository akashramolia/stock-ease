import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../orders/order_detail_screen.dart';
import '../orders/order_form_screen.dart';
import 'party_form_screen.dart';
import 'payment_form_screen.dart';

class PartyLedgerScreen extends StatefulWidget {
  final int partyId;
  const PartyLedgerScreen({super.key, required this.partyId});

  @override
  State<PartyLedgerScreen> createState() => _PartyLedgerScreenState();
}

class _PartyLedgerScreenState extends State<PartyLedgerScreen> with AutoReload {
  Party? _p;
  List<LedgerEntry> _entries = [];
  bool _loading = true;

  @override
  Future<void> reload() async {
    final p = await Db.I.party(widget.partyId);
    final e = await Db.I.ledger(widget.partyId);
    if (!mounted) return;
    setState(() {
      _p = p;
      _entries = e;
      _loading = false;
    });
  }

  void _open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _deletePayment(LedgerEntry e) async {
    final ok = await confirm(context,
        title: 'Delete this payment?',
        message: '${e.title} of ${money(e.change.abs())} will be removed.',
        yes: 'Delete',
        danger: true);
    if (!ok) return;
    await Db.I.deletePayment(e.paymentId!);
    if (mounted) showMsg(context, 'Payment deleted');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final p = _p;
    if (p == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Not found')));
    final b = p.balance;
    final settled = b.abs() < 0.01;
    final g = settled
        ? AppColors.headerGradient
        : (b > 0 ? AppColors.greenGradient : AppColors.redGradient);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            onPressed: () => _open(PartyFormScreen(party: p, type: p.type)),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                onPressed: () =>
                    _open(PaymentFormScreen(partyId: p.id, direction: 'in')),
                icon: const Icon(Icons.south_west_rounded),
                label: const Text('Got money'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                onPressed: () =>
                    _open(PaymentFormScreen(partyId: p.id, direction: 'out')),
                icon: const Icon(Icons.north_east_rounded),
                label: const Text('Gave money'),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: g,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LetterAvatar(name: p.name, color: Colors.white24, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.isCustomer ? 'Customer' : 'Supplier',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                          if (p.phone.isNotEmpty)
                            Text(p.phone,
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  settled ? 'All settled' : (b > 0 ? 'You will get' : 'You will give'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
                Text(money(b.abs()),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _open(OrderFormScreen(type: 'sale', startParty: p)),
                  icon: const Icon(Icons.sell_rounded),
                  label: const Text('Sell'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _open(OrderFormScreen(type: 'purchase', startParty: p)),
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('Buy'),
                ),
              ),
            ],
          ),
          const SectionTitle('Ledger (all entries)'),
          if (_entries.isEmpty)
            const SoftCard(
              child: Text('No entries yet.', style: TextStyle(color: AppColors.textSoft)),
            )
          else
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var k = 0; k < _entries.length; k++) ...[
                    if (k > 0) const Divider(indent: 16, endIndent: 16),
                    _row(_entries[k]),
                  ],
                ],
              ),
            ),
          if (_entries.any((e) => e.paymentId != null))
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text('Tip: press and hold a payment to delete it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSoft, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _row(LedgerEntry e) {
    final plus = e.change >= 0;
    final c = plus ? AppColors.green : AppColors.red;
    final isOpening = e.orderId == null && e.paymentId == null;
    return InkWell(
      onTap: e.orderId != null ? () => _open(OrderDetailScreen(orderId: e.orderId!)) : null,
      onLongPress: e.paymentId != null ? () => _deletePayment(e) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            IconBubble(
              icon: e.paymentId != null
                  ? Icons.payments_rounded
                  : (isOpening ? Icons.history_rounded : Icons.receipt_long_rounded),
              color: c,
              size: 38,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text(
                    isOpening ? e.subtitle : '${dateText(e.date)} • ${e.subtitle}',
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${plus ? '+' : '-'} ${money(e.change.abs())}',
                    style: TextStyle(color: c, fontWeight: FontWeight.w700)),
                Text('Bal ${money(e.balance)}',
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
