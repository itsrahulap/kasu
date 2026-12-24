import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';

final _billColor = appColors[4];
const _repeats = {0: 'Once', 1: 'Monthly', 3: 'Quarterly', 12: 'Yearly'};

void _edit(BuildContext context, [Bill? bill, bool subscription = false]) =>
    Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => BillEditScreen(bill: bill, subscription: subscription)));

Future<void> _markPaid(BuildContext context, Store store, Bill bill) async {
  var text = (bill.amount / 100).toStringAsFixed(2);
  String? error;
  final amount = await showDialog<int>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setState) => AlertDialog(
        title: Text(bill.name),
        content: TextFormField(
          initialValue: text,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Amount paid from ${store.account(bill.accountId)?.label ?? ''}', prefixText: '₹', errorText: error),
          onChanged: (v) => text = v,
        ),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.pop(dialog);
                _edit(context, bill);
              },
              child: const Text('Edit bill')),
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = parseMoney(text);
              if (value == null || value == 0) {
                setState(() => error = 'Enter a valid amount');
              } else {
                Navigator.pop(dialog, value);
              }
            },
            child: const Text('Mark paid'),
          ),
        ],
      ),
    ),
  );
  if (amount == null || !context.mounted) return;
  await trySave(context, () => store.payBill(bill, amount: amount));
}

typedef _Due = ({String name, int amount, DateTime due, IconData icon, String note, VoidCallback onTap});

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});
  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Bills'), actions: [IconButton(tooltip: 'Add bill', onPressed: () => _edit(context, null, _tab == 2), icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Upcoming')),
            ButtonSegment(value: 1, label: Text('Paid')),
            ButtonSegment(value: 2, label: Text('Subscriptions', overflow: TextOverflow.ellipsis)),
          ],
          selected: {_tab},
          onSelectionChanged: (v) => setState(() => _tab = v.first),
        ),
        const SizedBox(height: 8),
        ...switch (_tab) { 0 => _upcoming(store), 1 => _paid(store), _ => _subscriptions(store) },
      ]),
    );
  }

  TextStyle get _muted => TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);

  List<Widget> _upcoming(Store store) {
    final today = dateOnly(DateTime.now());
    final txns = store.txns;
    final items = <_Due>[
      for (final b in store.bills)
        if (b.paidOn == null && !(b.subscription && store.account(b.accountId)?.type == AccountType.card))
          (
            name: b.name,
            amount: b.amount,
            due: b.due,
            icon: Icons.receipt_long_outlined,
            note: b.autopay ? 'autopay' : _repeats[b.everyMonths] ?? 'every ${b.everyMonths} months',
            onTap: () => _markPaid(context, store, b),
          ),
    ];
    for (final card in store.accountsOf(AccountType.card)) {
      final status = cardStatus(card, txns, today);
      if (status.billed <= 0) continue;
      items.add((
        name: '${card.label} card',
        amount: status.billed,
        due: status.dueDate,
        icon: Icons.credit_card,
        note: 'from statement',
        onTap: () {
          final banks = store.accountsOf(AccountType.bank);
          if (banks.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a bank account first')));
            return;
          }
          showAddTxn(context, kind: TxnKind.transfer, accountId: banks.first.id, toAccountId: card.id, amount: status.billed);
        },
      ));
    }
    items.sort((a, b) => a.due.compareTo(b.due));
    final horizon = DateTime(today.year, today.month, today.day + 30);
    final overdue = items.where((i) => i.due.isBefore(today)).toList();
    final coming = items.where((i) => !i.due.isBefore(today)).toList();
    final soon = items.where((i) => !i.due.isAfter(horizon)).toList();

    Widget row(_Due i, bool late) => ItemRow(
          icon: i.icon,
          color: _billColor,
          title: i.name,
          subtitle: late ? 'Was due ${shortDate(i.due)}' : '${shortDate(i.due)} · ${i.note}',
          amount: money(i.amount),
          amountColor: late ? expenseColor(context) : null,
          extra: late ? 'Mark paid' : null,
          onTap: i.onTap,
        );

    return [
      SectionCard(children: [
        Text('To pay in the next 30 days', style: _muted),
        Text(money(soon.fold(0, (s, i) => s + i.amount)), style: const TextStyle(fontSize: 28)),
        Text('${soon.length} bills · ${overdue.length} overdue', style: _muted),
      ]),
      if (overdue.isNotEmpty) ...[
        const SizedBox(height: 8),
        SectionCard(title: 'Overdue', children: [for (final i in overdue) row(i, true)]),
      ],
      const SizedBox(height: 8),
      SectionCard(title: 'Coming up', children: [
        if (coming.isEmpty) Text('No bills coming up', style: _muted),
        for (final i in coming) row(i, false),
      ]),
    ];
  }

  List<Widget> _paid(Store store) {
    final paid = store.txns
        .where((t) => (t.kind == TxnKind.expense && t.category == 'Bills') || (t.kind == TxnKind.transfer && store.account(t.toAccountId)?.type == AccountType.card))
        .toList();
    final done = store.bills.where((b) => b.paidOn != null).toList();
    return [
      if (done.isNotEmpty) ...[
        SectionCard(title: 'One-time bills', children: [
          for (final b in done)
            ItemRow(
              icon: Icons.task_alt_rounded,
              color: _billColor,
              title: b.name,
              subtitle: ['Paid ${shortDate(b.paidOn!)}', store.account(b.accountId)?.label].nonNulls.join(' · '),
              onTap: () => _edit(context, b),
            ),
        ]),
        const SizedBox(height: 8),
      ],
      SectionCard(children: [
        if (paid.isEmpty) Text('Nothing paid yet', style: _muted),
        for (final t in paid)
          ItemRow(
            icon: t.kind == TxnKind.transfer ? Icons.credit_card : Icons.receipt_long_outlined,
            color: _billColor,
            title: t.kind == TxnKind.transfer ? '${store.account(t.toAccountId)?.label} card' : (t.note.isNotEmpty ? t.note : t.sub.isNotEmpty ? t.sub : 'Bill'),
            subtitle: [shortDate(t.date), store.account(t.accountId)?.label].nonNulls.join(' · '),
            amount: money(t.amount),
            onTap: () => showAddTxn(context, edit: t),
          ),
      ]),
    ];
  }

  List<Widget> _subscriptions(Store store) {
    final today = dateOnly(DateTime.now());
    final subs = store.bills.where((b) => b.subscription && b.paidOn == null).toList();
    final yearly = subs.where((b) => b.everyMonths > 0).fold(0, (s, b) => s + b.amount * 12 ~/ b.everyMonths);
    return [
      SectionCard(children: [
        Text('Subscriptions cost', style: _muted),
        Text('${money((yearly / 12).round())} a month', style: const TextStyle(fontSize: 28)),
        Text('${money(yearly)} a year', style: _muted),
      ]),
      const SizedBox(height: 8),
      SectionCard(title: 'Next renewals', children: [
        if (subs.isEmpty) Text('No subscriptions yet', style: _muted),
        for (final b in subs)
          ItemRow(
            icon: Icons.play_circle_outline,
            color: _billColor,
            title: b.name,
            subtitle: [shortDate(b.due), store.account(b.accountId)?.label].nonNulls.join(' · '),
            amount: money(b.amount),
            extra: b.due.isAfter(today) ? _repeats[b.everyMonths] : 'Mark paid',
            onTap: () => b.due.isAfter(today) ? _edit(context, b) : _markPaid(context, store, b),
          ),
      ]),
    ];
  }
}

