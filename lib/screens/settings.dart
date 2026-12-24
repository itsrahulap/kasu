import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../import_csv.dart';
import '../import_kosh.dart';
import '../store.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'bills.dart';
import 'budgets.dart';
import 'cards.dart';
import 'cash.dart';
import 'edit_categories.dart';
import 'salary.dart';

Future<void> _importCsv(BuildContext context, Store store) async {
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final file = await openFile();
    if (file == null) return;
    final source = await file.readAsString();
    final int added;
    if (source.contains('"hisab-backup"')) {
      added = await store.importBackup(source);
    } else if (source.trimLeft().startsWith('{')) {
      added = await store.importKosh(readKosh(source));
    } else {
      final data = readTrackWallet(source, store.accounts);
      added = await store.importAll(data.accounts, data.txns);
    }
    message = added == 0 ? 'Nothing new to import' : 'Imported $added transactions. Check each account\'s balance.';
  } on FormatException catch (e) {
    message = e.message;
  } catch (_) {
    message = 'Could not import that file';
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

Future<void> _exportBackup(BuildContext context, Store store) async {
  final messenger = ScaffoldMessenger.of(context);
  final day = DateTime.now().toIso8601String().substring(0, 10);
  String? message;
  try {
    final saved = await const MethodChannel('hisab/files').invokeMethod<bool>('save', {'name': 'hisab-backup-$day.json', 'content': store.exportBackup()});
    if (saved == true) message = 'Backup saved';
  } catch (_) {
    message = 'Could not save the backup';
  }
  if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _themes = {ThemeMode.system: 'System', ThemeMode.light: 'Light', ThemeMode.dark: 'Dark'};

  Future<void> _pickTheme(BuildContext context, Store store) async {
    final picked = await showDialog<ThemeMode>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Theme'), children: [
        for (final e in _themes.entries)
          ListTile(title: Text(e.value), selected: e.key == store.themeMode, trailing: e.key == store.themeMode ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(c, e.key)),
      ]),
    );
    if (picked != null) await store.setTheme(picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    void open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    Widget row(IconData icon, String title, VoidCallback onTap, [String? subtitle]) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: onTap,
        );
    Widget group(List<Widget> rows) => Card(clipBehavior: Clip.antiAlias, margin: const EdgeInsets.only(bottom: 12), child: Column(children: rows));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        group([
          row(Icons.brightness_6, 'Theme', () => _pickTheme(context, store), _themes[store.themeMode]),
          row(Icons.upload_file, 'Import data', () => _importCsv(context, store), 'Hisab or Kosh backup, or TrackWallet CSV'),
          row(Icons.download_rounded, 'Export data', () => _exportBackup(context, store), 'Save a backup file'),
        ]),
        group([
          row(Icons.account_balance_wallet, 'Accounts', () => open(const AccountsScreen())),
          row(Icons.donut_large, 'Categories', () => open(const EditCategoriesScreen())),
          row(Icons.track_changes, 'Budgets', () => open(const BudgetsScreen())),
        ]),
        group([
          row(Icons.payments_rounded, 'Cash', () => open(const CashScreen())),
          row(Icons.work_rounded, 'Salary', () => open(const SalaryScreen())),
          row(Icons.credit_card_rounded, 'Cards', () => open(const CardsScreen())),
          row(Icons.receipt_long_rounded, 'Bills', () => open(const BillsScreen())),
        ]),
      ]),
    );
  }
}
