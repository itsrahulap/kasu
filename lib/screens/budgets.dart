import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'budget_detail.dart';

const _periods = {Period.day: 'Day', Period.week: 'Week', Period.month: 'Month', Period.year: 'Year', Period.once: 'One time'};

Future<void> editBudget(BuildContext context, [Budget? b]) => Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => _BudgetForm(b)));

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    final today = DateTime.now();
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(actions: [IconButton(tooltip: 'Create new budget', onPressed: () => editBudget(context), icon: const Icon(Icons.add_rounded))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(8, 0, 8, 16), children: [
        const Padding(padding: EdgeInsets.fromLTRB(8, 24, 8, 24), child: Text('Budgets', style: TextStyle(fontSize: 28))),
        if (store.budgets.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No budgets yet. Tap + to create one.', textAlign: TextAlign.center)),
        for (final b in store.budgets)
          () {
            final spent = budgetSpent(b, txns, today), left = b.limit - spent;
            return Card(
              clipBehavior: Clip.antiAlias,
              margin: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BudgetDetailScreen(b.id))),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: MergeSemantics(
                    child: Row(children: [
                      IconTile(appIcons[b.icon], appColors[b.color], size: 42),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(children: [
                          Row(children: [
                            Expanded(child: Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16))),
                            Text(money(left), style: TextStyle(fontSize: 16, color: left < 0 ? expenseColor(context) : incomeColor(context))),
                          ]),
                          const SizedBox(height: 4),
                          BudgetBar(budgetPercent(spent, b.limit)),
                          const SizedBox(height: 4),
                          Text('${money(spent)} of ${money(b.limit)}', style: muted),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          }(),
      ]),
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
  late var _custom = _categories.isNotEmpty;
  late var _end = widget.budget?.end;
  var _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _limit, _every]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final error = _custom && _categories.isEmpty
        ? 'Choose at least one category'
        : _period == Period.once && _end != null && _end!.isBefore(_start)
            ? 'The end date is before the start date'
            : null;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (_saving) return;
    _saving = true;
    final store = StoreScope.of(context);
    _saving = await trySave(context, () => store.saveBudget(Budget(
      id: widget.budget?.id,
      end: _period == Period.once && _end != null && !_end!.isBefore(_start) ? _end : null,
      name: _name.text.trim(),
      limit: parseMoney(_limit.text)!,
      icon: _icon,
      color: _color,
      period: _period,
      every: _period == Period.once ? 1 : int.parse(_every.text),
      start: _start,
      accounts: _accounts,
      categories: _categories,
    )));
    if (_saving && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text('Delete ${widget.budget!.name}?'), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ]),
    );
    if (ok != true || !mounted) return;
    final store = StoreScope.of(context);
    Navigator.of(context).pop();
    Navigator.of(context).maybePop();
    await store.deleteBudget(widget.budget!.id);
  }

  Future<DateTime?> _pickDate(DateTime initial) => showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2000), lastDate: DateTime(2100));

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        child: Text(text, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _box(Widget child, [VoidCallback? onTap]) => Material(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: Container(height: 52, padding: const EdgeInsets.symmetric(horizontal: 16), child: child)),
      );

  Widget _dropdown<T>(T value, Map<T, String> options, ValueChanged<T> onPick) => _box(DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: [for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => onPick(v as T)),
        ),
      ));

  Widget _line(IconData icon, String text) => Row(children: [Icon(icon, size: 20), const SizedBox(width: 16), Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis))]);

  Future<void> _sheet(String title, List<Widget> Function(StateSetter set) rows) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheet) => StatefulBuilder(
          builder: (_, set) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
              Flexible(child: ListView(shrinkWrap: true, children: rows(set))),
              Padding(padding: const EdgeInsets.all(16), child: FilledButton(onPressed: () => Navigator.pop(sheet), child: const Text('Done'))),
            ]),
          ),
        ),
      );

  Future<void> _pickAccounts(List<Account> accounts) async {
    final all = {for (final a in accounts) a.id};
    final chosen = _accounts.isEmpty ? {...all} : {..._accounts};
    await _sheet('Budget accounts', (set) => [
          for (final a in accounts)
            CheckboxListTile(
              secondary: IconTile(iconOfAccount(a), colorOfAccount(a), size: 36),
              title: Text(a.label),
              value: chosen.contains(a.id),
              onChanged: (on) => set(() => on! ? chosen.add(a.id) : chosen.remove(a.id)),
            ),
        ]);
    if (!mounted) return;
    setState(() {
      _accounts.clear();
      if (chosen.length < all.length) _accounts.addAll(chosen);
    });
  }

  Set<String> _keysOf(Category c) => {for (final s in c.subs) '${c.name}/$s', '${c.name}/'};

  Future<void> _pickCategories() async {
    final open = <String>{};
    await _sheet('Budget categories', (set) => [
          for (final c in expenseCategories) ...[
            () {
              final whole = _categories.contains(c.name);
              final part = _categories.any((k) => k.startsWith('${c.name}/'));
              void toggle() => set(() {
                    _categories.removeWhere((k) => k == c.name || k.startsWith('${c.name}/'));
                    if (!whole) _categories.add(c.name);
                  });
              return ListTile(
                leading: IconTile(c.icon, c.color, size: 36, round: true),
                title: Text(c.name),
                onTap: toggle,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (c.subs.isNotEmpty)
                    IconButton(
                        tooltip: 'Subcategories of ${c.name}',
                        onPressed: () => set(() => open.contains(c.name) ? open.remove(c.name) : open.add(c.name)),
                        icon: Icon(open.contains(c.name) ? Icons.expand_less_rounded : Icons.expand_more_rounded)),
                  Checkbox(value: whole ? true : (part ? null : false), tristate: true, onChanged: (_) => toggle()),
                ]),
              );
            }(),
            if (open.contains(c.name))
              for (final sub in [...c.subs, ''])
                CheckboxListTile(
                  contentPadding: const EdgeInsets.only(left: 48, right: 24),
                  secondary: sub.isEmpty ? const Icon(Icons.close_rounded) : IconTile(c.iconFor(sub), c.colorFor(sub), size: 28, round: true),
                  title: Text(sub.isEmpty ? 'No subcategory' : sub),
                  value: _categories.contains(c.name) || _categories.contains('${c.name}/$sub'),
                  onChanged: (on) => set(() {
                    if (_categories.remove(c.name)) _categories.addAll(_keysOf(c));
                    on! ? _categories.add('${c.name}/$sub') : _categories.remove('${c.name}/$sub');
                    if (_categories.containsAll(_keysOf(c))) {
                      _categories.removeAll(_keysOf(c));
                      _categories.add(c.name);
                    }
                  }),
                ),
          ],
        ]);
    if (mounted) setState(() => _custom = _categories.isNotEmpty);
  }

  String get _chosen {
    final names = {for (final k in _categories) k.split('/').first};
    if (names.isEmpty) return 'Choose categories';
    if (names.length > 1) return '${names.length} selected';
    final subs = _categories.where((k) => k.contains('/') && !k.endsWith('/')).length;
    return subs == 0 ? names.single : '${names.single} ($subs)';
  }

  @override
  Widget build(BuildContext context) {
    final accounts = StoreScope.of(context).accounts;
    final picked = accounts.where((a) => _accounts.contains(a.id)).toList();
    return Scaffold(
      appBar: AppBar(leading: const CloseButton(), title: Text(widget.budget == null ? 'New budget' : 'Edit budget'), actions: [
        if (widget.budget != null) IconButton(tooltip: 'Delete budget', onPressed: _delete, icon: const Icon(Icons.delete_rounded)),
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check_rounded)),
      ]),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            NameWithIcon(what: 'Budget', controller: _name, icon: _icon, color: _color, onIcon: (i, c) => setState(() {
                  _icon = i;
                  _color = c;
                })),
            const SizedBox(height: 16),
            FractionallySizedBox(
              widthFactor: 0.6,
              alignment: Alignment.centerLeft,
              child: TextFormField(
                controller: _limit,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', border: OutlineInputBorder()),
                validator: (v) => (parseMoney(v ?? '') ?? 0) <= 0 ? 'Enter an amount above zero' : null,
              ),
            ),
            _label('Accounts'),
            _box(_line(Icons.done_all_rounded, picked.isEmpty ? 'All accounts' : (picked.length == 1 ? picked.single.name : '${picked.length} selected')), () => _pickAccounts(accounts)),
            _label('Categories'),
            _dropdown<bool>(_custom, const {false: 'All expenses', true: 'Custom'}, (v) {
              _custom = v;
              if (!v) _categories.clear();
            }),
            if (_custom) ...[const SizedBox(height: 8), _box(_line(Icons.checklist_rounded, _chosen), _pickCategories)],
            const Divider(height: 24),
            _label('Period'),
            Row(children: [
              if (_period != Period.once) ...[
                SizedBox(
                  width: 72,
                  child: TextFormField(
                    controller: _every,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(filled: true, fillColor: Theme.of(context).colorScheme.secondaryContainer, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 || int.parse(v!) > 999 ? '1–999' : null,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(child: _dropdown<Period>(_period, _periods, (v) => _period = v)),
            ]),
            _label('Start date'),
            _box(_line(Icons.event_rounded, dayText(_start)), () async {
              final d = await _pickDate(_start);
              if (d != null) setState(() => _start = d);
            }),
            if (_period == Period.once) ...[
              _label('End date'),
              _box(_line(Icons.event_rounded, _end == null ? 'No end date' : dayText(_end!)), () async {
                final d = await _pickDate(_end ?? _start);
                if (d != null) setState(() => _end = d);
              }),
            ],
          ]),
        ),
      ),
    );
  }
}
