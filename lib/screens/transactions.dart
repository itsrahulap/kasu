import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';

final _period = PeriodState();
var _grid = false;

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Store store, Txn t, String q) =>
      q.isEmpty ||
      [t.note, t.category, t.sub, store.account(t.accountId)?.name ?? '', store.account(t.toAccountId)?.name ?? '', '${t.amount / 100}'].any((s) => s.toLowerCase().contains(q));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: txFilter, builder: (context, filter, _) => _body(context, filter));

  Widget _body(BuildContext context, TxFilter filter) {
    final store = StoreScope.of(context);
    final q = _search.text.trim().toLowerCase();
    final span = _period.span(store.txns);
    final matching = store.txns.where((t) => filter.matches(t) && _matches(store, t, q)).toList();
    final txns = matching.where((t) => span.contains(t.date)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: SearchBar(
          controller: _search,
          hintText: 'Search',
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(Theme.of(context).colorScheme.secondaryContainer),
          leading: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.search_rounded)),
          trailing: [
            if (_search.text.isNotEmpty) IconButton(tooltip: 'Clear search', onPressed: () => setState(_search.clear), icon: const Icon(Icons.close_rounded)),
            IconButton(tooltip: 'View mode', onPressed: () => setState(() => _grid = !_grid), icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_on_rounded)),
          ],
          onChanged: (_) => setState(() {}),
        ),
      ),
      PeriodHeader(state: _period, span: span, onChanged: () => setState(() {}), onFilter: () => showFilters(context, txFilter)),
      FilterChipRow(txFilter),
      SummaryRow(txns),
      Expanded(child: _grid && span.range != Range.day ? _calendar(span, matching, txns) : _list(txns)),
    ]);
  }

  Widget _list(List<Txn> txns) {
    final rows = <Object>[];
    DateTime? day;
    for (final t in txns) {
      final d = dateOnly(t.date);
      if (d != day) rows.add(day = d);
      rows.add(t);
    }
    final nets = <DateTime, int>{};
    for (final t in txns) {
      final d = dateOnly(t.date);
      nets[d] = (nets[d] ?? 0) + (t.kind == TxnKind.income ? t.amount : (t.kind == TxnKind.expense ? -t.amount : 0));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: rows.length,
      itemBuilder: (context, i) => switch (rows[i]) {
        final Txn t => TxRow(t),
        final Object d => Column(children: [if (i > 0) const Divider(indent: 8, endIndent: 8), _dayHeader(d as DateTime, nets[d]!)]),
      },
    );
  }

  Widget _dayHeader(DateTime day, int net) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: () => _openDay(day),
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: 16),
          child: Row(children: [
            SizedBox(width: 35, child: Text('${day.day}', style: const TextStyle(fontSize: 16))),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(weekdayNames[day.weekday - 1], style: const TextStyle(fontSize: 14)),
                Text(monthLabel(day), style: TextStyle(fontSize: 12, color: muted)),
              ]),
            ),
            Text('∑ ${money(net)}', style: TextStyle(fontSize: 12, color: net < 0 ? expenseColor(context) : incomeColor(context))),
          ]),
        ),
      ),
    );
  }

  Future<void> _openDay(DateTime day) => showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _DaySheet(day));

  Widget _calendar(Span span, List<Txn> matching, List<Txn> txns) {
    final scheme = Theme.of(context).colorScheme;
    final length = span.last.difference(span.start).inDays;
    if (span.range == Range.week || (span.range == Range.custom && length <= 31)) {
      return _totalRows([for (var d = span.start; !d.isAfter(span.last); d = addDays(d, 1)) d], txns, (d, x) => dateOnly(x) == d, (d) => '${weekdayNames[d.weekday - 1]}, ${shortDate(d)}', _openDay);
    }
    if (span.range != Range.month) {
      final today = dateOnly(DateTime.now());
      final last = span.range == Range.year || !span.last.isAfter(today) ? span.last : today;
      return _totalRows(
          [for (var m = DateTime(last.year, last.month); !m.isBefore(DateTime(span.start.year, span.start.month)); m = DateTime(m.year, m.month - 1)) m],
          txns,
          (m, x) => x.year == m.year && x.month == m.month,
          monthLabel,
          (m) => setState(() {
                final now = DateTime.now();
                _period
                  ..custom = null
                  ..range = Range.month
                  ..offset = (m.year - now.year) * 12 + m.month - now.month;
              }));
    }
    final byDay = <DateTime, (int, int, bool)>{};
    for (final t in matching) {
      final d = dateOnly(t.date);
      final (i, e, moved) = byDay[d] ?? (0, 0, false);
      byDay[d] = (i + (t.kind == TxnKind.income ? t.amount : 0), e + (t.kind == TxnKind.expense ? t.amount : 0), moved || t.kind == TxnKind.transfer);
    }
    final first = addDays(span.start, -(span.start.weekday % 7));
    final today = dateOnly(DateTime.now());
    String plain(int v) => money(v).replaceAll('₹', '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 80),
      child: Column(children: [
        Row(children: [
          for (final (i, name) in const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].indexed)
            Expanded(child: Padding(padding: const EdgeInsets.all(6), child: Text(name, textAlign: TextAlign.center, style: TextStyle(color: i == 0 ? expenseColor(context) : null)))),
        ]),
        for (var w = 0; w < 6; w++)
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: () {
                    final day = addDays(first, w * 7 + i);
                    final inside = day.month == span.start.month;
                    final (income, expense, moved) = byDay[day] ?? (0, 0, false);
                    return InkWell(
                      onTap: () => _openDay(day),
                      child: Container(
                        decoration: BoxDecoration(color: inside ? null : scheme.secondaryContainer, border: Border.all(color: scheme.outlineVariant, width: 0.5)),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: Column(children: [
                            const SizedBox(height: 4),
                            CircleAvatar(
                              radius: 13,
                              backgroundColor: day == today ? scheme.primary : Colors.transparent,
                              child: Text('${day.day}', style: TextStyle(fontSize: 14, color: day == today ? scheme.onPrimary : (i == 0 ? expenseColor(context) : scheme.onSurface))),
                            ),
                            if (income > 0) Text(plain(income), style: TextStyle(fontSize: 11, color: incomeColor(context))),
                            if (expense > 0) Text(plain(expense), style: TextStyle(fontSize: 11, color: expenseColor(context))),
                            if (moved) Icon(Icons.redo_rounded, size: 14, color: scheme.onSurfaceVariant),
                          ]),
                        ),
                      ),
                    );
                  }(),
                ),
            ]),
          ),
      ]),
    );
  }

  Widget _totalRows(List<DateTime> keys, List<Txn> txns, bool Function(DateTime, DateTime) belongs, String Function(DateTime) label, void Function(DateTime) onTap) => ListView.builder(
        padding: const EdgeInsets.only(bottom: 88),
        itemCount: keys.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => onTap(keys[i]),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              Text(label(keys[i]), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              SummaryRow([for (final t in txns) if (belongs(keys[i], t.date)) t]),
            ]),
          ),
        ),
      );
}

