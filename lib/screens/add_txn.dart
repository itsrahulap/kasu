import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';

double? evalExpr(String expr) {
  final tokens = RegExp(r'\d*\.?\d+\.?|[+\-×÷]').allMatches(expr).map((m) => m[0]!).toList();
  if (tokens.isNotEmpty && '+-×÷'.contains(tokens.last)) tokens.removeLast();
  if (tokens.isEmpty) return null;
  var total = 0.0, sign = 1.0;
  var term = double.tryParse(tokens.first);
  if (term == null) return null;
  for (var i = 1; i + 1 < tokens.length; i += 2) {
    final op = tokens[i];
    final n = double.tryParse(tokens[i + 1]);
    if (n == null) return null;
    if (op == '×') {
      term = term! * n;
    } else if (op == '÷') {
      term = term! / n;
    } else {
      total += sign * term!;
      sign = op == '-' ? -1 : 1;
      term = n;
    }
  }
  final result = total + sign * term!;
  return result.isFinite ? result : null;
}

Future<void> showAddTxn(BuildContext context, {Txn? edit, TxnKind kind = TxnKind.expense, String? accountId, String? toAccountId, int? amount, bool salary = false, String? category, DateTime? date}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddSheet(edit: edit, kind: kind, accountId: accountId, toAccountId: toAccountId, amount: amount, salary: salary, category: category, date: date),
    );

class _AddSheet extends StatefulWidget {
  const _AddSheet({this.edit, required this.kind, this.accountId, this.toAccountId, this.amount, required this.salary, this.category, this.date});
  final Txn? edit;
  final DateTime? date;
  final TxnKind kind;
  final String? accountId, toAccountId, category;
  final int? amount;
  final bool salary;
  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  late var _kind = widget.edit?.kind ?? (widget.salary ? TxnKind.income : widget.kind);
  late var _date = widget.edit?.date ?? widget.date ?? DateTime.now();
  late var _from = widget.edit?.accountId ?? widget.accountId;
  late var _to = widget.edit?.toAccountId ?? widget.toAccountId;
  late var _category = widget.edit?.category ?? (widget.salary ? 'Salary' : widget.category);
  late var _sub = widget.edit?.sub ?? '';
  late var _expr = _initial(widget.edit?.amount ?? widget.amount);
  late final _note = TextEditingController(text: widget.edit?.note);
  var _saving = false;
  String? _error;

