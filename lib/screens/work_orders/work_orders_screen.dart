import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'work_order_detail_screen.dart';
import 'work_order_form_screen.dart';

class WorkOrdersScreen extends StatefulWidget {
  const WorkOrdersScreen({super.key});

  @override
  State<WorkOrdersScreen> createState() => _WorkOrdersScreenState();
}

class _WorkOrdersScreenState extends State<WorkOrdersScreen> with AutoReload {
  List<WorkOrder> _list = [];
  bool _loading = true;

  @override
  Future<void> reload() async {
    final l = await Db.I.workOrders();
    if (!mounted) return;
    setState(() {
      _list = l;
      _loading = false;
    });
  }

  void _new() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const WorkOrderFormScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Work Orders')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'wo_fab',
        backgroundColor: AppColors.orange,
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: const Text('New work order'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? EmptyState(
                  icon: Icons.precision_manufacturing_rounded,
                  title: 'No work orders',
                  message:
                      'Use a work order when you make a new item from other items.\nExample: 10 kg flour + 1 kg sugar → 50 biscuit packets.',
                  buttonText: 'New work order',
                  onButton: _new,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: _list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final w = _list[i];
                    return SoftCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => WorkOrderDetailScreen(id: w.id!))),
                      child: Row(
                        children: [
                          const IconBubble(
                              icon: Icons.precision_manufacturing_rounded,
                              color: AppColors.orange),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Make ${qty(w.outputQty)} ${w.outputUnit} ${w.outputName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${w.number} • ${dateText(w.date)}',
                                    style: const TextStyle(
                                        color: AppColors.textSoft, fontSize: 12.5)),
                              ],
                            ),
                          ),
                          StatusChip(w.isPending ? 'In progress' : 'Done',
                              w.isPending ? AppColors.orange : AppColors.green),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
