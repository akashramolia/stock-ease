import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

class WorkOrderDetailScreen extends StatefulWidget {
  final int id;
  const WorkOrderDetailScreen({super.key, required this.id});

  @override
  State<WorkOrderDetailScreen> createState() => _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends State<WorkOrderDetailScreen> with AutoReload {
  WorkOrder? _w;
  bool _loading = true;

  @override
  Future<void> reload() async {
    final w = await Db.I.workOrder(widget.id);
    if (!mounted) return;
    setState(() {
      _w = w;
      _loading = false;
    });
  }

  Future<void> _finish() async {
    final ok = await confirm(context,
        title: 'Mark as finished?',
        message: 'Raw material stock will go down and ${_w!.outputName} stock will go up.',
        yes: 'Finish');
    if (!ok) return;
    await Db.I.completeWorkOrder(widget.id);
    if (mounted) showMsg(context, 'Work order finished');
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete work order?',
        message: 'Any stock changes from it will be reversed.',
        yes: 'Delete',
        danger: true);
    if (!ok) return;
    await Db.I.deleteWorkOrder(widget.id);
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, 'Deleted');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final w = _w;
    if (w == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Not found')));
    return Scaffold(
      appBar: AppBar(
        title: Text(w.number),
        actions: [
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
          ),
        ],
      ),
      bottomNavigationBar: w.isPending
          ? BottomBar(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                onPressed: _finish,
                icon: const Icon(Icons.task_alt_rounded),
                label: const Text('Mark as finished'),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.precision_manufacturing_rounded, color: Colors.white),
                    const SizedBox(width: 8),
                    const Text('WORK ORDER',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 1)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Text(w.isPending ? 'In progress' : 'Done',
                          style: TextStyle(
                              color: w.isPending ? AppColors.orange : AppColors.green,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('${qty(w.outputQty)} ${w.outputUnit}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                Text(w.outputName,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(dateText(w.date),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
              ],
            ),
          ),
          const SectionTitle('Raw material used'),
          if (w.inputs.isEmpty)
            const SoftCard(
                child: Text('No raw material added.',
                    style: TextStyle(color: AppColors.textSoft)))
          else
            SoftCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: w.inputs
                    .map((l) => ListTile(
                          leading: const IconBubble(
                              icon: Icons.north_east_rounded, color: AppColors.red, size: 36),
                          title: Text(l.itemName),
                          trailing: Text('${qty(l.qty)} ${l.unit}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ))
                    .toList(),
              ),
            ),
          if (w.note.isNotEmpty) ...[
            const SectionTitle('Note'),
            SoftCard(child: Text(w.note)),
          ],
        ],
      ),
    );
  }
}
