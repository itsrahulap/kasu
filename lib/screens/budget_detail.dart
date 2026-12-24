import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'budgets.dart';
import 'categories.dart';

String periodName(Budget b, ({DateTime from, DateTime to}) w) {
  final whole = w.from.day == 1 && b.every == 1;
  if (whole && b.period == Period.month) return monthLabel(w.from);
  if (whole && b.period == Period.year && w.from.month == 1) return '${w.from.year}';
  if (w.from == w.to) return dayText(w.from);
  return w.to.year == 9999 ? 'From ${dayText(w.from)}' : '${dayText(w.from)} – ${dayText(w.to)}';
}

int budgetPercent(int spent, int limit) => limit > 0 ? spent * 100 ~/ limit : 0;

class BudgetBar extends StatelessWidget {
  const BudgetBar(this.percent, {super.key});
  final int percent;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            color: budgetColor(percent),
            backgroundColor: Theme.of(context).colorScheme.outlineVariant,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(width: 44, child: Text('${percent.clamp(0, 100)}%', textAlign: TextAlign.end, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant))),
      ]);
}

class BudgetDetailScreen extends StatefulWidget {
  const BudgetDetailScreen(this.id, {super.key});
  final String id;
  @override
  State<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends State<BudgetDetailScreen> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final b = store.budgets.where((x) => x.id == widget.id).firstOrNull;
    if (b == null) return const Scaffold();
    final all = store.txns.where((t) => budgetCounts(b, t)).toList();
    final today = dateOnly(DateTime.now());
    final periods = budgetPeriods(b, today);
    final index = (_picked ?? periods.length - 1).clamp(0, periods.length - 1);
    final window = periods[index];
    int spentIn(({DateTime from, DateTime to}) w) => sumOf(between(all, w.from, w.to), TxnKind.expense);
    final txns = between(all, window.from, window.to).toList();
    final spent = spentIn(window), left = b.limit - spent;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Color tone(int value) => value < 0 ? expenseColor(context) : incomeColor(context);

    int days(DateTime from, DateTime to) => to.difference(from).inHours ~/ 24 + 1;
    final elapsed = days(window.from, window.to.isBefore(today) ? window.to : today);
    final remaining = window.to.year == 9999 || window.to.isBefore(today) ? 0 : days(today.isBefore(window.from) ? window.from : today, window.to);

    Widget stat(String value, String label, [Color? color]) => Expanded(
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 15, color: color)),
            Text(label, style: TextStyle(fontSize: 12, color: muted)),
          ]),
        );

    Widget overview() {
      final totals = byCategory(txns, TxnKind.expense);
      final series = budgetSeries(all, window, today);
      return ListView(padding: const EdgeInsets.symmetric(vertical: 16), children: [
        if (series.values.isNotEmpty) ...[
          TrendChart(
            height: 160,
            limit: b.limit,
            series: [
              if (series.actual < series.values.length) (series.values, muted.withValues(alpha: 0.6)),
              (series.values.sublist(0, series.actual), budgetColor(budgetPercent(spent, b.limit))),
            ],
            labels: axisDates(series.days, months: series.monthly),
            pointLabel: (i) => '${dayText(series.days[i])}  ${money(series.values[i])}${i < series.actual ? '' : ' forecast'}',
          ),
          if (series.actual < series.values.length)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Forecast: ${money(series.values.last)} by ${dayText(series.days.last)}', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: tone(b.limit - series.values.last))),
            ),
          const SizedBox(height: 16),
        ],
        Row(children: [
          stat(money(left), 'Left to spend', tone(left)),
          stat(elapsed < 1 ? '-' : money((spentIn((from: window.from, to: window.to.isBefore(today) ? window.to : today)) / elapsed).round()), 'Daily average', left < 0 ? expenseColor(context) : incomeColor(context)),
          stat(remaining < 1 ? '-' : money(left > 0 ? (left / remaining).round() : 0), 'Daily optimal'),
        ]),
        const SizedBox(height: 16),
        for (final e in totals.entries)
          ShareRow(icon: categoryNamed(TxnKind.expense, e.key).icon, color: categoryNamed(TxnKind.expense, e.key).color, name: e.key, amount: e.value, total: spent, amountColor: expenseColor(context)),
      ]);
    }

    Widget transactions() {
      final rows = <Object>[];
      final nets = <DateTime, int>{};
      for (final t in txns) {
        final d = dateOnly(t.date);
        if (!nets.containsKey(d)) rows.add(d);
        nets[d] = (nets[d] ?? 0) - t.amount;
        rows.add(t);
      }
      if (rows.isEmpty) return const Center(child: Text('No transactions'));
      return ListView.builder(
        itemCount: rows.length,
        itemBuilder: (context, i) => switch (rows[i]) {
          final Txn t => TxRow(t),
          final Object d => Column(children: [if (i > 0) const Divider(indent: 8, endIndent: 8), DayHeader(d as DateTime, nets[d]!)]),
        },
      );
    }

    void history() => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheet) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text('Budget history', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: periods.length,
                itemBuilder: (_, i) {
                  final n = periods.length - 1 - i;
                  final used = spentIn(periods[n]);
                  return ListTile(
                    selected: n == index,
                    selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
                    textColor: Theme.of(context).colorScheme.onSurface,
                    selectedColor: Theme.of(context).colorScheme.onSurface,
                    title: Row(children: [Expanded(child: Text(periodName(b, periods[n]))), Text(money(b.limit - used), style: TextStyle(color: tone(b.limit - used)))]),
                    subtitle: BudgetBar(budgetPercent(used, b.limit)),
                    onTap: () {
                      Navigator.pop(sheet);
                      setState(() => _picked = n);
                    },
                  );
                },
              ),
            ),
          ]),
        );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Row(mainAxisSize: MainAxisSize.min, children: [
            IconTile(appIcons[b.icon], appColors[b.color], size: 28),
            const SizedBox(width: 10),
            Flexible(child: Text(b.name, overflow: TextOverflow.ellipsis)),
          ]),
          actions: [IconButton(tooltip: 'Edit budget', onPressed: () => editBudget(context, b), icon: const Icon(Icons.edit_rounded))],
        ),
        body: Column(children: [
          Text(periodName(b, window), style: const TextStyle(fontSize: 15)),
          Text.rich(TextSpan(children: [
            TextSpan(text: money(spent), style: const TextStyle(fontSize: 22)),
            TextSpan(text: ' /${money(b.limit)}', style: TextStyle(fontSize: 15, color: muted)),
          ])),
          const TabBar(indicatorSize: TabBarIndicatorSize.label, tabs: [Tab(text: 'Overview'), Tab(text: 'Transactions')]),
          Expanded(child: TabBarView(children: [overview(), transactions()])),
        ]),
        bottomNavigationBar: Material(
          color: Theme.of(context).cardTheme.color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: SafeArea(
            child: Row(children: [
              IconButton(tooltip: 'Budget history', onPressed: history, icon: const Icon(Icons.expand_less_rounded)),
              Expanded(child: InkWell(onTap: history, child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(periodName(b, window), maxLines: 1, overflow: TextOverflow.ellipsis)))),
              IconButton(tooltip: 'Previous period', onPressed: index > 0 ? () => setState(() => _picked = index - 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
              Text('${index + 1}/${periods.length}', style: const TextStyle(fontSize: 12)),
              IconButton(tooltip: 'Next period', onPressed: index < periods.length - 1 ? () => setState(() => _picked = index + 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
        ),
      ),
    );
  }
}
