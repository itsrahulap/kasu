import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';

void _edit(BuildContext context, [Recurring? rule]) {
  if (StoreScope.of(context).accounts.isEmpty) {
    newAccount(context);
    return;
  }
  Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => _RecurringForm(rule)));
}

String _interval(Recurring r) => r.every == 1 ? 'Every ${r.unit.name}' : 'Every ${r.every} ${r.unit.name}s';

String _fullDate(DateTime d) => '${shortDate(d)} ${d.year}';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    final today = dateOnly(DateTime.now());

    Widget card(Recurring r) {
      final next = r.next;
      final from = store.account(r.accountId);
      final to = store.account(r.toAccountId);
      final category = store.categoriesOf(r.kind).where((c) => c.name == r.category).firstOrNull;
      final transfer = r.kind == TxnKind.transfer;
      final late = next != null && next.isBefore(today);
      return SectionCard(onTap: () => _edit(context, r), children: [
        ItemRow(
          icon: transfer ? Icons.swap_horiz_rounded : category?.iconFor(r.sub) ?? Icons.event_repeat_rounded,
          color: transfer || category == null ? appColors[4] : category.colorFor(r.sub),
          title: r.note.isNotEmpty ? r.note : transfer ? 'Transfer' : r.category,
          subtitle: transfer ? '${from?.label} → ${to?.label}' : from?.label,
          amount: money(r.amount),
          amountColor: switch (r.kind) { TxnKind.income => incomeColor(context), TxnKind.expense => expenseColor(context), TxnKind.transfer => null },
        ),
        Text(
          next == null ? 'Ended' : '${late ? 'Was due' : 'Next'} ${_fullDate(next)} · ${_interval(r)}${r.autoConfirm ? ' · auto' : ''}',
          style: late ? muted.copyWith(color: expenseColor(context)) : muted,
        ),
        if (next != null)
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => trySave(context, () => store.skipRecurring(r)), child: const Text('Skip')),
            TextButton(onPressed: () => trySave(context, () => store.confirmRecurring(r)), child: const Text('Confirm')),
          ]),
      ]);
    }

    final rules = store.recurring;
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring payments'), actions: [IconButton(tooltip: 'Add recurring payment', onPressed: () => _edit(context), icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (rules.isEmpty) ...[
          Text('Nothing repeats yet. Add rent, a SIP, a salary or a regular transfer.', style: muted),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => _edit(context), child: const Text('Add recurring payment')),
        ],
        for (final r in rules) card(r),
      ]),
    );
  }
}

class _RecurringForm extends StatefulWidget {
  const _RecurringForm(this.rule);
  final Recurring? rule;
  @override
  State<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<_RecurringForm> {
  final _form = GlobalKey<FormState>();
  late final _old = widget.rule;
  late var _kind = _old?.kind ?? TxnKind.expense;
  late var _amount = _old == null ? '' : (_old.amount / 100).toStringAsFixed(2);
  late var _from = _old?.accountId;
  late var _to = _old?.toAccountId;
  late String? _category = _old?.category;
  late var _sub = _old?.sub ?? '';
  late var _note = _old?.note ?? '';
  late var _date = _old?.pending ?? dateOnly(DateTime.now());
  late var _every = '${_old?.every ?? 1}';
  late var _unit = _old?.unit ?? RepeatUnit.month;
  late var _ends = _old?.endsOn != null ? 1 : _old?.endsAfter != null ? 2 : 0;
  late var _endsOn = _old?.endsOn;
  late var _times = '${_old?.endsAfter ?? 12}';
  late var _auto = _old?.autoConfirm ?? false;
  var _saving = false;

  Future<void> _save(Store store) async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final old = _old;
    final every = int.parse(_every);
    final same = old != null && old.pending == _date && old.every == every && old.unit == _unit;
    final transfer = _kind == TxnKind.transfer;
    final category = transfer ? null : store.categoriesOf(_kind).where((c) => c.name == _category).firstOrNull;
    _saving = await trySave(context, () async {
      await store.saveRecurring(Recurring(
          id: old?.id,
          kind: _kind,
          amount: parseMoney(_amount)!,
          accountId: _from!,
          toAccountId: transfer ? _to : null,
          category: category?.name ?? 'Other',
          sub: category != null && category.subs.contains(_sub) ? _sub : '',
          note: _note.trim(),
          start: same ? old.start : _date,
          every: every,
          unit: _unit,
          endsOn: _ends == 1 ? _endsOn : null,
          endsAfter: _ends == 2 ? int.parse(_times) : null,
          autoConfirm: _auto,
          done: same ? old.done : 0));
      await store.runRecurring();
    });
    if (_saving && mounted) Navigator.pop(context);
  }

  Future<void> _delete(Store store) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this recurring payment?'),
        content: const Text('Transactions already recorded are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (await trySave(context, () => store.deleteRecurring(_old!.id)) && mounted) Navigator.pop(context);
  }

