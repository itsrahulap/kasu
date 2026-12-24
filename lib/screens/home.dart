import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'budgets.dart';
import 'categories.dart';
import 'settings.dart';

const _cardNames = {'balance': 'Total balance', 'accounts': 'Accounts', 'cashFlow': 'Cash flow', 'categories': 'Categories', 'budgets': 'Budgets'};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

var _balanceRange = Range.all;
var _balanceOffset = 0;
var _cashRange = Range.month;
var _categoryRange = Range.month;
var _categoryIncome = false;

class _HomeScreenState extends State<HomeScreen> {
  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  Span _span(Range range, List<Txn> txns, [int offset = 0]) =>
      Span.of(range, offset, DateTime.now(), txns.isEmpty ? dateOnly(DateTime.now()) : dateOnly(txns.last.date));

  Future<void> _pickAccounts(Store store) async {
    final all = {for (final a in store.accounts) a.id};
    final chosen = store.balanceAccounts.isEmpty ? {...all} : {...store.balanceAccounts};
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (context, set) => SafeArea(
          child: ListView(shrinkWrap: true, children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('Total balance filter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
            for (final a in store.accounts)
              CheckboxListTile(
                secondary: IconTile(iconOfAccount(a), colorOfAccount(a), size: 28),
                title: Text(a.name),
                value: chosen.contains(a.id),
                onChanged: (on) {
                  set(() => on! ? chosen.add(a.id) : chosen.remove(a.id));
                  store.saveHome(accounts: chosen.length == all.length ? {} : {...chosen});
                },
              ),
          ]),
        ),
      ),
    );
  }

  Widget _balance(Store store, List<Txn> txns) {
    final today = dateOnly(DateTime.now());
    final accounts = store.accounts.where((a) => store.balanceAccounts.isEmpty || store.balanceAccounts.contains(a.id)).toList();
    final span = _span(_balanceRange, txns, _balanceOffset);
    final last = span.last.isAfter(today) ? today : span.last;
    final monthly = _balanceRange == Range.year || _balanceRange == Range.all;
    final series = balanceSeries(accounts, txns, span.start, last, monthly: monthly);
    final change = totalBalance(accounts, txns, upTo: span.last) - totalBalance(accounts, txns, upTo: addDays(span.start, -1));
    final stepping = _balanceRange != Range.all;
    return SectionCard(title: 'Total balance', trailing: IconButton(tooltip: 'Filter', onPressed: () => _pickAccounts(store), icon: const Icon(Icons.filter_list_rounded)), children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(money(totalBalance(accounts, txns)), style: const TextStyle(fontSize: 22)),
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
        IconButton(tooltip: 'Previous period', onPressed: stepping ? () => setState(() => _balanceOffset--) : null, icon: const Icon(Icons.chevron_left_rounded)),
        IconButton(tooltip: 'Next period', onPressed: stepping && _balanceOffset < 0 ? () => setState(() => _balanceOffset++) : null, icon: const Icon(Icons.chevron_right_rounded)),
      ]),
      const SizedBox(height: 8),
      TrendChart(
        height: 124,
        series: [([for (final p in series) p.$2], chartColor)],
        negative: expenseColor(context),
        labels: axisDates([for (final p in series) p.$1], months: monthly),
        pointLabel: (i) => '${dayText(series[i].$1)}  ${money(series[i].$2)}',
      ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final (range, name) in const [(Range.week, 'Week'), (Range.month, 'Month'), (Range.year, 'Year'), (Range.all, 'All')])
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _balanceRange = range;
              _balanceOffset = 0;
            }),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 48),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: _balanceRange == range ? Theme.of(context).colorScheme.secondaryContainer : null, borderRadius: BorderRadius.circular(12)),
                  child: Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ),
          ),
      ]),
    ]);
  }

  Widget _accounts(Store store, List<Txn> txns) => SectionCard(title: 'Accounts', trailing: IconButton(tooltip: 'Accounts', onPressed: () => _open(const AccountsScreen()), icon: const Icon(Icons.chevron_right_rounded)), children: [
        LayoutBuilder(
          builder: (context, box) => Wrap(children: [
            for (final a in store.accounts)
              SizedBox(
                width: box.maxWidth / 2,
                height: 44,
                child: InkWell(
                  onTap: () {
                    txFilter.value = TxFilter(accounts: {a.id});
                    shellTab.value = 3;
                  },
                  child: Row(children: [
                    IconTile(iconOfAccount(a), colorOfAccount(a), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        Text(money(balanceOf(a, txns)), maxLines: 1, style: const TextStyle(fontSize: 15)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ]);

  Widget _cashFlow(List<Txn> txns) {
    final span = _span(_cashRange, txns);
    var income = 0, expense = 0;
    for (final t in txns) {
      if (t.kind == TxnKind.transfer || !span.contains(t.date)) continue;
      t.kind == TxnKind.income ? income += t.amount : expense += t.amount;
    }
    return CashFlowCard(subtitle: span.label, income: income, expense: expense, trailing: PeriodMenu(onPick: (r) => setState(() => _cashRange = r)), onTap: () => shellTab.value = 3);
  }

  Widget _categories(List<Txn> txns) {
    final span = _span(_categoryRange, txns);
    final kind = _categoryIncome ? TxnKind.income : TxnKind.expense;
    final inSpan = txns.where((t) => span.contains(t.date)).toList();
    final totals = byCategory(inSpan, kind);
    final color = _categoryIncome ? incomeColor(context) : expenseColor(context);
    return SectionCard(title: 'Categories', subtitle: span.label, trailing: PeriodMenu(onPick: (r) => setState(() => _categoryRange = r)), children: [
      const SizedBox(height: 8),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () => setState(() => _categoryIncome = !_categoryIncome),
          child: Donut(
            parts: [for (final e in totals.entries) (e.value, categoryNamed(kind, e.key).color)],
            center: Text(_categoryIncome ? 'Income' : 'Expense', style: TextStyle(fontSize: 12, color: color)),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (final e in totals.entries.take(5))
              InkWell(
                onTap: () => showCategorySheet(context, categoryNamed(kind, e.key), kind, inSpan, span.label),
                child: SizedBox(
                  height: 24,
                  child: Row(children: [
                    IconTile(categoryNamed(kind, e.key).icon, categoryNamed(kind, e.key).color, size: 16, round: true),
                    const SizedBox(width: 7),
                    Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                    Text(money(e.value), style: TextStyle(fontSize: 12, color: color)),
                  ]),
                ),
              ),
          ]),
        ),
      ]),
    ]);
  }

  Widget _budgets(Store store, List<Txn> txns) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final today = dateOnly(DateTime.now());
    return SectionCard(title: 'Budgets', trailing: IconButton(tooltip: 'Budgets', onPressed: () => _open(const BudgetsScreen()), icon: const Icon(Icons.chevron_right_rounded)), children: [
      if (store.budgets.isEmpty)
        InkWell(
          onTap: () => _open(const BudgetsScreen()),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [const Text('No budgets yet', style: TextStyle(fontSize: 12)), Text('Tap to create one', style: TextStyle(fontSize: 12, color: muted))]),
          ),
        ),
      for (final b in store.budgets)
        () {
          final spent = budgetSpent(b, txns, today), left = b.limit - spent;
          final percent = b.limit > 0 ? spent * 100 ~/ b.limit : 0;
          return InkWell(
            onTap: () => _open(const BudgetsScreen()),
            child: SizedBox(
              height: 60,
              child: Row(children: [
                SizedBox(
                  width: 38,
                  height: 48,
                  child: Stack(alignment: Alignment.topCenter, children: [
                    SizedBox.square(dimension: 38, child: CustomPaint(painter: _Ring(percent), child: Center(child: IconTile(appIcons[b.icon], appColors[b.color], size: 29, round: true)))),
                    Align(alignment: Alignment.bottomCenter, child: Text('${math.min(percent, 100)}%', style: const TextStyle(fontSize: 10))),
                  ]),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                    Text('${money(spent)} of ${money(b.limit)}', style: TextStyle(fontSize: 12, color: muted)),
                  ]),
                ),
                Text(money(left), style: TextStyle(fontSize: 16, color: left > 0 ? incomeColor(context) : (left < 0 ? expenseColor(context) : null))),
              ]),
            ),
          );
        }(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    Widget card(String id) => switch (id) {
          'balance' => _balance(store, txns),
          'accounts' => _accounts(store, txns),
          'cashFlow' => _cashFlow(txns),
          'categories' => _categories(txns),
          _ => _budgets(store, txns),
        };
    final shown = store.homeOrder.where((id) => !store.homeHidden.contains(id)).toList();
    return Column(children: [
      TabBarTitle('Home', action: IconButton(tooltip: 'Settings', onPressed: () => _open(const SettingsScreen()), icon: const Icon(Icons.settings_rounded))),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final id in shown) Padding(padding: const EdgeInsets.only(bottom: 8), child: card(id)),
          TextButton(
            onPressed: () => _open(const _EditCards()),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant, padding: const EdgeInsets.all(20)),
            child: const Text('Edit cards'),
          ),
        ]),
      ),
    ]);
  }
}

class _Ring extends CustomPainter {
  _Ring(this.percent);
  final int percent;
  @override
  void paint(Canvas canvas, Size size) {
    if (percent <= 0) return;
    canvas.drawArc(
        Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
        math.pi * 140 / 180,
        math.pi * 260 / 180 * math.min(percent, 100) / 100,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3
          ..color = budgetColor(percent));
  }

  @override
  bool shouldRepaint(_Ring old) => old.percent != percent;
}

class _EditCards extends StatelessWidget {
  const _EditCards();
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit cards')),
      body: ReorderableListView(
        onReorderItem: (from, to) {
          final order = [...store.homeOrder];
          order.insert(to, order.removeAt(from));
          store.saveHome(order: order);
        },
        children: [
          for (final id in store.homeOrder)
            SwitchListTile(
              key: ValueKey(id),
              title: Text(_cardNames[id]!),
              value: !store.homeHidden.contains(id),
              onChanged: (on) => store.saveHome(hidden: on ? ({...store.homeHidden}..remove(id)) : {...store.homeHidden, id}),
            ),
        ],
      ),
    );
  }
}
