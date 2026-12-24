import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ledger.dart';
import 'models.dart';
import 'screens/accounts.dart';
import 'screens/add_txn.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

final shellTab = ValueNotifier<int>(0);
final txFilter = ValueNotifier<TxFilter>(const TxFilter());
final categoriesFilter = ValueNotifier<TxFilter>(const TxFilter());
final analyticsFilter = ValueNotifier<TxFilter>(const TxFilter());

void pruneFilters(Store store) {
  final names = {for (final c in [...expenseCategories, ...incomeCategories]) c.name};
  for (final filter in [txFilter, categoriesFilter, analyticsFilter]) {
    final f = filter.value;
    if (f.accounts.every((id) => store.account(id) != null) && f.categories.every(names.contains)) continue;
    filter.value = TxFilter(kinds: f.kinds, accounts: f.accounts.where((id) => store.account(id) != null).toSet(), categories: f.categories.where(names.contains).toSet());
  }
}

class TabBarTitle extends StatelessWidget {
  const TabBarTitle(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 22))), ?action]),
        ),
      );
}

class PeriodHeader extends StatelessWidget {
  const PeriodHeader({super.key, required this.state, required this.span, required this.onChanged, required this.onFilter});
  final PeriodState state;
  final Span span;
  final VoidCallback onChanged, onFilter;

  void _step(int by) {
    state.offset += by;
    onChanged();
  }

  Future<void> _pick(BuildContext context) async {
    final txns = StoreScope.of(context).txns;
    final first = txns.isEmpty ? DateTime.now() : txns.last.date;
    final picked = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) {
        Widget option(Range range, String name, [IconData? icon]) => ListTile(
              leading: icon == null ? null : Icon(icon),
              title: Text(name),
              subtitle: icon == null ? Text(Span.of(range, 0, DateTime.now(), first).label) : null,
              trailing: state.custom == null && state.range == range && state.offset == 0 ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(c, range),
            );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              option(Range.day, 'Today'),
              option(Range.week, 'This week'),
              option(Range.month, 'This month'),
              option(Range.year, 'This year'),
              const Divider(),
              option(Range.all, 'All time', Icons.all_inclusive_rounded),
              option(Range.custom, 'Custom', Icons.calendar_month_rounded),
            ]),
          ),
        );
      },
    );
    if (picked is! Range || !context.mounted) return;
    if (picked == Range.custom) {
      final chosen = await showDateRangePicker(context: context, firstDate: DateTime(2000), lastDate: DateTime(2100));
      if (chosen == null) return;
      state.custom = Span(Range.custom, chosen.start, chosen.end);
    } else {
      state.custom = null;
      state.range = picked;
    }
    state.offset = 0;
    onChanged();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: Row(children: [
          Expanded(
            child: InkWell(
              onTap: () => _pick(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
                child: Row(children: [
                  const Icon(Icons.date_range_rounded, size: 18),
                  const SizedBox(width: 14),
                  Flexible(child: Text(span.label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                ]),
              ),
            ),
          ),
          IconButton(tooltip: 'Previous period', onPressed: state.canStep ? () => _step(-1) : null, icon: const Icon(Icons.chevron_left_rounded)),
          IconButton(tooltip: 'Next period', onPressed: state.canStep ? () => _step(1) : null, icon: const Icon(Icons.chevron_right_rounded)),
          IconButton(tooltip: 'Filters', onPressed: onFilter, icon: const Icon(Icons.filter_list_rounded)),
        ]),
      );
}

typedef _Look = (String, IconData, Color);

_Look _kindLook(BuildContext context, TxnKind kind) => switch (kind) {
      TxnKind.income => ('Income', Icons.arrow_upward_rounded, incomeColor(context)),
      TxnKind.expense => ('Expense', Icons.arrow_downward_rounded, expenseColor(context)),
      TxnKind.transfer => ('Transfer', Icons.swap_horiz_rounded, appColors[5]),
    };

_Look _accountLook(Account a) => (a.label, iconOfAccount(a), colorOfAccount(a));

_Look _categoryLook(String name) {
  final c = categoryOf(name);
  return (name, c.icon, c.color);
}

Future<void> showFilters(BuildContext context, ValueNotifier<TxFilter> filter) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FilterSheet(filter),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.filter);
  final ValueNotifier<TxFilter> filter;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _kinds = {...widget.filter.value.kinds};
  late final _accounts = {...widget.filter.value.accounts};
  late final _categories = {...widget.filter.value.categories};

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    Widget chips<T>(Set<T> set, List<(T, _Look)> options) => Wrap(spacing: 6, runSpacing: 8, children: [
          for (final (value, look) in options)
            AppChip(look.$1,
                leading: IconTile(look.$2, look.$3, size: 24, round: true),
                color: look.$3,
                selected: set.contains(value),
                onTap: () => setState(() => set.contains(value) ? set.remove(value) : set.add(value))),
        ]);
    const heading = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 3);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                chips(_kinds, [for (final k in TxnKind.values) (k, _kindLook(context, k))]),
                const Text('Accounts', style: heading),
                chips(_accounts, [for (final a in store.accounts) (a.id, _accountLook(a))]),
                const Text('Categories', style: heading),
                chips(_categories, [for (final name in {for (final c in [...expenseCategories, ...incomeCategories]) c.name}) (name, _categoryLook(name))]),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              widget.filter.value = TxFilter(kinds: _kinds, accounts: _accounts, categories: _categories);
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ]),
      ),
    );
  }
}

