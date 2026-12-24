import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../import_csv.dart';
import '../store.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'budgets.dart';

Future<void> _importCsv(BuildContext context, Store store) async {
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final file = await openFile();
    if (file == null) return;
    final data = readTrackWallet(await file.readAsString(), store.accounts);
    final added = await store.importAll(data.accounts, data.txns);
    message = added == 0 ? 'Nothing new to import' : 'Imported $added transactions. Check each account\'s opening balance.';
  } on FormatException catch (e) {
    message = e.message;
  } catch (_) {
    message = 'Could not import that file';
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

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
          ItemRow(icon: Icons.upload_file_outlined, color: const Color(0xFF2C7A64), title: 'Import CSV', subtitle: 'TrackWallet export', onTap: () => _importCsv(context, store)),
        ]),
      ]),
    );
  }
}
