import 'package:flutter/material.dart';

import '../../data/db.dart';
import '../../data/models.dart';
import '../../theme.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import 'party_form_screen.dart';
import 'party_ledger_screen.dart';

class PartiesScreen extends StatefulWidget {
  const PartiesScreen({super.key});

  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends State<PartiesScreen> with AutoReload {
  int _tab = 0;
  String _search = '';
  List<Party> _all = [];
  bool _loading = true;

  @override
  Future<void> reload() async {
    final list = await Db.I.parties();
    if (!mounted) return;
    setState(() {
      _all = list;
      _loading = false;
    });
  }

  String get _type => _tab == 0 ? 'customer' : 'supplier';

  @override
  Widget build(BuildContext context) {
    final s = _search.toLowerCase();
    final shown = _all
        .where((p) => p.type == _type && (p.name.toLowerCase().contains(s) || p.phone.contains(s)))
        .toList();
    double get = 0, give = 0;
    for (final p in _all) {
      if (p.balance > 0) get += p.balance;
      if (p.balance < 0) give -= p.balance;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Parties & Ledger')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'parties_fab',
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => PartyFormScreen(type: _type))),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(_tab == 0 ? 'Add customer' : 'Add supplier'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      Expanded(child: _balanceCard('You will get', get, AppColors.greenGradient)),
                      const SizedBox(width: 12),
                      Expanded(child: _balanceCard('You will give', give, AppColors.redGradient)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: ChoiceTabs(
                    options: const ['Customers', 'Suppliers'],
                    icons: const [Icons.person_rounded, Icons.local_shipping_rounded],
                    selected: _tab,
                    onChanged: (v) => setState(() => _tab = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SearchBox(
                      hint: 'Search name or phone…',
                      onChanged: (v) => setState(() => _search = v)),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? EmptyState(
                          icon: Icons.people_alt_rounded,
                          title: _tab == 0 ? 'No customers yet' : 'No suppliers yet',
                          message: _tab == 0
                              ? 'Customers are people who buy from you.'
                              : 'Suppliers are people you buy from.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _tile(shown[i]),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _balanceCard(String label, double v, Gradient g) {
    return SoftCard(
      gradient: g,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(money(v),
                style: const TextStyle(
                    color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _tile(Party p) {
    final b = p.balance;
    final settled = b.abs() < 0.01;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => PartyLedgerScreen(partyId: p.id!))),
      child: Row(
        children: [
          LetterAvatar(name: p.name, color: p.isCustomer ? AppColors.green : AppColors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                if (p.phone.isNotEmpty)
                  Text(p.phone,
                      style: const TextStyle(color: AppColors.textSoft, fontSize: 12.5)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(settled ? '—' : money(b.abs()),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: settled ? AppColors.textSoft : (b > 0 ? AppColors.green : AppColors.red),
                  )),
              Text(
                settled ? 'Settled' : (b > 0 ? 'You will get' : 'You will give'),
                style: TextStyle(
                    fontSize: 11.5,
                    color: settled ? AppColors.textSoft : (b > 0 ? AppColors.green : AppColors.red)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
