import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';
import 'cards.dart';

IconData accountIcon(AccountType type) => switch (type) {
      AccountType.bank => appIcons[15],
      AccountType.cash => appIcons[16],
      AccountType.card => appIcons[13],
    };

Color accountColor(AccountType type) => switch (type) {
      AccountType.bank => appColors[13],
      AccountType.cash => appColors[4],
      AccountType.card => appColors[10],
    };

IconData iconOfAccount(Account a) => a.icon == null ? accountIcon(a.type) : appIcons[a.icon!];

Color colorOfAccount(Account a) => a.color == null ? accountColor(a.type) : appColors[a.color!];

final _sheetPeriod = PeriodState()..range = Range.all;

Future<void> newAccount(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => const _AccountForm(null)));

String _billText(CardStatus status) =>
    'Bill ${money(status.billed)} ${status.dueDate.isBefore(dateOnly(DateTime.now())) ? 'was due' : 'due'} ${shortDate(status.dueDate)}';

Future<void> showAccountSheet(BuildContext context, String id) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) {
        final store = StoreScope.of(sheet);
        final a = store.account(id);
        if (a == null) return const SizedBox.shrink();
        final used = -balanceNow(a, store.txns).clamp(-1 << 52, 0);
        final status = a.type == AccountType.card ? cardStatus(a, store.txns, DateTime.now()) : null;
        void jump(ValueNotifier<TxFilter> filter, int tab) {
          filter.value = TxFilter(accounts: {id});
          shellTab.value = tab;
          Navigator.of(context).popUntil((r) => r.isFirst);
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(sheet), icon: const Icon(Icons.close_rounded)),
                IconButton(
                    tooltip: 'Edit',
                    onPressed: () {
                      Navigator.pop(sheet);
                      Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => _AccountForm(a)));
                    },
                    icon: const Icon(Icons.edit_rounded)),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(children: [
                  IconTile(iconOfAccount(a), colorOfAccount(a), size: 42),
                  const SizedBox(width: 12),
                  Expanded(child: Text(a.numbered, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22))),
                ]),
              ),
              if (a.type == AccountType.card && a.limit > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [const Expanded(child: Text('Available balance')), Text(money(a.limit - used))]),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: (used / a.limit).clamp(0.0, 1.0), minHeight: 8, color: incomeColor(sheet), borderRadius: BorderRadius.circular(4)),
                    const SizedBox(height: 6),
                    Text('Credit used: ${money(used)} of ${money(a.limit)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                  ]),
                ),
              if (status != null && status.billed > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Row(children: [
                    Expanded(child: Text(_billText(status))),
                    FilledButton(onPressed: () => markCardPaid(sheet, store, a, status), child: const Text('Mark paid')),
                  ]),
                ),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 8, 0), child: BalanceHistory(accounts: [a], period: _sheetPeriod)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  IconButton(tooltip: 'Categories', onPressed: () => jump(categoriesFilter, 1), icon: const Icon(Icons.data_usage_rounded)),
                  IconButton(tooltip: 'Analytics', onPressed: () => jump(analyticsFilter, 2), icon: const Icon(Icons.insert_chart_rounded)),
                  IconButton(tooltip: 'Transactions', onPressed: () => jump(txFilter, 3), icon: const Icon(Icons.assignment_rounded)),
                  IconButton.filledTonal(tooltip: 'New transaction', onPressed: () => showAddTxn(sheet, accountId: id), icon: const Icon(Icons.add_rounded)),
                ]),
              ),
            ]),
          ),
        );
      },
    );

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    final accounts = store.accounts;
    void edit([Account? a]) => Navigator.push(context, MaterialPageRoute<void>(settings: const RouteSettings(name: 'form'), builder: (_) => _AccountForm(a)));
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts'), actions: [IconButton(tooltip: 'New account', onPressed: edit, icon: const Icon(Icons.add))]),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: accounts.length,
        onReorderItem: store.moveAccount,
        itemBuilder: (context, i) {
          final a = accounts[i];
          final status = a.type == AccountType.card ? cardStatus(a, txns, DateTime.now()) : null;
          final bill = status != null && status.billed > 0 ? status : null;
          return ListTile(
            key: ValueKey(a.id),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: IconTile(iconOfAccount(a), colorOfAccount(a), size: 44),
            title: Text(a.numbered),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(money(balanceNow(a, txns)), style: TextStyle(color: balanceNow(a, txns) < 0 ? expenseColor(context) : null)),
              if (bill != null) Text(_billText(bill), style: TextStyle(fontSize: 12, color: bill.dueDate.isBefore(dateOnly(DateTime.now())) ? expenseColor(context) : null)),
            ]),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (bill != null) TextButton(onPressed: () => markCardPaid(context, store, a, bill), child: const Text('Mark paid')),
              ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.drag_handle_rounded))),
            ]),
            onTap: () => showAccountSheet(context, a.id),
          );
        },
      ),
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
  late final _short = TextEditingController(text: widget.account?.shortName);
  final _balance = TextEditingController();
  String _prefill = '';
  late final _limit = TextEditingController(text: _plain(widget.account?.limit ?? 0));
  late final _statement = TextEditingController(text: '${widget.account?.statementDay ?? 1}');
  late final _due = TextEditingController(text: '${widget.account?.dueDay ?? 1}');
  late final _last4 = TextEditingController(text: widget.account?.last4);
  var _moved = 0;
  var _loaded = false;
  var _saving = false;

  static int _defaultIcon(AccountType type) => appIcons.indexOf(accountIcon(type));
  static int _defaultColor(AccountType type) => appColors.indexOf(accountColor(type));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = widget.account;
    if (_loaded || a == null) return;
    _loaded = true;
    final current = balanceNow(a, StoreScope.of(context).txns);
    _moved = current - a.opening;
    _balance.text = _plain(a.type == AccountType.card ? -current : current);
    _prefill = _balance.text;
  }

  @override
  void dispose() {
    for (final c in [_name, _short, _balance, _limit, _statement, _due, _last4]) {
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

  int _spent(int entered) => _balance.text == _prefill ? entered : entered.abs();

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final card = _type == AccountType.card;
    final entered = _signed(_balance.text)!;
    final store = StoreScope.of(context);
    _saving = await trySave(context, () => store.saveAccount(Account(
      id: widget.account?.id,
      name: _name.text.trim(),
      type: _type,
      opening: (card ? -_spent(entered) : entered) - _moved,
      limit: card ? _signed(_limit.text)! : 0,
      statementDay: card ? int.parse(_statement.text) : 1,
      dueDay: card ? int.parse(_due.text) : 1,
      last4: _last4.text.trim(),
      shortName: _short.text.trim(),
      icon: _customIcon ? _icon : null,
      color: _customIcon ? _color : null,
      paidStatement: widget.account?.paidStatement,
    )));
    if (_saving && mounted) Navigator.pop(context);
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
    final available = card ? (_signed(_limit.text) ?? 0) - _spent(entered) : entered;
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
            onSelectionChanged: (s) => setState(() {
                      final text = _balance.text.trim();
                      if ((s.first == AccountType.card) != (_type == AccountType.card) && (_signed(text) ?? 0) != 0) {
                        _balance.text = text.startsWith('-') ? text.substring(1) : '-$text';
                      }
                      _type = s.first;
                      if (!_customIcon) {
                        _icon = _defaultIcon(_type);
                        _color = _defaultColor(_type);
                      }
                    }),
          ),
          const SizedBox(height: 16),
          NameWithIcon(
            what: 'Account',
            controller: _name,
            icon: _icon,
            color: _color,
            onIcon: (i, c) => setState(() {
              _icon = i;
              _color = c;
              _customIcon = true;
            }),
          ),
          const SizedBox(height: 12),
          _field(_short, 'Short name (optional)', maxLength: 16),
          const Divider(height: 20),
          _field(_balance, card ? 'Amount spent' : 'Current balance', check: _amount, keyboard: decimal),
          if (card) _field(_limit, 'Credit limit', check: (v) => (_signed(v) ?? -1) < 0 ? 'Enter an amount' : null, keyboard: decimal),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: incomeColor(context).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Expanded(child: Text(card ? 'Available credit' : 'Available balance')),
              Text(money(available), style: TextStyle(fontWeight: FontWeight.w600, color: available < 0 ? expenseColor(context) : incomeColor(context))),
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
