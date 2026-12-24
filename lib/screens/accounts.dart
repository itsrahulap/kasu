import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

IconData accountIcon(AccountType type) => switch (type) {
      AccountType.bank => Icons.account_balance,
      AccountType.cash => Icons.payments_outlined,
      AccountType.card => Icons.credit_card,
    };

Color accountColor(AccountType type) => switch (type) {
      AccountType.bank => const Color(0xFF4E6E66),
      AccountType.cash => const Color(0xFF3E9E78),
      AccountType.card => const Color(0xFF1F9D78),
    };

IconData iconOfAccount(Account a) => a.icon == null ? accountIcon(a.type) : appIcons[a.icon!];

Color colorOfAccount(Account a) => a.color == null ? accountColor(a.type) : appColors[a.color!];

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    void edit([Account? a]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _AccountForm(a)));
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts'), actions: [IconButton(tooltip: 'New account', onPressed: edit, icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
        for (final a in store.accounts)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: IconTile(iconOfAccount(a), colorOfAccount(a), size: 44),
            title: Text(a.name),
            subtitle: Text(money(balanceOf(a, txns)), style: TextStyle(color: balanceOf(a, txns) < 0 ? expenseColor : null)),
            onTap: () => edit(a),
          ),
      ]),
    );
  }
}

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.account);
  final Account? account;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _form = GlobalKey<FormState>();
  late var _type = widget.account?.type ?? AccountType.bank;
  late var _icon = widget.account?.icon ?? _defaultIcon(_type);
  late var _color = widget.account?.color ?? _defaultColor(_type);
  late var _customIcon = widget.account?.icon != null;
  late final _name = TextEditingController(text: widget.account?.name);
  final _balance = TextEditingController();
  late final _limit = TextEditingController(text: _plain(widget.account?.limit ?? 0));
  late final _statement = TextEditingController(text: '${widget.account?.statementDay ?? 1}');
  late final _due = TextEditingController(text: '${widget.account?.dueDay ?? 1}');
  late final _last4 = TextEditingController(text: widget.account?.last4);
  var _moved = 0;
  var _loaded = false;

  static int _defaultIcon(AccountType type) => appIcons.indexOf(accountIcon(type));
  static int _defaultColor(AccountType type) => switch (type) { AccountType.bank => 6, AccountType.cash => 7, AccountType.card => 1 };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = widget.account;
    if (_loaded || a == null) return;
    _loaded = true;
    final current = balanceOf(a, StoreScope.of(context).txns);
    _moved = current - a.opening;
    _balance.text = _plain(a.type == AccountType.card ? -current : current);
  }

  @override
  void dispose() {
    for (final c in [_name, _balance, _limit, _statement, _due, _last4]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _plain(int paise) => paise % 100 == 0 ? '${paise ~/ 100}' : (paise / 100).toStringAsFixed(2);

  static int? _signed(String text) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    final negative = t.startsWith('-') || t.startsWith('−');
    final value = parseMoney(negative ? t.substring(1) : t);
    return value == null ? null : (negative ? -value : value);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final card = _type == AccountType.card;
    final entered = _signed(_balance.text)!;
    await StoreScope.of(context).saveAccount(Account(
      id: widget.account?.id,
      name: _name.text.trim(),
      type: _type,
      opening: (card ? -entered : entered) - _moved,
      limit: card ? _signed(_limit.text)! : 0,
      statementDay: card ? int.parse(_statement.text) : 1,
      dueDay: card ? int.parse(_due.text) : 1,
      last4: _last4.text.trim(),
      icon: _customIcon ? _icon : null,
      color: _customIcon ? _color : null,
    ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text('Delete ${widget.account!.name}?'), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ]),
    );
    if (ok != true) return;
    final deleted = await store.deleteAccount(widget.account!.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.pop(context);
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('This account has transactions, bills or budgets. Remove those first.')));
    }
  }

  Widget _field(TextEditingController controller, String label, {String? Function(String)? check, TextInputType? keyboard, int? maxLength}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLength: maxLength,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), counterText: ''),
          validator: (v) => check?.call(v ?? ''),
        ),
      );

  static String? _amount(String v) => _signed(v) == null ? 'Enter an amount' : null;
  static String? _day(String v) {
    final d = int.tryParse(v);
    return d == null || d < 1 || d > 31 ? 'Enter a day from 1 to 31' : null;
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true, signed: true);
    final card = _type == AccountType.card;
    final entered = _signed(_balance.text) ?? 0;
    final available = card ? (_signed(_limit.text) ?? 0) - entered : entered;
    return Scaffold(
      appBar: AppBar(title: Text(widget.account == null ? 'New account' : 'Edit account'), actions: [
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
        if (widget.account != null) IconButton(tooltip: 'Delete account', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
      ]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<AccountType>(
            segments: const [
              ButtonSegment(value: AccountType.bank, label: Text('Bank')),
              ButtonSegment(value: AccountType.cash, label: Text('Cash')),
              ButtonSegment(value: AccountType.card, label: Text('Credit')),
            ],
            selected: {_type},
            onSelectionChanged: widget.account == null
                ? (s) => setState(() {
                      _type = s.first;
                      if (!_customIcon) {
                        _icon = _defaultIcon(_type);
                        _color = _defaultColor(_type);
                      }
                    })
                : null,
          ),
          const SizedBox(height: 16),
          NameWithIcon(
            controller: _name,
            icon: _icon,
            color: _color,
            onIcon: (i, c) => setState(() {
              _icon = i;
              _color = c;
              _customIcon = true;
            }),
          ),
          const Divider(height: 32),
          _field(_balance, card ? 'Amount owed now' : 'Current balance', check: _amount, keyboard: decimal),
          if (card) _field(_limit, 'Credit limit', check: (v) => (_signed(v) ?? -1) < 0 ? 'Enter an amount' : null, keyboard: decimal),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: incomeColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Expanded(child: Text(card ? 'Available credit' : 'Available balance')),
              Text(money(available), style: TextStyle(fontWeight: FontWeight.w600, color: available < 0 ? expenseColor : incomeColor)),
            ]),
          ),
          const Divider(height: 32),
          if (card) ...[
            _field(_statement, 'Statement day of month', check: _day, keyboard: TextInputType.number),
            _field(_due, 'Due day of month', check: _day, keyboard: TextInputType.number),
          ],
          if (_type != AccountType.cash)
            _field(_last4, 'Last 4 digits (optional)', keyboard: TextInputType.number, maxLength: 4, check: (v) => RegExp(r'^\d{0,4}$').hasMatch(v.trim()) ? null : 'Digits only'),
        ]),
      ),
    );
  }
}
