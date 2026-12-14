import 'package:flutter/material.dart';

import '../data/db.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// First screen: asks only for the shop name.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  final _owner = TextEditingController();
  bool _demo = true;
  bool _busy = false;

  Future<void> _start() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please write your shop or business name')));
      return;
    }
    setState(() => _busy = true);
    await Db.I.saveSetting('business_name', _name.text.trim());
    await Db.I.saveSetting('owner_name', _owner.text.trim());
    if (_demo) await Db.I.loadDemoData();
    await Db.I.saveSetting('setup_done', '1');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 30),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.45),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.inventory_2_rounded, size: 50, color: Colors.white),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'StockEase',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white, fontSize: 34, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Your shop stock, money and orders\nall in one simple app',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 15),
              ),
              const SizedBox(height: 36),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text("Let's start",
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Text('Only 1 step. You can change this later.',
                        style: TextStyle(color: AppColors.textSoft)),
                    const SizedBox(height: 18),
                    Field(
                      controller: _name,
                      label: 'Shop / Business name',
                      icon: Icons.storefront_rounded,
                      mandatory: true,
                    ),
                    Field(
                      controller: _owner,
                      label: 'Your name',
                      icon: Icons.person_rounded,
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _demo = !_demo),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.purpleSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _demo,
                              onChanged: (v) => setState(() => _demo = v ?? false),
                            ),
                            const Expanded(
                              child: Text(
                                'Add example items so I can learn how the app works',
                                style: TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _busy ? null : _start,
                      icon: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Start using StockEase'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
