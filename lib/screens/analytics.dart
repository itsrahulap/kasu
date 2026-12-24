import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';

enum _Group {
  auto('Default'),
  day('Day'),
  month('Month'),
  year('Year');

  const _Group(this.label);
  final String label;
}

final _period = PeriodState();
var _showIncome = true, _showExpense = true, _showTotal = false;
var _group = _Group.auto;

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: analyticsFilter, builder: (context, filter, _) => _body(context, filter));

  Widget _body(BuildContext context, TxFilter filter) {
    final all = StoreScope.of(context).txns;
    if (all.isEmpty) {
      return Column(children: [
        const TabBarTitle('Analytics'),
        Expanded(
          child: EmptyState(title: 'Nothing to analyse yet', text: 'Trends and averages appear after your first entries.', actions: [
            FilledButton(onPressed: () => showAddTxn(context), child: const Text('Add entry')),
          ]),
        ),
      ]);
    }
    final today = dateOnly(DateTime.now());
    final span = _period.span(all);
    final matching = all.where(filter.matches).toList();
    final txns = matching.where((t) => span.contains(t.date)).toList();
    final group = _group != _Group.auto ? _group : (span.range == Range.year || span.range == Range.all ? _Group.month : _Group.day);
    DateTime keyOf(DateTime d) => switch (group) {
          _Group.month => DateTime(d.year, d.month),
          _Group.year => DateTime(d.year),
          _ => dateOnly(d),
        };
    final last = span.last.isAfter(today) ? today : span.last;
    final buckets = <DateTime, (int, int)>{};
    for (var d = span.start; !d.isAfter(last); d = addDays(d, 1)) {
      buckets[keyOf(d)] = (0, 0);
    }
    for (final t in txns) {
      final key = keyOf(t.date);
      final bucket = buckets[key];
      if (bucket == null) continue;
      buckets[key] = (bucket.$1 + (t.kind == TxnKind.income ? t.amount : 0), bucket.$2 + (t.kind == TxnKind.expense ? t.amount : 0));
    }
    final keys = buckets.keys.toList(), values = buckets.values.toList();
    final income = sumOf(txns, TxnKind.income), expense = sumOf(txns, TxnKind.expense);
    final daysCount = last.difference(span.start).inHours ~/ 24 + 1;
    final days = daysCount < 1 ? 1 : daysCount;
    final previous = _period.canStep ? Span.of(_period.range, _period.offset - 1, today, span.start) : null;

    String bucketName(DateTime d) => switch (group) {
          _Group.month => '${monthNames[d.month - 1].substring(0, 3)} ${d.year}',
          _Group.year => '${d.year}',
          _ => dayText(d),
        };
    String point(int i) {
      final (inc, exp) = values[i];
      final date = bucketName(keys[i]);
      if (_showTotal) return '$date  ${money(inc - exp)}';
      if (_showIncome && _showExpense) return '$date  +${money(inc)}  -${money(exp)}';
      return '$date  ${money(_showIncome ? inc : exp)}';
    }

    Widget chip(String label, bool selected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(onTap),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: selected ? Theme.of(context).colorScheme.secondaryContainer : null, borderRadius: BorderRadius.circular(12)),
              child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
            ),
          ),
        );

    Widget columns(String label, String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            Text(a, style: TextStyle(fontSize: 14, color: incomeColor(context))),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: ConstrainedBox(constraints: const BoxConstraints(minWidth: 84), child: Text(b, textAlign: TextAlign.end, style: TextStyle(fontSize: 14, color: expenseColor(context)))),
            ),
          ]),
        );
    final posted = txns.where((t) => !dateOnly(t.date).isAfter(today)).toList();
    String average(TxnKind kind, int times) => money((sumOf(posted, kind) / days * times).round());
    String change(int now, int before) => before == 0 ? '-' : '${now > before ? '+' : ''}${(now - before) * 100 ~/ before.abs()}%';

    return Column(children: [
      const TabBarTitle('Analytics'),
      PeriodHeader(state: _period, span: span, onChanged: () => setState(() {}), onFilter: () => showFilters(context, analyticsFilter)),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 16), children: [
          FilterChipRow(analyticsFilter),
          TrendChart(
            height: 200,
            rows: 5,
            labels: axisDates(keys, months: group == _Group.month, years: group == _Group.year),
            series: _showTotal
                ? [([for (final v in values) v.$1 - v.$2], chartColor)]
                : [
                    if (_showIncome) ([for (final v in values) v.$1], incomeColor(context)),
                    if (_showExpense) ([for (final v in values) v.$2], expenseColor(context)),
                  ],
            pointLabel: point,
          ),
          SizedBox(
            height: 44,
            child: Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(children: [
              chip('Income', _showIncome && !_showTotal, () {
                _showIncome = _showTotal || !_showIncome;
                _showTotal = false;
              }),
              chip('Expenses', _showExpense && !_showTotal, () {
                _showExpense = _showTotal || !_showExpense;
                _showTotal = false;
              }),
              chip('Total', _showTotal, () {
                _showTotal = !_showTotal;
                if (!_showTotal) _showIncome = _showExpense = true;
              }),
                  ]),
                ),
              ),
              PopupMenuButton<_Group>(
                tooltip: 'Group by',
                onSelected: (g) => setState(() => _group = g),
                itemBuilder: (_) => [for (final g in _Group.values) PopupMenuItem(value: g, child: Text(g.label))],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(children: [const Icon(Icons.show_chart_rounded, size: 18), const SizedBox(width: 2), Text(group.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))]),
                ),
              ),
            ]),
          ),
          CashFlowCard(subtitle: span.label, income: income, expense: expense),
          const SizedBox(height: 8),
          SectionCard(title: 'Average', subtitle: span.label, children: [
            for (final (name, times) in const [('Day', 1), ('Week', 7), ('Month', 30)]) columns(name, average(TxnKind.income, times), average(TxnKind.expense, times)),
          ]),
          if (previous != null) ...[
            const SizedBox(height: 8),
            () {
              final before = matching.where((t) => previous.contains(t.date)).toList();
              final inc = sumOf(before, TxnKind.income), exp = sumOf(before, TxnKind.expense);
              return SectionCard(title: 'Compare', subtitle: 'vs. ${previous.label}', children: [
                columns('Cash flow', money(inc), money(exp)),
                columns('Amount', money(income - inc, sign: true), money(expense - exp, sign: true)),
                columns('Percent', change(income, inc), change(expense, exp)),
              ]);
            }(),
          ],
        ]),
      ),
    ]);
  }
}
