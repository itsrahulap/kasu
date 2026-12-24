import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'add_txn.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  var _month = DateTime(DateTime.now().year, DateTime.now().month);
  var _query = '';

  bool _matches(Store store, Txn t) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [t.note, t.category, t.sub, store.account(t.accountId)?.name ?? '', store.account(t.toAccountId)?.name ?? '', money(t.amount), '${t.amount / 100}']
        .any((s) => s.toLowerCase().contains(q));
  }

  void _step(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  String _signed(int v) => v > 0 ? '+${money(v)}' : money(v);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = inMonth(store.txns, _month).where((t) => _matches(store, t)).toList();
    final income = sumOf(list, TxnKind.income), expense = sumOf(list, TxnKind.expense);
    final days = <DateTime, List<Txn>>{};
    for (final t in list) {
      (days[dateOnly(t.date)] ??= []).add(t);
    }

    Widget total(String text, Color color) => Expanded(child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: color)));

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search for notes, categories', border: InputBorder.none),
        ),
      ),
      Row(children: [
        const SizedBox(width: 16),
        const Icon(Icons.calendar_today_outlined, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(monthLabel(_month), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
        IconButton(tooltip: 'Previous month', onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: 'Next month', onPressed: () => _step(1), icon: const Icon(Icons.chevron_right)),
      ]),
      Row(children: [
        total(money(income), incomeColor(context)),
        total(money(expense), expenseColor(context)),
        total('∑ ${_signed(income - expense)}', income >= expense ? incomeColor(context) : expenseColor(context)),
      ]),
      Expanded(
        child: list.isEmpty
            ? Center(child: Text(_query.trim().isEmpty ? 'No transactions in ${monthLabel(_month)}' : 'Nothing matches "${_query.trim()}"'))
            : ListView(padding: const EdgeInsets.only(bottom: 88), children: [
                for (final entry in days.entries) ...[
                  _dayHeader(entry.key, sumOf(entry.value, TxnKind.income) - sumOf(entry.value, TxnKind.expense)),
                  for (final t in entry.value) _row(store, t),
                  const Divider(),
                ],
              ]),
      ),
    ]);
  }

  Widget _dayHeader(DateTime day, int net) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(children: [
          SizedBox(width: 36, child: Text('${day.day}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(weekdayNames[day.weekday - 1], style: const TextStyle(fontSize: 13)),
              Text(monthLabel(day), style: const TextStyle(fontSize: 12)),
            ]),
          ),
          Text('∑ ${_signed(net)}', style: TextStyle(fontSize: 12, color: net < 0 ? expenseColor(context) : incomeColor(context))),
        ]),
      );

  Widget _row(Store store, Txn t) {
    final transfer = t.kind == TxnKind.transfer;
    final from = store.account(t.accountId), to = store.account(t.toAccountId);
    final category = categoryOf(t.category);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final lineColor = from == null ? muted : colorOfAccount(from);
    final title = transfer ? 'Transfer' : (t.sub.isEmpty ? t.category : '${t.category} • ${t.sub}');
    final accountLine = transfer ? '${from?.name ?? '?'} → ${to?.name ?? '?'}' : from?.name ?? '?';
    return InkWell(
      onTap: () => showAddTxn(context, edit: t),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          IconTile(transfer ? Icons.swap_horiz : category.iconFor(t.sub), transfer ? appColors[5] : category.colorFor(t.sub)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Row(children: [
                if (from != null) ...[Icon(iconOfAccount(from), size: 13, color: lineColor), const SizedBox(width: 4)],
                Flexible(child: Text(accountLine, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: lineColor))),
              ]),
              if (t.note.isNotEmpty) Text(t.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: muted)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(money(t.amount), style: TextStyle(color: transfer ? muted : (t.kind == TxnKind.income ? incomeColor(context) : expenseColor(context)))),
            Text(clock(t.date), style: TextStyle(fontSize: 11, color: muted)),
          ]),
        ]),
      ),
    );
  }
}
