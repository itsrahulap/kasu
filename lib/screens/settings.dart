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
import 'recurring.dart';
import 'salary.dart';

Future<void> importFile(BuildContext context, Store store) async {
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final file = await openFile();
    if (file == null) return;
    final source = await file.readAsString();
    final int added;
    final restore = source.contains('"hisab-backup"');
    if (restore) {
      if (store.accounts.isNotEmpty || store.txns.isNotEmpty) {
        if (!context.mounted) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Restore this backup?'),
            content: const Text('Matching entries, accounts, bills and budgets go back to how they were in the file. This cannot be undone.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Restore')),
            ],
          ),
        );
        if (ok != true) return;
      }
      added = await store.importBackup(source);
    } else if (source.trimLeft().startsWith('{')) {
      added = await store.importKosh(readKosh(source));
    } else {
      final data = readTrackWallet(source, store.accounts);
      added = await store.importAll(data.accounts, data.txns);
    }
    message = restore ? 'Backup restored' : added == 0 ? 'Nothing new to import' : 'Imported $added transactions. Check each account\'s balance.';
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
    final saved = await const MethodChannel('hisab/files').invokeMethod<bool>('save', {'name': 'kasu-backup-$day.json', 'content': store.exportBackup()});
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

  Future<void> _pickWidgetBudgets(BuildContext context, Store store) async {
    final picked = [for (final id in store.widgetBudgets) if (store.budgets.any((b) => b.id == id)) id];
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const ListTile(title: Text('Widget budgets'), subtitle: Text('Pick up to 3. None picked shows the first 3.')),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final b in store.budgets)
                  CheckboxListTile(
                    title: Text(b.name),
                    value: picked.contains(b.id),
                    onChanged: picked.length >= 3 && !picked.contains(b.id) ? null : (on) => setState(() => on! ? picked.add(b.id) : picked.remove(b.id)),
                  ),
              ]),
            ),
            Padding(padding: const EdgeInsets.all(12), child: FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Done'))),
          ]),
        ),
      ),
    );
    if (done == true) await store.saveWidgetBudgets(picked);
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
          row(Icons.upload_file, 'Import data', () => importFile(context, store), 'Backup or CSV file'),
          row(Icons.download_rounded, 'Export data', () => _exportBackup(context, store), 'Save a backup file'),
        ]),
        group([
          row(Icons.account_balance_wallet, 'Accounts', () => open(const AccountsScreen())),
          row(Icons.donut_large, 'Categories', () => open(const EditCategoriesScreen())),
          row(Icons.track_changes, 'Budgets', () => open(const BudgetsScreen())),
          row(Icons.widgets_rounded, 'Widget budgets', () => _pickWidgetBudgets(context, store),
              !store.budgets.any((b) => store.widgetBudgets.contains(b.id)) ? 'First 3' : [for (final id in store.widgetBudgets) ...store.budgets.where((b) => b.id == id).map((b) => b.name)].join(', ')),
        ]),
        group([
          row(Icons.payments_rounded, 'Cash', () => open(const CashScreen())),
          row(Icons.work_rounded, 'Salary', () => open(const SalaryScreen())),
          row(Icons.credit_card_rounded, 'Cards', () => open(const CardsScreen())),
          row(Icons.receipt_long_rounded, 'Bills', () => open(const BillsScreen())),
          row(Icons.event_repeat_rounded, 'Recurring payments', () => open(const RecurringScreen())),
        ]),
      ]),
    );
  }
}
