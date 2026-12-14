import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/order_tile.dart';
import '../parties/party_ledger_screen.dart';
import '../parties/payment_form_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> with AutoReload {
  Order? _o;
  bool _loading = true;

  @override
  Future<void> reload() async {
    final o = await Db.I.order(widget.orderId);
    if (!mounted) return;
    setState(() {
      _o = o;
      _loading = false;
    });
  }

  Future<void> _complete() async {
    final o = _o!;
    double paid = 0;
    if (o.partyId != null) {
      final ctrl = TextEditingController();
      final r = await showDialog<double>(
        context: context,
        builder: (c) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(o.isSale ? 'Deliver goods' : 'Receive goods'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(o.isSale
                  ? 'Stock will go down. Did you get any money now?'
                  : 'Stock will go up. Did you pay any money now?'),
              const SizedBox(height: 14),
              Field(controller: ctrl, label: 'Amount (0 if none)', number: true, autofocus: true),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => ctrl.text = o.due.toStringAsFixed(0),
                  child: Text('Full ${money(o.due)}'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () => Navigator.pop(c, parseNum(ctrl.text)),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (r == null) return;
      paid = r > o.due ? o.due : r;
    } else {
      final ok = await confirm(context,
          title: o.isSale ? 'Deliver goods?' : 'Receive goods?',
          message: o.isSale ? 'Stock will go down now.' : 'Stock will go up now.',
          yes: 'Confirm');
      if (!ok) return;
    }
    await Db.I.completeOrder(o.id!, paidNow: paid);
    if (mounted) showMsg(context, o.isSale ? 'Marked as delivered' : 'Marked as received');
  }

  Future<void> _cancel() async {
    final o = _o!;
    final ok = await confirm(context,
        title: 'Cancel this order?',
        message: o.isCompleted
            ? 'Stock and money entries of this order will be reversed.'
            : 'The order will be marked as cancelled.',
        yes: 'Cancel order',
        danger: true);
    if (!ok) return;
    await Db.I.cancelOrder(o.id!);
    if (mounted) showMsg(context, 'Order cancelled');
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete order?',
        message: 'This order will be removed for ever.',
        yes: 'Delete',
        danger: true);
    if (!ok) return;
    await Db.I.deleteOrder(_o!.id!);
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, 'Order deleted');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final o = _o;
    if (o == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Order not found')));
    }
    final (label, color) = orderStatus(o);
    final c = o.isSale ? AppColors.green : AppColors.blue;
    final subtotal = o.lines.fold<double>(0, (s, l) => s + l.amount);

    return Scaffold(
      appBar: AppBar(
        title: Text(o.isSale ? 'Sale ${o.number}' : 'Purchase ${o.number}'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'cancel') _cancel();
              if (v == 'delete') _delete();
            },
            itemBuilder: (_) => [
              if (!o.isCancelled)
                const PopupMenuItem(value: 'cancel', child: Text('Cancel order')),
              const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete order', style: TextStyle(color: AppColors.red))),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _bottom(o),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: o.isSale ? AppColors.greenGradient : AppColors.blueGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                    color: c.withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(o.isSale ? Icons.sell_rounded : Icons.add_shopping_cart_rounded,
                        color: Colors.white),
                    const SizedBox(width: 8),
                    Text(o.isSale ? 'SALE' : 'PURCHASE',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 1)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(label,
                          style: TextStyle(
                              color: color, fontWeight: FontWeight.w600, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(money(o.total),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  '${o.partyName.isEmpty ? (o.isSale ? 'Cash customer' : 'Cash supplier') : o.partyName} • ${dateText(o.date)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          if (o.partyId != null) ...[
            const SizedBox(height: 12),
            SoftCard(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => PartyLedgerScreen(partyId: o.partyId!))),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Open ${o.partyName} ledger')),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSoft),
                ],
              ),
            ),
          ],
          SectionTitle('Items (${o.lines.length})'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (var k = 0; k < o.lines.length; k++) ...[
                  if (k > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    title: Text(o.lines[k].itemName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${qty(o.lines[k].qty)} ${o.lines[k].unit} × ${money(o.lines[k].rate)}'),
                    trailing: Text(money(o.lines[k].amount),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ],
              ],
            ),
          ),
          const SectionTitle('Money'),
          SoftCard(
            child: Column(
              children: [
                InfoRow('Items total', money(subtotal)),
                if (o.discount > 0)
                  InfoRow('Discount', '- ${money(o.discount)}', color: AppColors.orange),
                const Divider(height: 18),
                InfoRow('Total', money(o.total), bold: true),
                if (o.partyId != null) ...[
                  InfoRow(o.isSale ? 'Received' : 'Paid', money(o.paid), color: AppColors.green),
                  InfoRow('Balance due', money(o.due),
                      color: o.due > 0.009 ? AppColors.red : AppColors.green, bold: true),
                ] else
                  const InfoRow('Payment', 'Cash (full)', color: AppColors.green),
              ],
            ),
          ),
          if (o.note.isNotEmpty) ...[
            const SectionTitle('Note'),
            SoftCard(child: Text(o.note)),
          ],
        ],
      ),
    );
  }

  Widget? _bottom(Order o) {
    if (o.isCancelled) return null;
    if (o.isPending) {
      return BottomBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: o.isSale ? AppColors.green : AppColors.blue),
          onPressed: _complete,
          icon: Icon(o.isSale ? Icons.local_shipping_rounded : Icons.inventory_rounded),
          label: Text(o.isSale ? 'Mark as Delivered' : 'Mark as Received'),
        ),
      );
    }
    if (o.partyId != null && o.due > 0.009) {
      return BottomBar(
        child: FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PaymentFormScreen(
                partyId: o.partyId,
                direction: o.isSale ? 'in' : 'out',
                orderId: o.id,
                amount: o.due,
              ),
            ),
          ),
          icon: const Icon(Icons.payments_rounded),
          label: Text(o.isSale ? 'Receive ${money(o.due)}' : 'Pay ${money(o.due)}'),
        ),
      );
    }
    return null;
  }
}
