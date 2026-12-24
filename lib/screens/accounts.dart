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

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts'), actions: [
        IconButton(tooltip: 'Add account', onPressed: () => _editAccount(context), icon: const Icon(Icons.add)),
      ]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final (title, type) in const [('Bank', AccountType.bank), ('Cash', AccountType.cash), ('Credit cards', AccountType.card)])
          if (store.accountsOf(type).isNotEmpty) ...[
            SectionCard(title: title, children: [
              for (final a in store.accountsOf(type))
                ItemRow(
                  icon: accountIcon(type),
                  color: accountColor(type),
                  title: a.name,
                  subtitle: a.last4.isEmpty ? null : '•••• ${a.last4}',
                  amount: money(balanceOf(a, txns)),
                  amountColor: balanceOf(a, txns) < 0 ? expenseColor : null,
                  onTap: () => _editAccount(context, a),
                ),
            ]),
            const SizedBox(height: 8),
          ],
        SectionCard(children: [
          Row(children: [
            const Expanded(child: Text('Total balance', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            Text(money(totalBalance(store.accounts, txns)), style: const TextStyle(fontSize: 16)),
          ]),
        ]),
      ]),
    );
  }
}

Future<void> _editAccount(BuildContext context, [Account? account]) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AccountForm(account),
    );

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.account);
  final Account? account;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _form = GlobalKey<FormState>();
  late var _type = widget.account?.type ?? AccountType.bank;
  late final _name = TextEditingController(text: widget.account?.name);
  late final _opening = TextEditingController(text: _plain(widget.account == null ? 0 : (_type == AccountType.card ? -widget.account!.opening : widget.account!.opening)));
  late final _limit = TextEditingController(text: _plain(widget.account?.limit ?? 0));
  late final _statement = TextEditingController(text: '${widget.account?.statementDay ?? 1}');
  late final _due = TextEditingController(text: '${widget.account?.dueDay ?? 1}');
  late final _last4 = TextEditingController(text: widget.account?.last4);

  @override
  void dispose() {
    for (final c in [_name, _opening, _limit, _statement, _due, _last4]) {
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
    final opening = _signed(_opening.text)!;
    await StoreScope.of(context).saveAccount(Account(
      id: widget.account?.id,
      name: _name.text.trim(),
      type: _type,
      opening: card ? -opening : opening,
      limit: card ? _signed(_limit.text)! : 0,
      statementDay: card ? int.parse(_statement.text) : 1,
      dueDay: card ? int.parse(_due.text) : 1,
      last4: _last4.text.trim(),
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
    Navigator.pop(context);
    if (!deleted) messenger.showSnackBar(const SnackBar(content: Text('This account has transactions or bills. Remove those first.')));
  }

  Widget _field(TextEditingController controller, String label, {String? Function(String)? check, TextInputType? keyboard, int? maxLength}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLength: maxLength,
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
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.account == null ? 'New account' : 'Edit account', style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 12),
          SegmentedButton<AccountType>(
            segments: const [
              ButtonSegment(value: AccountType.bank, label: Text('Bank')),
              ButtonSegment(value: AccountType.cash, label: Text('Cash')),
              ButtonSegment(value: AccountType.card, label: Text('Card')),
            ],
            selected: {_type},
            onSelectionChanged: widget.account == null ? (s) => setState(() => _type = s.first) : null,
          ),
          const SizedBox(height: 12),
          _field(_name, 'Name', check: (v) => v.trim().isEmpty ? 'Enter a name' : null),
          _field(_opening, card ? 'Amount owed at start' : 'Opening balance', check: _amount, keyboard: decimal),
          if (card) ...[
            _field(_limit, 'Credit limit', check: (v) => (_signed(v) ?? -1) < 0 ? 'Enter an amount' : null, keyboard: decimal),
            _field(_statement, 'Statement day of month', check: _day, keyboard: TextInputType.number),
            _field(_due, 'Due day of month', check: _day, keyboard: TextInputType.number),
          ],
          if (_type != AccountType.cash)
            _field(_last4, 'Last 4 digits (optional)', keyboard: TextInputType.number, maxLength: 4, check: (v) => RegExp(r'^\d{0,4}$').hasMatch(v.trim()) ? null : 'Digits only'),
          FilledButton(onPressed: _save, child: const Text('Save')),
          if (widget.account != null) TextButton(onPressed: _delete, child: const Text('Delete account', style: TextStyle(color: expenseColor))),
        ]),
      ),
    );
  }
}
