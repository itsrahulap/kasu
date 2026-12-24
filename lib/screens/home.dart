import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'add_txn.dart';
import 'budget_detail.dart';
import 'budgets.dart';
import 'categories.dart';
import 'settings.dart';

const _cardNames = {'balance': 'Total balance', 'accounts': 'Accounts', 'cashFlow': 'Cash flow', 'categories': 'Categories', 'budgets': 'Budgets'};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

final _balancePeriod = PeriodState()..range = Range.all;
var _cashRange = Range.month;
var _categoryRange = Range.month;
var _categoryIncome = false;

class _HomeScreenState extends State<HomeScreen> {
  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  Span _span(Range range, List<Txn> txns, [int offset = 0]) =>
      Span.of(range, offset, DateTime.now(), txns.isEmpty ? dateOnly(DateTime.now()) : dateOnly(txns.last.date));

  Future<void> _pickAccounts(Store store) async {
    final txns = store.txns;
    final chosen = {...store.balanceAccounts};
    Widget row(Widget icon, String title, String? balance, bool on, VoidCallback onTap) => CheckboxListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          secondary: icon,
          title: Text(title),
          subtitle: balance == null ? null : Text(balance),
          value: on,
          onChanged: (_) => onTap(),
        );
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (context, set) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text('Total balance filter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
            row(IconTile(Icons.done_all_rounded, expenseColor(context).withValues(alpha: 0.4), size: 40), 'All accounts', null, chosen.isEmpty, () => set(chosen.clear)),
            const Divider(height: 1),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final a in store.accounts)
                  row(IconTile(iconOfAccount(a), colorOfAccount(a), size: 40), a.numbered, money(balanceNow(a, txns)), chosen.contains(a.id),
                      () => set(() => chosen.contains(a.id) ? chosen.remove(a.id) : chosen.add(a.id))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: FilledButton(
                style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size.fromHeight(44))),
                onPressed: () => Navigator.pop(context, chosen.length == store.accounts.length ? <String>{} : chosen),
                child: const Text('Done'),
              ),
            ),
          ]),
        ),
      ),
    );
    if (picked != null) await store.saveHome(accounts: picked);
  }

  Widget _balance(Store store) => SectionCard(
        title: 'Total balance',
        trailing: IconButton(tooltip: 'Filter', onPressed: () => _pickAccounts(store), icon: const Icon(Icons.filter_list_rounded)),
        children: [BalanceHistory(accounts: store.accounts.where((a) => store.balanceAccounts.isEmpty || store.balanceAccounts.contains(a.id)).toList(), period: _balancePeriod)],
      );

  Widget _accounts(Store store, List<Txn> txns) => SectionCard(title: 'Accounts', trailing: IconButton(tooltip: 'Accounts', onPressed: () => _open(const AccountsScreen()), icon: const Icon(Icons.chevron_right_rounded)), children: [
        LayoutBuilder(
          builder: (context, box) => Wrap(children: [
            for (final a in store.accounts)
              SizedBox(
                width: box.maxWidth / 2,
                height: scaled(context, 44),
                child: InkWell(
                  onTap: () => showAccountSheet(context, a.id),
                  child: Row(children: [
                    IconTile(iconOfAccount(a), colorOfAccount(a), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(a.numbered, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                          if (a.type == AccountType.card) _billBadge(a, txns),
                        ]),
                        Text(money(balanceNow(a, txns)), maxLines: 1, style: const TextStyle(fontSize: 15)),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ]);

  Widget _billBadge(Account card, List<Txn> txns) {
    final today = dateOnly(DateTime.now());
    final status = cardStatus(card, txns, today);
    if (status.billed <= 0) return const SizedBox.shrink();
    final color = status.dueDate.difference(today).inDays <= 3 ? expenseColor(context) : const Color(0xFFF59E0B);
    return Padding(
      padding: const EdgeInsets.only(left: 6, right: 4),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.receipt_long_rounded, size: 13, color: color, semanticLabel: 'Bill due'),
        const SizedBox(width: 2),
        Text(shortDate(status.dueDate), style: TextStyle(fontSize: 11, color: color)),
      ]),
    );
  }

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
            onTap: () => _open(BudgetDetailScreen(b.id)),
            child: SizedBox(
              height: scaled(context, 60),
              child: Row(children: [
                SizedBox(
                  width: 38,
                  height: 48,
                  child: Stack(alignment: Alignment.topCenter, children: [
                    SizedBox.square(dimension: 38, child: Grow((t) => CustomPaint(painter: _Ring(percent, t), child: Center(child: IconTile(appIcons[b.icon], appColors[b.color], size: 29, round: true))))),
                    Align(alignment: Alignment.bottomCenter, child: Text('${math.min(percent, 100)}%', maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 10))),
                  ]),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                    Text('${money(spent)} of ${money(b.limit)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: muted)),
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
          'balance' => _balance(store),
          'accounts' => _accounts(store, txns),
          'cashFlow' => _cashFlow(txns),
          'categories' => _categories(txns),
          _ => _budgets(store, txns),
        };
    final shown = store.homeOrder.where((id) => !store.homeHidden.contains(id)).toList();
    final title = TabBarTitle('Home', action: IconButton(tooltip: 'Settings', onPressed: () => _open(const SettingsScreen()), icon: const Icon(Icons.settings_rounded)));
    if (txns.isEmpty && store.accounts.every((a) => a.opening == 0)) {
      const tall = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)));
      return Column(children: [
        title,
        Expanded(
          child: EmptyState(title: 'Welcome to Kasu', text: 'Track spending, cash, cards and bills.\nWorks offline. No account needed.', actions: [
            if (store.accounts.isEmpty)
              FilledButton.icon(style: tall, onPressed: () => newAccount(context), icon: const Icon(Icons.account_balance_wallet_rounded), label: const Text('Add your first account'))
            else ...[
              FilledButton.icon(style: tall, onPressed: () => showAddTxn(context), icon: const Icon(Icons.add_rounded), label: const Text('Add your first entry')),
              FilledButton.tonalIcon(style: tall, onPressed: () => _open(const AccountsScreen()), icon: const Icon(Icons.account_balance_wallet_rounded), label: const Text('Set up accounts and balances')),
            ],
            TextButton.icon(style: tall, onPressed: () => importFile(context, store), icon: const Icon(Icons.upload_file_rounded), label: const Text('Import data')),
          ]),
        ),
      ]);
    }
    return Column(children: [
      title,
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
  _Ring(this.percent, this.grow);
  final int percent;
  final double grow;
  @override
  void paint(Canvas canvas, Size size) {
    if (percent <= 0) return;
    canvas.drawArc(
        Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
        math.pi * 140 / 180,
        math.pi * 260 / 180 * math.min(percent, 100) / 100 * grow,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3
          ..color = budgetColor(percent));
  }

  @override
  bool shouldRepaint(_Ring old) => old.percent != percent || old.grow != grow;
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