class _DaySheet extends StatefulWidget {
  const _DaySheet(this.day);
  final DateTime day;
  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late var _day = widget.day;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final today = dateOnly(DateTime.now());
    final week = {for (var i = -3; i <= 3; i++) addDays(_day, i): <Txn>[]};
    for (final t in store.txns) {
      week[dateOnly(t.date)]?.add(t);
    }
    final list = week[_day]!;
    Widget dot(Color c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: CircleAvatar(radius: 2.5, backgroundColor: c));
    return SizedBox.expand(
      child: Stack(children: [
        Column(children: [
          SizedBox(
            height: 64,
            child: Stack(alignment: Alignment.center, children: [
              Align(alignment: Alignment.centerLeft, child: IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded))),
              Text('${monthNames[_day.month - 1]} ${_day.day}, ${_day.year}', style: const TextStyle(fontSize: 22)),
            ]),
          ),
          Row(children: [
            for (final entry in week.entries)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _day = entry.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(color: entry.key == _day ? scheme.secondaryContainer : null, borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Text(weekdayNames[entry.key.weekday - 1].substring(0, 3), style: TextStyle(fontSize: 15, color: entry.key.weekday == 7 ? expenseColor(context) : null)),
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: entry.key == today ? scheme.primary : Colors.transparent,
                        child: Text('${entry.key.day}', style: TextStyle(fontSize: 20, color: entry.key == today ? scheme.onPrimary : scheme.onSurface)),
                      ),
                      SizedBox(
                        height: 8,
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (entry.value.any((t) => t.kind == TxnKind.income)) dot(incomeColor(context)),
                          if (entry.value.any((t) => t.kind == TxnKind.expense)) dot(expenseColor(context)),
                          if (entry.value.any((t) => t.kind == TxnKind.transfer)) dot(scheme.onSurfaceVariant),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          SummaryRow(list),
          Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 88), children: [for (final t in list) TxRow(t)])),
        ]),
        Positioned(right: 16, bottom: 16, child: FloatingActionButton(tooltip: 'Add transaction', onPressed: () => showAddTxn(context, date: _day.add(const Duration(hours: 12))), child: const Icon(Icons.add_rounded))),
      ]),
    );
  }
}
