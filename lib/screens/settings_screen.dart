import 'package:flutter/material.dart';

import '../data/db.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final _name = TextEditingController(text: Db.I.businessName);
  late final _owner = TextEditingController(text: Db.I.setting('owner_name'));
  late final _phone = TextEditingController(text: Db.I.setting('phone'));
  late String _currency = Db.I.currency;
  late bool _wo = Db.I.workOrdersOn;

  static const _currencies = ['₹', '\$', '€', '£', 'AED ', 'Rs '];

  Future<void> _save() async {
    await Db.I.saveSetting('business_name',
        _name.text.trim().isEmpty ? 'My Shop' : _name.text.trim());
    await Db.I.saveSetting('owner_name', _owner.text.trim());
    await Db.I.saveSetting('phone', _phone.text.trim());
    await Db.I.saveSetting('currency', _currency);
    await Db.I.saveSetting('work_orders', _wo ? '1' : '0');
    if (!mounted) return;
    Navigator.pop(context);
    showMsg(context, 'Settings saved');
  }

  Future<void> _clear() async {
    final ok = await confirm(context,
        title: 'Delete ALL data?',
        message: 'All items, orders, parties and payments will be deleted. This cannot be undone.',
        yes: 'Delete all',
        danger: true);
    if (!ok || !mounted) return;
    final sure = await confirm(context,
        title: 'Are you really sure?',
        message: 'Last chance. Everything will be gone.',
        yes: 'Yes, delete',
        danger: true);
    if (!sure) return;
    await Db.I.clearAll();
    if (mounted) showMsg(context, 'All data deleted');
  }

  Future<void> _demo() async {
    final ok = await confirm(context,
        title: 'Add example data?',
        message: 'Some example items, parties and orders will be added so you can practise.',
        yes: 'Add');
    if (!ok) return;
    await Db.I.loadDemoData();
    if (mounted) showMsg(context, 'Example data added');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      bottomNavigationBar: BottomBar(
        child: FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Save settings'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Business'),
          Field(controller: _name, label: 'Shop / Business name', icon: Icons.storefront_rounded),
          Field(controller: _owner, label: 'Owner name', icon: Icons.person_rounded),
          Field(
            controller: _phone,
            label: 'Phone',
            icon: Icons.phone_rounded,
            keyboard: TextInputType.phone,
          ),
          const Text('Money sign', style: TextStyle(color: AppColors.textSoft, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _currencies.map((c) {
              final on = c == _currency;
              return ChoiceChip(
                label: Text(c.trim()),
                selected: on,
                showCheckmark: false,
                labelStyle: TextStyle(color: on ? Colors.white : AppColors.text),
                onSelected: (_) => setState(() => _currency = c),
              );
            }).toList(),
          ),
          const SectionTitle('Features'),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: SwitchListTile(
              value: _wo,
              onChanged: (v) => setState(() => _wo = v),
              secondary: const IconBubble(
                  icon: Icons.precision_manufacturing_rounded, color: AppColors.orange),
              title: const Text('Work Orders', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Turn on if you make new items from raw material'),
            ),
          ),
          const SectionTitle('Data'),
          SoftCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  onTap: _demo,
                  leading: const IconBubble(icon: Icons.school_rounded, color: AppColors.primary),
                  title: const Text('Add example data'),
                  subtitle: const Text('For practice'),
                ),
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  onTap: _clear,
                  leading: const IconBubble(
                      icon: Icons.delete_forever_rounded, color: AppColors.red),
                  title: const Text('Delete all data',
                      style: TextStyle(color: AppColors.red)),
                  subtitle: const Text('Start fresh'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