  static String _initial(int? paise) {
    if (paise == null) return '';
    return paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _press(String k) => setState(() {
        _error = null;
        final current = _expr.split(RegExp(r'[+\-×÷]')).last;
        if (k == 'clear') {
          _expr = '';
        } else if (k == 'back') {
          if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
        } else if ('+-×÷'.contains(k)) {
          if (_expr.isEmpty) return;
          _expr = '+-×÷'.contains(_expr[_expr.length - 1]) ? _expr.substring(0, _expr.length - 1) + k : _expr + k;
        } else if (k == '.') {
          if (!current.contains('.')) _expr += current.isEmpty ? '0.' : '.';
        } else if (!RegExp(r'\.\d\d$').hasMatch(current) && current.length < 10) {
          _expr += k;
        }
      });

  Future<void> _save(List<Account> accounts) async {
    if (_saving) return;
    final value = evalExpr(_expr);
    final paise = value == null || value > 1e11 ? 0 : (value * 100).round();
    final from = _from;
    final transfer = _kind == TxnKind.transfer;
    final error = paise <= 0
        ? 'Enter an amount above zero'
        : from == null || !accounts.any((a) => a.id == from)
            ? 'Choose an account'
            : transfer && (_to == null || _to == from || !accounts.any((a) => a.id == _to))
                ? 'Choose a different account to transfer to'
                : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _saving = true;
    final category = transfer ? 'Other' : _category!;
    await StoreScope.of(context).saveTxn(Txn(
      id: widget.edit?.id,
      kind: _kind,
      amount: paise,
      date: _date,
      accountId: from!,
      toAccountId: transfer ? _to : null,
      category: category,
      sub: transfer ? '' : _sub,
      note: _note.text.trim(),
      salary: _kind == TxnKind.income && category == 'Salary',
    ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: const Text('Delete transaction?'), content: const Text('This cannot be undone.'), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ]),
    );
    if (ok != true || !mounted) return;
    await StoreScope.of(context).deleteTxn(widget.edit!.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d != null) setState(() => _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (time != null) setState(() => _date = DateTime(_date.year, _date.month, _date.day, time.hour, time.minute));
  }

  void _shift(int days) => setState(() => _date = DateTime(_date.year, _date.month, _date.day + days, _date.hour, _date.minute));

  Widget _chips(List<Widget> children) => SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Center(child: children[i]),
        ),
      );

  Widget _chip(String label, IconData icon, Color color, bool selected, VoidCallback onTap, [String? note]) {
    final scheme = Theme.of(context).colorScheme;
    final ink = selected ? Colors.white : scheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? color : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              IconTile(icon, selected ? Colors.white24 : color, size: 28),
              const SizedBox(width: 8),
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(color: ink, height: 1.1)),
                if (note != null) Text(note, style: TextStyle(fontSize: 11, color: ink, height: 1.1)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _accountChips(List<Account> accounts, List<Txn> txns, String? selected, ValueChanged<String> onPick) => _chips([
        for (final a in accounts) _chip(a.name, iconOfAccount(a), colorOfAccount(a), a.id == selected, () => setState(() => onPick(a.id)), money(balanceOf(a, txns))),
      ]);

  Widget _key(Widget child, String label, VoidCallback onTap, {int flex = 1, Color? color}) => Expanded(
        flex: flex,
        child: Semantics(
          button: true,
          label: label,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Material(
              color: color ?? Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: Center(child: child)),
            ),
          ),
        ),
      );

  Widget _keypad(List<Account> accounts) {
    final theme = Theme.of(context);
    Widget k(String key, [String? label]) => _key(Text(label ?? key, style: const TextStyle(fontSize: 24)), label ?? key, () => _press(key));
    Widget col(List<Widget> keys) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: keys));
    return Container(
      height: 240,
      padding: const EdgeInsets.all(8),
      color: theme.cardTheme.color,
      child: Row(children: [
        col([k('÷'), k('×'), k('-', '−'), k('+')]),
        col([k('7'), k('4'), k('1'), _key(const Icon(Icons.delete_outline), 'Clear', () => _press('clear'))]),
        col([k('8'), k('5'), k('2'), k('0')]),
        col([k('9'), k('6'), k('3'), k('.')]),
        col([
          _key(const Icon(Icons.backspace_outlined), 'Backspace', () => _press('back')),
          widget.edit == null ? const Spacer() : _key(Icon(Icons.delete_forever, color: expenseColor(context)), 'Delete transaction', _delete),
          _key(Icon(Icons.check, size: 30, color: theme.colorScheme.onPrimary), 'Save', () => _save(accounts), flex: 2, color: theme.colorScheme.primary),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final accounts = store.accounts;
    final txns = store.txns;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    _from ??= accounts.where((a) => a.type != AccountType.card).firstOrNull?.id ?? accounts.firstOrNull?.id;
    final categories = _kind == TxnKind.income ? incomeCategories : expenseCategories;
    if (!categories.any((c) => c.name == _category)) {
      _category = _kind == TxnKind.income ? 'Other' : categories.first.name;
      _sub = '';
    }
    final category = categories.firstWhere((c) => c.name == _category);
    final value = evalExpr(_expr);
    final isSum = RegExp(r'[+\-×÷]').hasMatch(_expr);
    final color = switch (_kind) { TxnKind.income => incomeColor(context), TxnKind.expense => expenseColor(context), TxnKind.transfer => Theme.of(context).colorScheme.onSurface };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<TxnKind>(
                    segments: const [
                      ButtonSegment(value: TxnKind.income, label: Text('Income')),
                      ButtonSegment(value: TxnKind.expense, label: Text('Expense')),
                      ButtonSegment(value: TxnKind.transfer, label: Text('Transfer')),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (s) => setState(() => _kind = s.first),
                  ),
                ),
              ),
              Row(children: [
                IconButton(tooltip: 'Previous day', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month_outlined, size: 20),
                    label: Text('${weekdayNames[_date.weekday - 1].substring(0, 3)}, ${shortDate(_date)}'),
                  ),
                ),
                FilledButton.tonalIcon(onPressed: _pickTime, icon: const Icon(Icons.schedule, size: 18), label: Text(clock(_date))),
                IconButton(tooltip: 'Next day', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
              ]),
              _accountChips(accounts, txns, _from, (id) => _from = id),
              if (_kind == TxnKind.transfer) ...[
                Text('To', style: TextStyle(color: muted)),
                _accountChips(accounts.where((a) => a.id != _from).toList(), txns, _to, (id) => _to = id),
              ],
              Text(
                _expr.isEmpty ? '₹0' : (isSum ? _expr.replaceAll('-', '−') : '₹$_expr'),
                style: TextStyle(fontSize: 34, color: color),
                maxLines: 1,
              ),
              if (isSum && value != null) Text('= ${money((value * 100).round())}', style: TextStyle(color: muted)),
              const Divider(indent: 48, endIndent: 48),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: TextField(
                  controller: _note,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Add note',
                    isDense: true,
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ),
              if (_kind != TxnKind.transfer) ...[
                _chips([
                  for (final c in categories)
                    _chip(c.name, c.icon, c.color, c.name == _category, () => setState(() {
                          _category = c.name;
                          _sub = '';
                        })),
                ]),
                if (category.subs.isNotEmpty) _chips([for (final s in category.subs) _chip(s, category.iconFor(s), category.colorFor(s), s == _sub, () => setState(() => _sub = s == _sub ? '' : s))]),
              ],
              if (_error != null) Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(color: expenseColor(context)))),
            ]),
          ),
        ),
        _keypad(accounts),
      ]),
    );
  }
}