class FilterChipRow extends StatelessWidget {
  const FilterChipRow(this.filter, {super.key});
  final ValueNotifier<TxFilter> filter;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final f = filter.value;
    final chips = <(_Look, TxFilter)>[
      for (final k in f.kinds) (_kindLook(context, k), TxFilter(kinds: {...f.kinds}..remove(k), accounts: f.accounts, categories: f.categories)),
      for (final c in f.categories) (_categoryLook(c), TxFilter(kinds: f.kinds, accounts: f.accounts, categories: {...f.categories}..remove(c))),
      for (final id in f.accounts)
        if (store.account(id) case final a?) (_accountLook(a), TxFilter(kinds: f.kinds, accounts: {...f.accounts}..remove(id), categories: f.categories)),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final (look, without) in chips)
            AppChip(look.$1, leading: IconTile(look.$2, look.$3, size: 24, round: true), color: look.$3, selected: true, removable: true, onTap: () => filter.value = without),
        ]),
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  const SummaryRow(this.txns, {super.key});
  final List<Txn> txns;
  @override
  Widget build(BuildContext context) {
    var income = 0, expense = 0;
    for (final t in txns) {
      if (t.kind == TxnKind.income) income += t.amount;
      if (t.kind == TxnKind.expense) expense += t.amount;
    }
    Widget cell(String text, Color color) => Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: TextStyle(fontSize: 12, color: color))));
    return SizedBox(
      height: scaled(context, 26),
      child: Row(children: [
        cell(money(income), incomeColor(context)),
        cell(money(expense), expenseColor(context)),
        cell('∑ ${money(income - expense)}', income < expense ? expenseColor(context) : incomeColor(context)),
      ]),
    );
  }
}

