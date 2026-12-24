import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'add_txn.dart';

Widget accountTxnRow(BuildContext context, Store store, Txn t, Account view) {
  final transfer = t.kind == TxnKind.transfer;
  final incoming = transfer ? t.toAccountId == view.id : t.kind == TxnKind.income;
  final category = categoryOf(t.category);
  final other = store.account(incoming ? t.accountId : t.toAccountId)?.label;
  return ItemRow(
    icon: transfer ? Icons.swap_horiz : category.iconFor(t.sub),
    color: transfer ? appColors[5] : category.colorFor(t.sub),
    title: t.note.isNotEmpty ? t.note : (transfer ? 'Transfer' : [t.category, if (t.sub.isNotEmpty) t.sub].join(' • ')),
    subtitle: [shortDate(t.date), if (transfer && other != null) '${incoming ? 'from' : 'to'} $other'].join(' · '),
    amount: '${incoming ? '+' : '−'}${money(t.amount)}',
    amountColor: incoming ? incomeColor(context) : expenseColor(context),
    onTap: () => showAddTxn(context, edit: t),
  );
}

class CashScreen extends StatefulWidget {
  const CashScreen({super.key});
  @override
  State<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends State<CashScreen> {
  String? _selected;

  Future<void> _count(Store store, Account cash) async {
    var text = '';
    String? error;
    final counted = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Count cash'),
          content: TextFormField(
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Cash you have now', prefixText: '₹', errorText: error),
            onChanged: (v) => text = v,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final value = parseMoney(text);
                if (value == null) {
                  setState(() => error = 'Enter a valid amount');
                } else {
                  Navigator.pop(context, value);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (counted == null) return;
    final difference = counted - balanceOf(cash, store.txns, upTo: dateOnly(DateTime.now()));
    if (difference != 0) {
      await store.saveTxn(Txn(
          kind: difference > 0 ? TxnKind.income : TxnKind.expense,
          amount: difference.abs(),
          date: DateTime.now(),
          accountId: cash.id,
          note: 'Count adjustment'));
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(difference == 0 ? 'Cash matches' : '${money(difference.abs())} ${difference > 0 ? 'extra' : 'missing'}, recorded')));
  }

  void _addCash(Store store, Account cash) {
    final banks = store.accountsOf(AccountType.bank);
    if (banks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a bank account first')));
      return;
    }
    showAddTxn(context, kind: TxnKind.transfer, accountId: banks.first.id, toAccountId: cash.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final wallets = store.accountsOf(AccountType.cash);
    if (wallets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cash')),
        body: Center(
          child: FilledButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AccountsScreen())),
              child: const Text('Add a cash account')),
        ),
      );
    }
    final cash = wallets.firstWhere((a) => a.id == _selected, orElse: () => wallets.first);
    final now = DateTime.now();
    final mine = store.txns.where((t) => t.accountId == cash.id || t.toAccountId == cash.id).toList();
    final month = inMonth(mine, now).toList();
    final posted = month.where((t) => !dateOnly(t.date).isAfter(dateOnly(now)));
    final start = balanceOf(cash, mine, upTo: DateTime(now.year, now.month, 0));
    final moneyIn = posted.where((t) => t.kind == TxnKind.transfer ? t.toAccountId == cash.id : t.kind == TxnKind.income).fold(0, (s, t) => s + t.amount);
    final moneyOut = posted.where((t) => t.kind == TxnKind.transfer ? t.accountId == cash.id : t.kind == TxnKind.expense).fold(0, (s, t) => s + t.amount);
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: const Text('Cash')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (wallets.length > 1)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final w in wallets)
              AppChip(w.label,
                  leading: IconTile(iconOfAccount(w), colorOfAccount(w), size: 24),
                  color: colorOfAccount(w),
                  selected: w.id == cash.id,
                  onTap: () => setState(() => _selected = w.id)),
          ]),
        SectionCard(title: 'Cash in wallet', children: [
          Text(money(balanceOf(cash, mine, upTo: dateOnly(now))), style: const TextStyle(fontSize: 30)),
          const Divider(),
          Text('1 ${monthNames[now.month - 1].substring(0, 3)} ${money(start)}  ·  in ${money(moneyIn)}  ·  out ${money(moneyOut)}', style: muted),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: FilledButton(onPressed: () => _addCash(store, cash), child: const Text('Add cash'))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton.tonal(onPressed: () => _count(store, cash), child: const Text('Count cash'))),
        ]),
        const SizedBox(height: 8),
        SectionCard(title: monthNames[now.month - 1], children: [
          if (month.isEmpty) Text('No cash entries this month', style: muted),
          for (final t in month) accountTxnRow(context, store, t, cash),
        ]),
      ]),
    );
  }
}
