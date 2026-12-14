import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';
import 'work_order_detail_screen.dart';

class WorkOrderFormScreen extends StatefulWidget {
  const WorkOrderFormScreen({super.key});

  @override
  State<WorkOrderFormScreen> createState() => _WorkOrderFormScreenState();
}

class _WorkOrderFormScreenState extends State<WorkOrderFormScreen> {
  Item? _output;
  final _outQty = TextEditingController();
  final List<OrderLine> _inputs = [];
  final List<TextEditingController> _inQty = [];
  final _note = TextEditingController();
  int _when = 0;

  Future<void> _pickOutput() async {
    final i = await pickItem(context);
    if (i != null) setState(() => _output = i);
  }

  Future<void> _addInput() async {
    final i = await pickItem(context, showBuyPrice: true);
    if (i == null) return;
    if (_inputs.any((l) => l.itemId == i.id)) return;
    setState(() {
      _inputs.add(OrderLine(itemId: i.id!, itemName: i.name, unit: i.unit, qty: 0, rate: 0));
      _inQty.add(TextEditingController());
    });
  }

  Future<void> _save() async {
    final q = parseNum(_outQty.text);
    if (_output == null || q <= 0) {
      showMsg(context, 'Choose the item to make and how many', error: true);
      return;
    }
    for (var k = 0; k < _inputs.length; k++) {
      _inputs[k].qty = parseNum(_inQty[k].text);
    }
    final used = _inputs.where((l) => l.qty > 0).toList();
    if (used.any((l) => l.itemId == _output!.id)) {
      showMsg(context, 'An item cannot be used to make itself', error: true);
      return;
    }
    final id = await Db.I.saveWorkOrder(
      outputItemId: _output!.id!,
      outputQty: q,
      inputs: used,
      date: DateTime.now(),
      note: _note.text.trim(),
      complete: _when == 0,
    );
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => WorkOrderDetailScreen(id: id)));
    showMsg(context, _when == 0 ? 'Done. Stock updated.' : 'Work order saved');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New work order')),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Save work order'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          const SectionTitle('1. What will you make?'),
          SoftCard(
            onTap: _pickOutput,
            child: Row(
              children: [
                _output == null
                    ? const IconBubble(icon: Icons.add_rounded, color: AppColors.orange)
                    : LetterAvatar(name: _output!.name, color: itemColor(_output!.color), size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_output?.name ?? 'Tap to choose item',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textSoft),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Field(
            controller: _outQty,
            label: 'How many will you make?',
            number: true,
            icon: Icons.numbers_rounded,
            suffix: _output?.unit,
          ),
          SectionTitle('2. What will you use?',
              trailing: TextButton.icon(
                onPressed: _addInput,
                icon: const Icon(Icons.add_circle_rounded),
                label: const Text('Add'),
              )),
          if (_inputs.isEmpty)
            SoftCard(
              onTap: _addInput,
              child: const Text('Tap to add raw material (optional)',
                  style: TextStyle(color: AppColors.textSoft)),
            )
          else
            for (var k = 0; k < _inputs.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  padding: const EdgeInsets.fromLTRB(14, 14, 6, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(_inputs[k].itemName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Field(
                          controller: _inQty[k],
                          label: 'Qty',
                          number: true,
                          suffix: _inputs[k].unit,
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _inputs.removeAt(k);
                          _inQty.removeAt(k);
                        }),
                        icon: const Icon(Icons.close_rounded, color: AppColors.red),
                      ),
                    ],
                  ),
                ),
              ),
          const SectionTitle('3. When?'),
          ChoiceTabs(
            options: const ['Done now', 'Start now, finish later'],
            colors: const [AppColors.green, AppColors.orange],
            selected: _when,
            onChanged: (v) => setState(() => _when = v),
          ),
          const SizedBox(height: 8),
          const Text(
            'When finished: raw material stock goes down, new item stock goes up.',
            style: TextStyle(color: AppColors.textSoft, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Field(controller: _note, label: 'Note (optional)', icon: Icons.notes_rounded),
        ],
      ),
    );
  }
}