  Widget _day(String title, DateTime? value, ValueChanged<DateTime> onPick) => FormField<void>(
        validator: (_) => value == null ? 'Choose a date' : null,
        builder: (field) => ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: Text(field.errorText ?? (value == null ? 'Choose a date' : _fullDate(value))),
          trailing: const Icon(Icons.calendar_today_outlined),
          onTap: () async {
            final picked = await showDatePicker(context: context, initialDate: value ?? _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (picked != null && mounted) setState(() => onPick(picked));
          },
        ),
      );

  String? _count(String? v) => (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Enter 1 or more';

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final transfer = _kind == TxnKind.transfer;
    final categories = transfer ? const <Category>[] : store.categoriesOf(_kind);
    final category = categories.where((c) => c.name == _category).firstOrNull;
    List<DropdownMenuItem<String>> accounts() => [for (final a in store.accounts) DropdownMenuItem(value: a.id, child: Text(a.label))];

    return Scaffold(
      appBar: AppBar(title: Text(_old == null ? 'New recurring payment' : 'Edit recurring payment'), actions: [
        if (_old != null) IconButton(tooltip: 'Delete', onPressed: () => _delete(store), icon: const Icon(Icons.delete_outline)),
      ]),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SegmentedButton<TxnKind>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: TxnKind.income, label: Text('Income')),
                ButtonSegment(value: TxnKind.expense, label: Text('Expense')),
                ButtonSegment(value: TxnKind.transfer, label: Text('Transfer')),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() {
                _kind = v.first;
                _category = null;
                _sub = '';
              }),
            ),
            TextFormField(
              initialValue: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹'),
              onChanged: (v) => _amount = v,
              validator: (v) => (parseMoney(v ?? '') ?? 0) > 0 ? null : 'Enter a valid amount',
            ),
            DropdownButtonFormField<String>(
              initialValue: _from,
              decoration: InputDecoration(labelText: _kind == TxnKind.income ? 'To account' : 'From account'),
              items: accounts(),
              onChanged: (v) => _from = v,
              validator: (v) => v == null ? 'Choose an account' : null,
            ),
            if (transfer)
              DropdownButtonFormField<String>(
                initialValue: _to,
                decoration: const InputDecoration(labelText: 'To account'),
                items: accounts(),
                onChanged: (v) => _to = v,
                validator: (v) => v == null || v == _from ? 'Choose a different account' : null,
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey(_kind),
                initialValue: category?.name,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [for (final c in categories) DropdownMenuItem(value: c.name, child: Text(c.name))],
                onChanged: (v) => setState(() {
                  _category = v;
                  _sub = '';
                }),
                validator: (v) => v == null ? 'Choose a category' : null,
              ),
            if (category != null && category.subs.isNotEmpty)
              DropdownButtonFormField<String>(
                key: ValueKey('${_kind.name}/$_category'),
                initialValue: category.subs.contains(_sub) ? _sub : '',
                decoration: const InputDecoration(labelText: 'Subcategory'),
                items: [const DropdownMenuItem(value: '', child: Text('None')), for (final s in category.subs) DropdownMenuItem(value: s, child: Text(s))],
                onChanged: (v) => _sub = v!,
              ),
            TextFormField(
              initialValue: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
              onChanged: (v) => _note = v,
            ),
            _day(_old == null ? 'First date' : 'Next date', _date, (d) => _date = d),
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
              Expanded(
                child: TextFormField(
                  initialValue: _every,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Every'),
                  onChanged: (v) => _every = v,
                  validator: _count,
                ),
              ),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<RepeatUnit>(
                  initialValue: _unit,
                  decoration: const InputDecoration(labelText: 'Repeats by'),
                  items: const [
                    DropdownMenuItem(value: RepeatUnit.day, child: Text('Day')),
                    DropdownMenuItem(value: RepeatUnit.week, child: Text('Week')),
                    DropdownMenuItem(value: RepeatUnit.month, child: Text('Month')),
                    DropdownMenuItem(value: RepeatUnit.year, child: Text('Year')),
                  ],
                  onChanged: (v) => _unit = v!,
                ),
              ),
            ]),
            DropdownButtonFormField<int>(
              initialValue: _ends,
              decoration: const InputDecoration(labelText: 'Ends'),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Never')),
                DropdownMenuItem(value: 1, child: Text('On a date')),
                DropdownMenuItem(value: 2, child: Text('After a number of times')),
              ],
              onChanged: (v) => setState(() => _ends = v!),
            ),
            if (_ends == 1) _day('Last date', _endsOn, (d) => _endsOn = d),
            if (_ends == 2)
              TextFormField(
                initialValue: _times,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Number of times'),
                onChanged: (v) => _times = v,
                validator: _count,
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add automatically'),
              subtitle: const Text('Off: you tap Confirm each time'),
              value: _auto,
              onChanged: (v) => setState(() => _auto = v),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => _save(store), child: const Text('Save')),
          ]),
        ),
      ),
    );
  }
}
