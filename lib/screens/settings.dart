import 'package:flutter/material.dart';

import '../widgets.dart';
import 'accounts.dart';
import 'budgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SectionCard(title: 'Theme', children: [
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {store.themeMode},
            onSelectionChanged: (v) => store.setTheme(v.first),
          ),
        ]),
        const SizedBox(height: 8),
        SectionCard(title: 'Money', children: [
          ItemRow(icon: Icons.account_balance_outlined, color: const Color(0xFF0B6B50), title: 'Accounts', subtitle: 'Bank, cash and cards', onTap: () => open(const AccountsScreen())),
          ItemRow(icon: Icons.track_changes, color: const Color(0xFF3FB68E), title: 'Budgets', subtitle: 'Limits per category', onTap: () => open(const BudgetsScreen())),
        ]),
      ]),
    );
  }
}
