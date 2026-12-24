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

Future<void> showAddTxn(BuildContext context, {Txn? edit, TxnKind kind = TxnKind.expense, String? accountId, String? toAccountId, int? amount, bool salary = false, String? category, DateTime? date}) {
  if (StoreScope.of(context).accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add an account first')));
    return newAccount(context);
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => _AddSheet(edit: edit, kind: kind, accountId: accountId, toAccountId: toAccountId, amount: amount, salary: salary, category: category, date: date),
  );
}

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

  Widget _chip(String label, Widget leading, Color color, bool selected, VoidCallback onTap, {double height = 36, String? note, Color? ink}) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(note != null ? 12 : height / 2);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? color.withValues(alpha: 0.18) : scheme.secondaryContainer,
        shape: RoundedRectangleBorder(borderRadius: radius, side: selected ? BorderSide(color: color, width: 1.5) : BorderSide.none),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            height: height,
            padding: EdgeInsets.only(left: note != null ? 8 : 4, right: 14),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              leading,
              SizedBox(width: note != null ? 10 : 8),
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: height < 36 ? 12 : 14, fontWeight: note != null ? FontWeight.w500 : null, color: ink ?? scheme.onSurface)),
                if (note != null) Text(note, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _accountChips(List<Account> accounts, List<Txn> txns, String? selected, ValueChanged<String> onPick) => _ChipRow(
        height: 56,
        selected: accounts.indexWhere((a) => a.id == selected),
        children: [
          for (final a in accounts)
            _chip(a.label, IconTile(iconOfAccount(a), colorOfAccount(a), size: 28), colorOfAccount(a), a.id == selected, () => setState(() => onPick(a.id)),
                height: 48, note: money(balanceOf(a, txns))),
        ],
      );

  Widget _key(Widget child, String label, VoidCallback onTap, {int flex = 1}) => Expanded(
        flex: flex,
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: Center(child: child)),
        ),
      );

  Widget _keypad(List<Account> accounts) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget k(String key, [String? label]) => _key(Text(label ?? key, style: TextStyle(fontSize: 22, color: muted)), label ?? key, () => _press(key));
    Widget col(List<Widget> keys, [int flex = 10]) => Expanded(flex: flex, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: keys));
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      color: theme.cardTheme.color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(5, 5, 5, 5 + inset),
        child: SizedBox(
          height: 240,
          child: Row(children: [
            col([k('÷'), k('×'), k('-', '−'), k('+')], 9),
            col([
              k('7'),
              k('4'),
              k('1'),
              widget.edit == null
                  ? _key(Icon(Icons.delete_rounded, color: muted), 'Clear', () => _press('clear'))
                  : _key(Icon(Icons.delete_rounded, color: expenseColor(context)), 'Delete transaction', _delete),
            ]),
            col([k('8'), k('5'), k('2'), k('0')]),
            col([k('9'), k('6'), k('3'), k('.')]),
            col([
              _key(const Icon(Icons.backspace_rounded), 'Backspace', () => _press('back')),
              const Spacer(),
              _key(Icon(Icons.check_rounded, size: 30, color: muted), 'Save', () => _save(accounts), flex: 2),
            ], 9),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final accounts = store.accounts;
    final txns = store.txns;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final plain = TextButton.styleFrom(foregroundColor: scheme.onSurface, textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500));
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
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(spacing: 8, children: [
                  for (final (kind, label) in const [(TxnKind.income, 'Income'), (TxnKind.expense, 'Expense'), (TxnKind.transfer, 'Transfer')])
                    Expanded(
                      child: Semantics(
                        selected: kind == _kind,
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() => _kind = kind),
                          child: Container(
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: kind == _kind ? scheme.secondaryContainer : null, borderRadius: BorderRadius.circular(20)),
                            child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(children: [
                  IconButton(tooltip: 'Previous day', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(child: Center(child: TextButton.icon(style: plain, onPressed: _pickDate, icon: const Icon(Icons.calendar_today_rounded, size: 18), label: Text(dayText(_date))))),
                  Expanded(child: Center(child: TextButton.icon(style: plain, onPressed: _pickTime, icon: const Icon(Icons.schedule_rounded, size: 18), label: Text(clock(_date))))),
                  IconButton(tooltip: 'Next day', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
                ]),
              ),
              _accountChips(accounts, txns, _from, (id) => _from = id),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: _expr.isEmpty ? '0' : _expr.replaceAll('-', '−'), style: const TextStyle(fontSize: 32)),
                    const TextSpan(text: ' ₹', style: TextStyle(fontSize: 28)),
                  ]),
                  style: TextStyle(color: color),
                  maxLines: 1,
                ),
              ),
              if (isSum && value != null) Text('= ${money((value * 100).round())}', style: TextStyle(color: muted)),
              const Divider(height: 8, indent: 70, endIndent: 70),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextField(
                  controller: _note,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(hintText: 'Add note', hintStyle: TextStyle(color: muted), border: InputBorder.none, filled: false),
                ),
              ),
              if (_kind == TxnKind.transfer)
                _accountChips(accounts.where((a) => a.id != _from).toList(), txns, _to, (id) => _to = id)
              else ...[
                _ChipRow(
                  key: ValueKey(_kind),
                  height: 48,
                  selected: categories.indexWhere((c) => c.name == _category),
                  children: [
                    for (final c in categories)
                      _chip(c.name, IconTile(c.icon, c.color, size: 28, round: true), c.color, c.name == _category, () => setState(() {
                            if (c.name != _category) _sub = '';
                            _category = c.name;
                          })),
                  ],
                ),
                if (category.subs.isNotEmpty)
                  _ChipRow(
                    key: ValueKey('$_kind/$_category'),
                    height: 40,
                    selected: category.subs.indexOf(_sub),
                    children: [
                      for (final sub in category.subs)
                        _chip(sub, IconTile(category.iconFor(sub), category.colorFor(sub), size: 20, round: true), category.colorFor(sub), sub == _sub, () => setState(() => _sub = sub == _sub ? '' : sub),
                            height: 28, ink: sub == _sub ? null : muted),
                    ],
                  ),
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

class _ChipRow extends StatefulWidget {
  const _ChipRow({super.key, required this.height, required this.selected, required this.children});
  final double height;
  final int selected;
  final List<Widget> children;
  @override
  State<_ChipRow> createState() => _ChipRowState();
}

class _ChipRowState extends State<_ChipRow> {
  final _first = GlobalKey();
  late final _initial = widget.selected;

  @override
  void initState() {
    super.initState();
    if (_initial <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _first.currentContext;
      if (context != null) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(spacing: 6, children: [
            for (final (i, child) in widget.children.indexed) i == _initial ? KeyedSubtree(key: _first, child: child) : child,
          ]),
        ),
      );
}
