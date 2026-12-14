import 'package:flutter/material.dart';

import '../data/db.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'parties/payment_form_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'work_orders/work_orders_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ValueListenableBuilder<Map<String, String>>(
        valueListenable: Db.I.settings,
        builder: (context, _, __) {
          final tiles = <_Tile>[
            _Tile('Reports', 'Sales, profit, stock', Icons.insert_chart_rounded,
                AppColors.primary, () => open(const ReportsScreen())),
            _Tile('Payment', 'Money in / out', Icons.payments_rounded, AppColors.green,
                () => open(const PaymentFormScreen())),
            if (Db.I.workOrdersOn)
              _Tile('Work Orders', 'Make new items', Icons.precision_manufacturing_rounded,
                  AppColors.orange, () => open(const WorkOrdersScreen())),
            _Tile('Settings', 'Shop name & options', Icons.settings_rounded, AppColors.blue,
                () => open(const SettingsScreen())),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.05,
                children: tiles
                    .map((t) => SoftCard(
                          onTap: t.onTap,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconBubble(icon: t.icon, color: t.color, size: 52),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600, fontSize: 16)),
                                  Text(t.sub,
                                      style: const TextStyle(
                                          color: AppColors.textSoft, fontSize: 12.5)),
                                ],
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
              if (!Db.I.workOrdersOn) ...[
                const SizedBox(height: 16),
                SoftCard(
                  color: AppColors.orangeSoft,
                  onTap: () => open(const SettingsScreen()),
                  child: const Row(
                    children: [
                      IconBubble(
                          icon: Icons.precision_manufacturing_rounded,
                          color: AppColors.orange,
                          background: Colors.white),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Do you make products from raw material? Turn on Work Orders in Settings.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const Center(
                child: Text('StockEase v1.0',
                    style: TextStyle(color: AppColors.textSoft, fontSize: 12)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tile {
  final String title;
  final String sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _Tile(this.title, this.sub, this.icon, this.color, this.onTap);
}
