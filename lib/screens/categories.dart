import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_categories.dart';

enum Span { week, month, year, all }

DateTime _shift(DateTime d, Span span, int by) => switch (span) {
      Span.week => DateTime(d.year, d.month, d.day + 7 * by),
      Span.month => DateTime(d.year, d.month + by),
      Span.year => DateTime(d.year + by, d.month),
      Span.all => d,
    };

(DateTime, DateTime) periodRange(DateTime anchor, Span span, List<Txn> txns) {
  final today = dateOnly(DateTime.now());
  switch (span) {
    case Span.week:
      final monday = DateTime(anchor.year, anchor.month, anchor.day - anchor.weekday + 1);
      return (monday, DateTime(monday.year, monday.month, monday.day + 6));
    case Span.month:
      return (DateTime(anchor.year, anchor.month), DateTime(anchor.year, anchor.month + 1, 0));
    case Span.year:
      return (DateTime(anchor.year), DateTime(anchor.year, 12, 31));
    case Span.all:
      var first = today, last = today;
      for (final t in txns) {
        final d = dateOnly(t.date);
        if (d.isBefore(first)) first = d;
        if (d.isAfter(last)) last = d;
      }
      return (first, last);
  }
}

String periodLabel(DateTime anchor, Span span) {
  final (start, end) = periodRange(anchor, span, const []);
  return switch (span) {
    Span.week => '${shortDate(start)} – ${shortDate(end)} ${end.year}',
    Span.month => monthLabel(start),
    Span.year => '${start.year}',
    Span.all => 'All time',
  };
}

class PeriodBar extends StatelessWidget {
  const PeriodBar({super.key, required this.anchor, required this.span, required this.onChanged, required this.onSpan});
  final DateTime anchor;
  final Span span;
  final ValueChanged<DateTime> onChanged;
  final ValueChanged<Span> onSpan;

  @override
  Widget build(BuildContext context) {
    final canGoPrevious = span != Span.all;
    final canGoNext = canGoPrevious && !periodRange(_shift(anchor, span, 1), span, const []).$1.isAfter(DateTime.now());
    return Row(children: [
      const SizedBox(width: 4),
      const Icon(Icons.calendar_today_outlined, size: 20),
      const SizedBox(width: 12),
      Expanded(child: Text(periodLabel(anchor, span), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
      IconButton(tooltip: 'Previous', onPressed: canGoPrevious ? () => onChanged(_shift(anchor, span, -1)) : null, icon: const Icon(Icons.chevron_left)),
      IconButton(tooltip: 'Next', onPressed: canGoNext ? () => onChanged(_shift(anchor, span, 1)) : null, icon: const Icon(Icons.chevron_right)),
      PopupMenuButton<Span>(
        tooltip: 'Period length',
        icon: const Icon(Icons.filter_list),
        initialValue: span,
        onSelected: onSpan,
        itemBuilder: (_) => const [
          PopupMenuItem(value: Span.week, child: Text('Week')),
          PopupMenuItem(value: Span.month, child: Text('Month')),
          PopupMenuItem(value: Span.year, child: Text('Year')),
          PopupMenuItem(value: Span.all, child: Text('All time')),
        ],
      ),
    ]);
  }
}

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _anchor = DateTime.now();
  var _span = Span.month;
  var _kind = TxnKind.expense;

  @override
  Widget build(BuildContext context) {
    final all = StoreScope.of(context).txns;
    final (start, end) = periodRange(_anchor, _span, all);
    final txns = between(all, start, end);
    final totals = byCategory(txns, _kind);
    final total = totals.values.fold(0, (s, v) => s + v);
    final color = _kind == TxnKind.expense ? expenseColor(context) : incomeColor(context);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Category category(String name) => _kind == TxnKind.expense ? categoryOf(name) : incomeCategories.firstWhere((c) => c.name == name, orElse: () => incomeCategories.firstWhere((c) => c.name == 'Other'));

    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 88), children: [
      ScreenTitle('Categories',
          action: IconButton(tooltip: 'Edit categories', onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditCategoriesScreen())), icon: const Icon(Icons.edit))),
      SegmentedButton<TxnKind>(
        segments: const [ButtonSegment(value: TxnKind.expense, label: Text('Expense')), ButtonSegment(value: TxnKind.income, label: Text('Income'))],
        selected: {_kind},
        onSelectionChanged: (s) => setState(() => _kind = s.first),
      ),
      const SizedBox(height: 8),
      PeriodBar(
        anchor: _anchor,
        span: _span,
        onChanged: (d) => setState(() => _anchor = d),
        onSpan: (s) => setState(() {
          _span = s;
          _anchor = DateTime.now();
        }),
      ),
      const SizedBox(height: 8),
      SectionCard(children: [
        Center(
          child: Donut(
            size: 190,
            stroke: 21,
            parts: [for (final e in totals.entries) (e.value, category(e.key).color)],
            center: Padding(padding: const EdgeInsets.all(28), child: FittedBox(child: Text(money(total), style: TextStyle(fontSize: 22, color: color)))),
          ),
        ),
        const SizedBox(height: 16),
        if (totals.isEmpty) Center(child: Text('Nothing in this period', style: TextStyle(color: muted))),
        for (final e in totals.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: MergeSemantics(
              child: Row(children: [
                IconTile(category(e.key).icon, category(e.key).color, size: 42, round: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.key, style: TextStyle(fontSize: 15, color: muted)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: total == 0 ? 0 : e.value / total, color: category(e.key).color, minHeight: 5, borderRadius: BorderRadius.circular(3)),
                  ]),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(e.value), style: TextStyle(fontSize: 15, color: color)),
                  Text('${total == 0 ? 0 : (e.value * 100 / total).round()}%', style: TextStyle(fontSize: 12, color: muted)),
                ]),
              ]),
            ),
          ),
      ]),
    ]);
  }
}
