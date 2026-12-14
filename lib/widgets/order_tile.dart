import 'package:flutter/material.dart';

import '../data/models.dart';
import '../screens/orders/order_detail_screen.dart';
import '../theme.dart';
import '../utils.dart';
import 'common.dart';

(String, Color) orderStatus(Order o) {
  if (o.isCancelled) return ('Cancelled', AppColors.textSoft);
  if (o.isPending) return (o.isSale ? 'To deliver' : 'To receive', AppColors.orange);
  if (o.partyId != null && o.due > 0.009) return ('Done • Due', AppColors.red);
  return (o.isSale ? 'Delivered' : 'Received', AppColors.green);
}

class OrderTile extends StatelessWidget {
  final Order order;
  const OrderTile({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final o = order;
    final (label, color) = orderStatus(o);
    final c = o.isSale ? AppColors.green : AppColors.blue;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id!)),
      ),
      child: Row(
        children: [
          IconBubble(
            icon: o.isSale ? Icons.sell_rounded : Icons.add_shopping_cart_rounded,
            color: c,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.partyName.isEmpty
                      ? (o.isSale ? 'Cash sale' : 'Cash purchase')
                      : o.partyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text('${o.number} • ${dateText(o.date)}',
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(money(o.total),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: o.isCancelled ? AppColors.textSoft : AppColors.text,
                    decoration: o.isCancelled ? TextDecoration.lineThrough : null,
                  )),
              const SizedBox(height: 4),
              StatusChip(label, color),
            ],
          ),
        ],
      ),
    );
  }
}
