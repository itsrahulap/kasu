import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';

class SalaryScreen extends StatelessWidget {
  const SalaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final now = DateTime.now();
    final salaries = store.txns.where((t) => t.salary && t.kind == TxnKind.income).toList();
    final received = sumOf(inMonth(salaries, now), TxnKind.income);
    final spent = sumOf(inMonth(store.txns, now), TxnKind.expense);
    final last = salaries.isEmpty ? null : salaries.first;
    final next = last == null ? null : dayInMonth(last.date.year, last.date.month + 1, last.date.day);
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final totals = [for (final m in months) sumOf(inMonth(salaries, m), TxnKind.income)];

    void add() => showAddTxn(context,
        kind: TxnKind.income, salary: true, category: 'Salary', accountId: last?.accountId, amount: last?.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Salary'), actions: [IconButton(tooltip: 'Add salary', onPressed: add, icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SectionCard(title: '${monthNames[now.month - 1]} salary', children: [
          Text(money(received), style: TextStyle(fontSize: 30, color: incomeColor(context))),
          if (last != null) Text('Last credited ${shortDate(last.date)} · next on ${shortDate(next!)}', style: muted),
          const SizedBox(height: 12),
          if (received > 0) ...[
            LinearProgressIndicator(value: (spent / received).clamp(0, 1).toDouble(), borderRadius: BorderRadius.circular(3)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Spent ${money(spent)}', style: muted),
              Text(spent > received ? '${money(spent - received)} over' : '${money(received - spent)} left',
                  style: TextStyle(fontSize: 12, color: spent > received ? expenseColor(context) : incomeColor(context))),
            ]),
          ] else
            FilledButton(onPressed: add, child: const Text('Add salary')),
        ]),
        const SizedBox(height: 8),
        SectionCard(title: 'Last 6 months', children: [
          Semantics(
            label: [for (var i = 0; i < months.length; i++) '${monthLabel(months[i])} ${money(totals[i])}'].join(', '),
            excludeSemantics: true,
            child: TrendChart(series: [(totals, incomeColor(context))], labels: [for (final m in months) monthNames[m.month - 1].substring(0, 3)], height: 150),
          ),
        ]),
        const SizedBox(height: 8),
        SectionCard(title: 'History', children: [
          if (salaries.isEmpty) Text('No salary added yet', style: muted),
          for (final t in salaries)
            ItemRow(
              icon: Icons.work_outline,
              color: categoryOf('Salary').color,
              title: monthLabel(t.date),
              subtitle: [shortDate(t.date), store.account(t.accountId)?.label, if (t.note.isNotEmpty) t.note].nonNulls.join(' · '),
              amount: money(t.amount),
              amountColor: incomeColor(context),
              onTap: () => showAddTxn(context, edit: t),
            ),
        ]),
      ]),
    );
  }
}
