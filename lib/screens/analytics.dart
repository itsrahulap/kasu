import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'categories.dart';

enum _Line { income, expenses, total }

enum _Group { day, week, month }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  var _anchor = DateTime.now();
  var _span = Span.year;
  var _group = _Group.month;
  final _lines = {_Line.income, _Line.expenses};

  @override
  Widget build(BuildContext context) {
    final all = StoreScope.of(context).txns;
    final (start, end) = periodRange(_anchor, _span, all);
    final txns = between(all, start, end).toList();
    final income = sumOf(txns, TxnKind.income);
    final expense = sumOf(txns, TxnKind.expense);

    final buckets = <DateTime, (int, int)>{};
    DateTime keyOf(DateTime d) => switch (_group) {
          _Group.day => dateOnly(d),
          _Group.week => DateTime(d.year, d.month, d.day - d.weekday + 1),
          _Group.month => DateTime(d.year, d.month),
        };
    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      buckets[keyOf(d)] = (0, 0);
    }
    for (final t in txns) {
      final key = keyOf(t.date);
      final (i, e) = buckets[key]!;
      buckets[key] = (i + (t.kind == TxnKind.income ? t.amount : 0), e + (t.kind == TxnKind.expense ? t.amount : 0));
    }
    final values = buckets.values;
    final keys = buckets.keys.toList();
    final labels = {for (var i = 0; i < 4; i++) ((keys.length - 1) * i / 3).round()}.map((i) {
      final d = keys[i].isBefore(start) ? start : keys[i];
      return _group == _Group.month ? '${monthNames[d.month - 1].substring(0, 3)} ${d.year % 100}' : shortDate(d);
    }).toList();

    final today = dateOnly(DateTime.now());
    final last = end.isAfter(today) ? today : end;
    final elapsed = DateTime.utc(last.year, last.month, last.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1;
    final days = elapsed < 1 ? 1 : elapsed;

    final subtitle = periodLabel(_anchor, _span);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
      const ScreenTitle('Analytics'),
      PeriodBar(
        anchor: _anchor,
        span: _span,
        onChanged: (d) => setState(() => _anchor = d),
        onSpan: (s) => setState(() {
          _span = s;
          _anchor = DateTime.now();
          final (from, to) = periodRange(_anchor, s, all);
          _group = to.difference(from).inDays > 90 ? _Group.month : _Group.day;
        }),
      ),
      const SizedBox(height: 8),
      TrendChart(
        height: 240,
        labels: labels,
        series: [
          if (_lines.contains(_Line.income)) ([for (final v in values) v.$1], incomeColor(context)),
          if (_lines.contains(_Line.expenses)) ([for (final v in values) v.$2], expenseColor(context)),
          if (_lines.contains(_Line.total)) ([for (final v in values) v.$1 - v.$2], Theme.of(context).colorScheme.primary),
        ],
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: Wrap(spacing: 6, children: [
            for (final (line, name) in const [(_Line.income, 'Income'), (_Line.expenses, 'Expenses'), (_Line.total, 'Total')])
              FilterChip(
                label: Text(name),
                showCheckmark: false,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                backgroundColor: Colors.transparent,
                selected: _lines.contains(line),
                onSelected: (on) => setState(() {
                  if (on) {
                    _lines.add(line);
                  } else if (_lines.length > 1) {
                    _lines.remove(line);
                  }
                }),
              ),
          ]),
        ),
        PopupMenuButton<_Group>(
          tooltip: 'Group by',
          initialValue: _group,
          onSelected: (g) => setState(() => _group = g),
          itemBuilder: (_) => const [PopupMenuItem(value: _Group.day, child: Text('Day')), PopupMenuItem(value: _Group.week, child: Text('Week')), PopupMenuItem(value: _Group.month, child: Text('Month'))],
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              const Icon(Icons.show_chart, size: 18),
              const SizedBox(width: 4),
              Text(switch (_group) { _Group.day => 'Day', _Group.week => 'Week', _Group.month => 'Month' }, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      CashFlowCard(subtitle: subtitle, income: income, expense: expense),
      const SizedBox(height: 8),
      SectionCard(title: 'Average', subtitle: subtitle, children: [
        for (final (name, length) in const [('Day', 1.0), ('Week', 7.0), ('Month', 30.44)])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Expanded(child: Text(name, style: TextStyle(color: muted))),
              Text(money((income / days * length / 100).round() * 100), style: TextStyle(color: incomeColor(context))),
              SizedBox(width: 100, child: Text(money((expense / days * length / 100).round() * 100), textAlign: TextAlign.right, style: TextStyle(color: expenseColor(context)))),
            ]),
          ),
      ]),
    ]);
  }
}
