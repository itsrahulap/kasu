import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';

const _periods = {Period.day: 'Day', Period.week: 'Week', Period.month: 'Month', Period.year: 'Year', Period.once: 'One time'};

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final budgets = store.budgets;
    final txns = store.txns;
    final today = DateTime.now();
    final spent = [for (final b in budgets) budgetSpent(b, txns, today)];
    void edit([Budget? b]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _BudgetForm(b)));
    return Scaffold(
      appBar: AppBar(title: const Text('Budgets'), actions: [IconButton(tooltip: 'Create new budget', onPressed: edit, icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (budgets.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No budgets yet. Tap + to create one.', textAlign: TextAlign.center)),
        if (budgets.isNotEmpty) _BudgetCard('Total', Icons.track_changes, appColors[5], spent.fold(0, (s, v) => s + v), budgets.fold(0, (s, b) => s + b.limit)),
        for (var i = 0; i < budgets.length; i++)
          _BudgetCard(budgets[i].name, appIcons[budgets[i].icon], appColors[budgets[i].color], spent[i], budgets[i].limit, onTap: () => edit(budgets[i])),
      ]),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard(this.name, this.icon, this.color, this.spent, this.limit, {this.onTap});
  final String name;
  final IconData icon;
  final Color color;
  final int spent, limit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final left = limit - spent;
    final tone = left < 0 ? expenseColor(context) : incomeColor(context);
    final used = limit == 0 ? 0.0 : spent / limit;
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: MergeSemantics(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconTile(icon, color, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(children: [
                  Row(children: [
                    Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15))),
                    Text(money(left), style: TextStyle(fontSize: 15, color: tone)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: LinearProgressIndicator(value: used.clamp(0, 1).toDouble(), color: tone, minHeight: 8, borderRadius: BorderRadius.circular(4))),
                    SizedBox(width: 44, child: Text('${(used * 100).round()}%', textAlign: TextAlign.end, style: muted)),
                  ]),
                  const SizedBox(height: 4),
                  Text('${money(spent)} of ${money(limit)}', style: muted),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _BudgetForm extends StatefulWidget {
  const _BudgetForm(this.budget);
  final Budget? budget;
  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.budget?.name);
  late final _limit = TextEditingController(text: widget.budget == null ? '' : '${widget.budget!.limit / 100}'.replaceFirst(RegExp(r'\.0$'), ''));
  late final _every = TextEditingController(text: '${widget.budget?.every ?? 1}');
  late var _icon = widget.budget?.icon ?? 18;
  late var _color = widget.budget?.color ?? 0;
  late var _period = widget.budget?.period ?? Period.month;
  late var _start = widget.budget?.start ?? DateTime(DateTime.now().year, DateTime.now().month);
  late final _accounts = {...?widget.budget?.accounts};
  late final _categories = {...?widget.budget?.categories};

  @override
  void dispose() {
    for (final c in [_name, _limit, _every]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await StoreScope.of(context).saveBudget(Budget(
      id: widget.budget?.id,
      end: widget.budget?.end,
      name: _name.text.trim(),
      limit: parseMoney(_limit.text)!,
      icon: _icon,
      color: _color,
      period: _period,
      every: _period == Period.once ? 1 : int.parse(_every.text),
      start: _start,
      accounts: _accounts,
      categories: _categories,
    ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    Navigator.pop(context);
    await store.deleteBudget(widget.budget!.id);
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(context: context, initialDate: _start, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (picked != null) setState(() => _start = picked);
  }

  Widget _heading(String title, String all, bool isAll) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (isAll) Text(all, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      );

  Widget _check(Set<String> set, String key, String label, IconData icon, Color color, {bool child = false, bool round = false}) => CheckboxListTile(
        contentPadding: EdgeInsets.only(left: child ? 40 : 0),
        secondary: IconTile(icon, color, size: child ? 28 : 36, round: round),
        title: Text(label),
        value: set.contains(key),
        onChanged: (on) => setState(() => on! ? set.add(key) : set.remove(key)),
      );

  @override
  Widget build(BuildContext context) {
    final accounts = StoreScope.of(context).accounts;
    return Scaffold(
      appBar: AppBar(title: Text(widget.budget == null ? 'New budget' : 'Edit budget'), actions: [
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
        if (widget.budget != null) IconButton(tooltip: 'Delete budget', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
      ]),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            NameWithIcon(controller: _name, icon: _icon, color: _color, onIcon: (i, c) => setState(() {
                  _icon = i;
                  _color = c;
                })),
            const SizedBox(height: 12),
            TextFormField(
              controller: _limit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Limit', border: OutlineInputBorder()),
              validator: (v) => (parseMoney(v ?? '') ?? 0) <= 0 ? 'Enter a limit above zero' : null,
            ),
            const Divider(height: 32),
            _heading('Period', '', false),
            Wrap(spacing: 8, children: [
              for (final e in _periods.entries) ChoiceChip(label: Text(e.value), selected: _period == e.key, showCheckmark: false, onSelected: (_) => setState(() => _period = e.key)),
            ]),
            if (_period != Period.once) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Text('Repeat interval'),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    controller: _every,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 || int.parse(v!) > 999 ? '1–999' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Text(_periods[_period]!),
              ]),
            ],
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event),
              title: const Text('Start date'),
              subtitle: Text('${shortDate(_start)} ${_start.year}'),
              onTap: _pickStart,
            ),
            const Divider(height: 32),
            _heading('Budget accounts', 'All accounts', _accounts.isEmpty),
            for (final a in accounts) _check(_accounts, a.id, a.name, iconOfAccount(a), colorOfAccount(a)),
            const Divider(height: 32),
            _heading('Budget categories', 'All expenses', _categories.isEmpty),
            for (final c in expenseCategories) ...[
              _check(_categories, c.name, c.name, c.icon, c.color, round: true),
              for (final s in c.subs) _check(_categories, '${c.name}/$s', s, c.iconFor(s), c.colorFor(s), child: true, round: true),
            ],
          ]),
        ),
      ),
    );
  }
}
