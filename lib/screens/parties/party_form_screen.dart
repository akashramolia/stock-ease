import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';

/// Add or edit a customer / supplier. Pops with the party id.
class PartyFormScreen extends StatefulWidget {
  final String type;
  final Party? party;
  const PartyFormScreen({super.key, this.type = 'customer', this.party});

  @override
  State<PartyFormScreen> createState() => _PartyFormScreenState();
}

class _PartyFormScreenState extends State<PartyFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.party?.name ?? '');
  late final _phone = TextEditingController(text: widget.party?.phone ?? '');
  late final _address = TextEditingController(text: widget.party?.address ?? '');
  late final _opening = TextEditingController(
      text: (widget.party?.openingBalance ?? 0) == 0
          ? ''
          : widget.party!.openingBalance.abs().toStringAsFixed(0));
  late int _type = (widget.party?.type ?? widget.type) == 'customer' ? 0 : 1;
  late int _oldSide = (widget.party?.openingBalance ?? 0) < 0 ? 1 : 0; // 0 get, 1 give

  bool get _edit => widget.party != null;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ob = parseNum(_opening.text);
    final id = await Db.I.saveParty(Party(
      id: widget.party?.id,
      name: _name.text,
      phone: _phone.text,
      address: _address.text,
      type: _type == 0 ? 'customer' : 'supplier',
      openingBalance: _oldSide == 0 ? ob : -ob,
    ));
    if (!mounted) return;
    Navigator.pop(context, id);
    showMsg(context, _edit ? 'Saved' : '${_name.text.trim()} added');
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete ${widget.party!.name}?',
        message: 'This cannot be undone.',
        yes: 'Delete',
        danger: true);
    if (!ok) return;
    final done = await Db.I.deleteParty(widget.party!.id!);
    if (!mounted) return;
    if (done) {
      Navigator.of(context)
        ..pop()
        ..pop();
      showMsg(context, 'Deleted');
    } else {
      showMsg(context, 'This party has orders or payments, so it cannot be deleted.',
          error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final word = _type == 0 ? 'customer' : 'supplier';
    return Scaffold(
      appBar: AppBar(
        title: Text(_edit ? 'Edit $word' : 'New $word'),
        actions: [
          if (_edit)
            IconButton(
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Save'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ChoiceTabs(
              options: const ['Customer', 'Supplier'],
              icons: const [Icons.person_rounded, Icons.local_shipping_rounded],
              colors: const [AppColors.green, AppColors.blue],
              selected: _type,
              onChanged: (v) => setState(() => _type = v),
            ),
            const SizedBox(height: 18),
            Field(
              controller: _name,
              label: 'Name',
              icon: Icons.person_rounded,
              mandatory: true,
            ),
            Field(
              controller: _phone,
              label: 'Mobile number',
              icon: Icons.phone_rounded,
              keyboard: TextInputType.phone,
            ),
            Field(
              controller: _address,
              label: 'Address / City',
              icon: Icons.location_on_rounded,
            ),
            const SectionTitle('Old balance (optional)'),
            ChoiceTabs(
              options: const ['I will get', 'I will give'],
              colors: const [AppColors.green, AppColors.red],
              selected: _oldSide,
              onChanged: (v) => setState(() => _oldSide = v),
            ),
            const SizedBox(height: 12),
            Field(
              controller: _opening,
              label: 'Old balance amount',
              number: true,
              icon: Icons.account_balance_wallet_rounded,
              hint: '0',
            ),
            const Text(
              'Use this if there is money pending from before you started using the app.',
              style: TextStyle(color: AppColors.textSoft, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