class TxRow extends StatelessWidget {
  const TxRow(this.txn, {super.key});
  final Txn txn;
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final transfer = txn.kind == TxnKind.transfer;
    final category = categoryOf(txn.category);
    Widget line(String? id) {
      final a = store.account(id);
      if (a == null) return const SizedBox.shrink();
      final color = colorOfAccount(a);
      return Row(children: [
        Icon(iconOfAccount(a), size: 12, color: color),
        const SizedBox(width: 2),
        Flexible(child: Text(a.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: color))),
      ]);
    }

    return InkWell(
      onTap: () => showAddTxn(context, edit: txn),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              if (transfer) IconTile(Icons.redo_rounded, scheme.secondaryContainer, round: true) else IconTile(category.icon, category.color),
              if (!transfer && txn.sub.isNotEmpty)
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
                    child: IconTile(category.iconFor(txn.sub), category.colorFor(txn.sub), size: 16, round: true),
                  ),
                ),
            ]),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (transfer) ...[line(txn.accountId), line(txn.toAccountId)] else ...[
                  Text(txn.sub.isEmpty ? txn.category : '${txn.category} • ${txn.sub}', style: const TextStyle(fontSize: 14)),
                  line(txn.accountId),
                ],
                if (txn.note.isNotEmpty) Text(txn.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(money(txn.amount), style: TextStyle(fontSize: 14, color: transfer ? scheme.onSurface : (txn.kind == TxnKind.income ? incomeColor(context) : expenseColor(context)))),
              Text(clock(txn.date), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class ShareRow extends StatelessWidget {
  const ShareRow({super.key, required this.icon, required this.color, required this.name, required this.amount, required this.total, required this.amountColor, this.onTap});
  final IconData icon;
  final Color color, amountColor;
  final String name;
  final int amount, total;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final share = total > 0 ? amount / total : 0.0;
    final fill = math.max(1, (share * 1000).round());
    Widget pill(int flex, Color c) => Expanded(flex: flex, child: Container(height: 8, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))));
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: scaled(context, 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            IconTile(icon, color, size: 40, round: true),
            const SizedBox(width: 16),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(children: [
                  Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16))),
                  Text(money(amount), style: TextStyle(fontSize: 16, color: amountColor)),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Grow((t) {
                      final grown = math.max(1, (fill * t).round());
                      return Row(children: [
                        pill(grown, color),
                        if (grown < 1000) ...[const SizedBox(width: 4), pill(1000 - grown, Theme.of(context).colorScheme.outlineVariant)],
                      ]);
                    }),
                  ),
                  SizedBox(width: scaled(context, 40), child: Text(share > 0 && share < 0.01 ? '<1%' : '${(share * 100).toInt()}%', maxLines: 1, softWrap: false, textAlign: TextAlign.end, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

List<String> axisDates(List<DateTime> days, {required bool months, bool years = false}) {
  if (days.isEmpty) return const [];
  final n = math.min(4, days.length);
  final thisYear = DateTime.now().year;
  return [
    for (var i = 0; i < n; i++)
      () {
        final d = days[n == 1 ? 0 : i * (days.length - 1) ~/ (n - 1)];
        final m = monthNames[d.month - 1].substring(0, 3);
        if (years) return '${d.year}';
        if (months) return d.year == thisYear ? m : '$m ${d.year}';
        return '$m ${d.day.toString().padLeft(2, '0')}';
      }()
  ];
}

class PeriodMenu extends StatelessWidget {
  const PeriodMenu({super.key, required this.onPick});
  final ValueChanged<Range> onPick;
  @override
  Widget build(BuildContext context) => PopupMenuButton<Range>(
        tooltip: 'Show menu',
        icon: const Icon(Icons.more_vert_rounded),
        onSelected: onPick,
        itemBuilder: (_) => const [
          PopupMenuItem(value: Range.day, child: Text('Today')),
          PopupMenuItem(value: Range.week, child: Text('This week')),
          PopupMenuItem(value: Range.month, child: Text('This month')),
          PopupMenuItem(value: Range.year, child: Text('This year')),
          PopupMenuItem(value: Range.all, child: Text('All time')),
        ],
      );
}

class BalanceHistory extends StatefulWidget {
  const BalanceHistory({super.key, required this.accounts, required this.period});
  final List<Account> accounts;
  final PeriodState period;
  @override
  State<BalanceHistory> createState() => _BalanceHistoryState();
}

class _BalanceHistoryState extends State<BalanceHistory> {
  @override
  Widget build(BuildContext context) {
    final txns = StoreScope.of(context).txns;
    final period = widget.period;
    final accounts = widget.accounts;
    final today = dateOnly(DateTime.now());
    final span = period.span(txns);
    final last = span.last.isAfter(today) ? today : span.last;
    final monthly = period.range == Range.year || period.range == Range.all;
    final series = balanceSeries(accounts, txns, span.start, last, monthly: monthly);
    final change = totalBalance(accounts, txns, upTo: last) - totalBalance(accounts, txns, upTo: addDays(span.start, -1));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Grow((t) => Text(money((totalBalance(accounts, txns, upTo: today) * t).round()), style: const TextStyle(fontSize: 22))),
            Text.rich(
                TextSpan(children: [
                  TextSpan(text: money(change, sign: true), style: TextStyle(color: change < 0 ? expenseColor(context) : incomeColor(context))),
                  TextSpan(text: ' ${span.label}'),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
        ),
        IconButton(tooltip: 'Previous period', onPressed: period.canStep ? () => setState(() => period.offset--) : null, icon: const Icon(Icons.chevron_left_rounded)),
        IconButton(tooltip: 'Next period', onPressed: period.canStep && period.offset < 0 ? () => setState(() => period.offset++) : null, icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      const SizedBox(height: 8),
      TrendChart(
        height: 124,
        series: [([for (final p in series) p.$2], chartColor)],
        negative: expenseColor(context),
        labels: axisDates([for (final p in series) p.$1], months: monthly),
        pointLabel: (i) => '${dayText(series[i].$1)}  ${money(series[i].$2)}',
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final (range, name) in const [(Range.week, 'Week'), (Range.month, 'Month'), (Range.year, 'Year'), (Range.all, 'All')])
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              period.range = range;
              period.offset = 0;
            }),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 48),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: period.range == range ? Theme.of(context).colorScheme.secondaryContainer : null, borderRadius: BorderRadius.circular(12)),
                  child: Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ),
      ]),
      ),
    ]);
  }
}

class DayHeader extends StatelessWidget {
  const DayHeader(this.day, this.net, {super.key, this.onTap});
  final DateTime day;
  final int net;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: scaled(context, 52),
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: 16),
          child: Row(children: [
            SizedBox(width: scaled(context, 35), child: Text('${day.day}', style: const TextStyle(fontSize: 16))),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(weekdayNames[day.weekday - 1], style: const TextStyle(fontSize: 14)),
                Text(monthLabel(day), style: TextStyle(fontSize: 12, color: muted)),
              ]),
            ),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text('∑ ${money(net)}', style: TextStyle(fontSize: 12, color: net < 0 ? expenseColor(context) : incomeColor(context))))),
          ]),
        ),
      ),
    );
  }
}
