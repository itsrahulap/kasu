import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'bills.dart';
import 'budgets.dart';
import 'cards.dart';
import 'cash.dart';
import 'salary.dart';
import 'settings.dart';

enum _Period { week, month, year, all }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _period = _Period.month;
  var _offset = 0;

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  (DateTime, DateTime) _range(List<Txn> txns, DateTime today) {
    final (start, end) = switch (_period) {
      _Period.week => (
          DateTime(today.year, today.month, today.day - today.weekday + 1 + 7 * _offset),
          DateTime(today.year, today.month, today.day - today.weekday + 7 + 7 * _offset),
        ),
      _Period.month => (DateTime(today.year, today.month + _offset), DateTime(today.year, today.month + _offset + 1, 0)),
      _Period.year => (DateTime(today.year + _offset), DateTime(today.year + _offset, 12, 31)),
      _Period.all => (txns.isEmpty ? today : dateOnly(txns.last.date), today),
    };
    return (start, end.isAfter(today) ? today : end);
  }

  Widget _balanceCard(Store store, List<Txn> txns, DateTime today) {
    final (start, end) = _range(txns, today);
    final byMonth = _period == _Period.year || (_period == _Period.all && end.difference(start).inDays > 90);
    final dates = <DateTime>[];
    if (byMonth) {
      for (var m = DateTime(start.year, start.month); !m.isAfter(end); m = DateTime(m.year, m.month + 1)) {
        final last = DateTime(m.year, m.month + 1, 0);
        dates.add(last.isAfter(end) ? end : last);
      }
    } else {
      for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
        dates.add(d);
      }
    }
    final values = [for (final d in dates) totalBalance(store.accounts, txns, upTo: d)];
    final before = totalBalance(store.accounts, txns, upTo: DateTime(start.year, start.month, start.day - 1));
    final change = (values.isEmpty ? before : values.last) - before;
    String label(DateTime d) => byMonth ? '${monthNames[d.month - 1].substring(0, 3)} ${d.year % 100}' : shortDate(d);
    final labels = dates.length < 4 ? dates.map(label).toList() : [for (var i = 0; i < 4; i++) label(dates[(i * (dates.length - 1) / 3).round()])];
    final rangeLabel = switch (_period) {
      _Period.week => '${shortDate(start)} – ${shortDate(end)}',
      _Period.month => monthLabel(start),
      _Period.year => '${start.year}',
      _Period.all => 'All time',
    };

    return SectionCard(title: 'Total balance', children: [
      Text(money(values.isEmpty ? before : values.last), style: const TextStyle(fontSize: 30)),
      Row(children: [
        Text(change > 0 ? '+${money(change)}' : money(change), style: TextStyle(color: change < 0 ? expenseColor(context) : incomeColor(context))),
        const SizedBox(width: 8),
        Expanded(child: Text(rangeLabel, overflow: TextOverflow.ellipsis)),
        IconButton(tooltip: 'Previous period', onPressed: _period == _Period.all ? null : () => setState(() => _offset--), icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: 'Next period', onPressed: _period == _Period.all || _offset >= 0 ? null : () => setState(() => _offset++), icon: const Icon(Icons.chevron_right)),
      ]),
      TrendChart(series: [(values, Theme.of(context).colorScheme.primary)], labels: labels),
      const SizedBox(height: 8),
      SegmentedButton<_Period>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: _Period.week, label: Text('Week')),
          ButtonSegment(value: _Period.month, label: Text('Month')),
          ButtonSegment(value: _Period.year, label: Text('Year')),
          ButtonSegment(value: _Period.all, label: Text('All')),
        ],
        selected: {_period},
        onSelectionChanged: (s) => setState(() {
          _period = s.first;
          _offset = 0;
        }),
      ),
    ]);
  }

  Widget _accountsCard(Store store, List<Txn> txns) {
    final cards = store.accountsOf(AccountType.card);
    Widget tile(AccountType type, String name, int amount) => Row(children: [
          IconTile(accountIcon(type), accountColor(type), size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              Text(money(amount), maxLines: 1, style: TextStyle(color: amount < 0 ? expenseColor(context) : null)),
            ]),
          ),
        ]);
    return SectionCard(title: 'Accounts', onTap: () => _open(const AccountsScreen()), children: [
      LayoutBuilder(
        builder: (context, box) => Wrap(spacing: 12, runSpacing: 16, children: [
          for (final w in [
            for (final a in store.accounts.where((a) => a.type != AccountType.card)) tile(a.type, a.name, balanceOf(a, txns)),
            if (cards.isNotEmpty) tile(AccountType.card, 'Credit cards', totalBalance(cards, txns)),
          ])
            SizedBox(width: (box.maxWidth - 12) / 2, child: w),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    final now = DateTime.now();
    final today = dateOnly(now);
    final scheme = Theme.of(context).colorScheme;
    final month = inMonth(txns, now).toList();
    final income = sumOf(month, TxnKind.income), expense = sumOf(month, TxnKind.expense);
    final salary = sumOf(month.where((t) => t.salary), TxnKind.income);
    final cards = store.accountsOf(AccountType.card);

    final dues = <(String, DateTime, int)>[
      for (final b in store.bills)
        if (b.paidOn == null && !b.subscription) (b.name, b.due, b.amount),
      for (final c in cards)
        if (cardStatus(c, txns, today) case final s when s.billed > 0) (c.name, s.dueDate, s.billed),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final horizon = DateTime(today.year, today.month, today.day + 30);
    final billsTotal = dues.where((d) => !d.$2.isAfter(horizon)).fold(0, (s, d) => s + d.$3);

    String dueNote(DateTime due) {
      final days = DateTime.utc(due.year, due.month, due.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
      if (days < 0) return 'Overdue by ${-days} ${days == -1 ? 'day' : 'days'}';
      if (days == 0) return 'Due today';
      return 'Due in $days ${days == 1 ? 'day' : 'days'}';
    }

    Widget shortcut(IconData icon, String label, int amount, Widget screen) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _open(screen),
            child: Column(children: [
              IconTile(icon, Theme.of(context).colorScheme.primary, size: 42, round: true),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 13)),
              FittedBox(child: Text(money(amount), style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant))),
            ]),
          ),
        );

    final spent = byCategory(month);
    final budgets = store.budgets;
    final rows = <(String, IconData, Color, int, int)>[
      if (budgets.isNotEmpty)
        ('Total', Icons.track_changes, appColors[5], budgets.fold(0, (s, b) => s + budgetSpent(b, txns, today)), budgets.fold(0, (s, b) => s + b.limit)),
      for (final b in budgets) (b.name, appIcons[b.icon], appColors[b.color], budgetSpent(b, txns, today), b.limit),
    ];

    final sections = <Widget>[
      _balanceCard(store, txns, today),
      _accountsCard(store, txns),
      SectionCard(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          shortcut(Icons.payments_outlined, 'Cash', totalBalance(store.accountsOf(AccountType.cash), txns), const CashScreen()),
          shortcut(Icons.work_outline, 'Salary', salary, const SalaryScreen()),
          shortcut(Icons.credit_card, 'Cards', -totalBalance(cards, txns), const CardsScreen()),
          shortcut(Icons.receipt_long_outlined, 'Bills', billsTotal, const BillsScreen()),
        ]),
      ]),
      if (dues.isNotEmpty)
        SectionCard(title: 'Due soon', trailing: TextButton(onPressed: () => _open(const BillsScreen()), child: const Text('All bills')), children: [
          for (final (name, due, amount) in dues.take(2))
            ItemRow(
              icon: Icons.receipt_long_outlined,
              color: appColors[4],
              title: name,
              subtitle: dueNote(due),
              amount: money(amount),
              amountColor: due.isBefore(today) ? expenseColor(context) : null,
              onTap: () => _open(const BillsScreen()),
            ),
        ]),
      SectionCard(title: '${monthNames[now.month - 1]} salary', onTap: () => _open(const SalaryScreen()), children: [
        if (salary == 0)
          const Text('Not added yet')
        else ...[
          Text(money(salary), style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (expense / salary).clamp(0, 1).toDouble(), borderRadius: BorderRadius.circular(3)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('Spent ${money(expense)}', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant))),
            Text(salary >= expense ? '${money(salary - expense)} left' : '${money(expense - salary)} over', style: TextStyle(fontSize: 12, color: salary >= expense ? incomeColor(context) : expenseColor(context))),
          ]),
        ],
      ]),
      CashFlowCard(subtitle: monthLabel(now), income: income, expense: expense),
      SectionCard(title: 'Categories', subtitle: monthLabel(now), children: [
        if (spent.isEmpty)
          const Text('No spending this month')
        else
          Row(children: [
            Donut(
              parts: [for (final e in spent.entries) (e.value, categoryOf(e.key).color)],
              center: Text('Expense', style: TextStyle(fontSize: 13, color: expenseColor(context))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(children: [
                for (final e in spent.entries.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      IconTile(categoryOf(e.key).icon, categoryOf(e.key).color, size: 22, round: true),
                      const SizedBox(width: 8),
                      Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
                      Text(money(e.value), style: TextStyle(fontSize: 13, color: expenseColor(context))),
                    ]),
                  ),
              ]),
            ),
          ]),
      ]),
      SectionCard(title: 'Budgets', onTap: () => _open(const BudgetsScreen()), children: [
        if (rows.isEmpty) const Text('Set a spending limit'),
        for (final (name, icon, color, used, limit) in rows) _budgetRow(name, icon, color, used, limit),
      ]),
    ];

    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 88), children: [
      ScreenTitle('Home', action: IconButton(tooltip: 'Settings', onPressed: () => _open(const SettingsScreen()), icon: const Icon(Icons.settings))),
      for (final s in sections) Padding(padding: const EdgeInsets.only(bottom: 8), child: s),
    ]);
  }

  Widget _budgetRow(String name, IconData icon, Color color, int used, int limit) {
    final pct = limit > 0 ? used / limit : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Column(children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(child: CircularProgressIndicator(value: pct.clamp(0, 1).toDouble(), strokeWidth: 3.5, color: pct > 1 ? expenseColor(context) : (pct > 0.9 ? warnColor(context) : incomeColor(context)))),
              IconTile(icon, color, size: 32, round: true),
            ]),
          ),
          Text('${(pct * 100).round()}%', style: const TextStyle(fontSize: 11)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('${money(used)} of ${money(limit)}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
        ),
        Text(money(limit - used), style: TextStyle(color: used > limit ? expenseColor(context) : incomeColor(context))),
      ]),
    );
  }
}