class BillEditScreen extends StatefulWidget {
  const BillEditScreen({super.key, this.bill, this.subscription = false});
  final Bill? bill;
  final bool subscription;
  @override
  State<BillEditScreen> createState() => _BillEditScreenState();
}

class _BillEditScreenState extends State<BillEditScreen> {
  final _form = GlobalKey<FormState>();
  late var _name = widget.bill?.name ?? '';
  late var _amount = widget.bill == null ? '' : (widget.bill!.amount / 100).toStringAsFixed(2);
  late var _due = widget.bill?.due ?? dateOnly(DateTime.now());
  late var _every = widget.bill?.everyMonths ?? 1;
  late var _account = widget.bill?.accountId;
  late var _autopay = widget.bill?.autopay ?? false;
  late var _subscription = widget.bill?.subscription ?? widget.subscription;
  var _saving = false;

  Future<void> _save(Store store) async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final old = widget.bill;
    final sameDue = old != null && old.due == _due;
    final anchor = sameDue ? old.anchorDay : _due.day;
    final due = sameDue && old.paidOn != null && _every > 0 ? nextDue(Bill(name: '', amount: 0, due: _due, everyMonths: _every, anchorDay: anchor, accountId: '')) : _due;
    _saving = await trySave(context, () => store.saveBill(Bill(
        id: old?.id, name: _name.trim(), amount: parseMoney(_amount)!, due: due, everyMonths: _every,
        anchorDay: anchor, accountId: _account!, autopay: _autopay, subscription: _subscription,
        paidOn: sameDue && _every == 0 ? old.paidOn : null)));
    if (_saving && mounted) Navigator.pop(context);
  }

  Future<void> _unpay(Store store) async {
    final b = widget.bill!;
    await store.saveBill(Bill(id: b.id, name: b.name, amount: b.amount, due: b.due, everyMonths: b.everyMonths, anchorDay: b.anchorDay, accountId: b.accountId, autopay: b.autopay, subscription: b.subscription));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete(Store store) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${widget.bill!.name}?'),
        content: const Text('Payments already recorded are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await store.deleteBill(widget.bill!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.bill == null ? 'New bill' : 'Edit bill'), actions: [
        if (widget.bill != null) IconButton(tooltip: 'Delete bill', onPressed: () => _delete(store), icon: const Icon(Icons.delete_outline)),
      ]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          TextFormField(
            initialValue: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name'),
            onChanged: (v) => _name = v,
            validator: (v) => v == null || v.trim().isEmpty ? 'Enter a name' : null,
          ),
          TextFormField(
            initialValue: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹'),
            onChanged: (v) => _amount = v,
            validator: (v) => (parseMoney(v ?? '') ?? 0) > 0 ? null : 'Enter a valid amount',
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Due date'),
            subtitle: Text('${shortDate(_due)} ${_due.year}'),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: _due, firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (picked != null && mounted) setState(() => _due = picked);
            },
          ),
          DropdownButtonFormField<int>(
            initialValue: _every,
            decoration: const InputDecoration(labelText: 'Repeats'),
            items: [for (final e in _repeats.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => _every = v!,
          ),
          DropdownButtonFormField<String>(
            initialValue: _account,
            decoration: const InputDecoration(labelText: 'Pay from'),
            items: [for (final a in store.accounts) DropdownMenuItem(value: a.id, child: Text(a.label))],
            onChanged: (v) => _account = v,
            validator: (v) => v == null ? 'Choose an account' : null,
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Autopay is on for this bill'), value: _autopay, onChanged: (v) => setState(() => _autopay = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('This is a subscription'), value: _subscription, onChanged: (v) => setState(() => _subscription = v)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => _save(store), child: const Text('Save bill')),
          if (widget.bill?.paidOn != null)
            TextButton(onPressed: () => _unpay(store), child: const Text('Mark unpaid (keeps the recorded payment)')),
        ]),
      ),
    );
  }
}
