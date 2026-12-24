import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'accounts.dart';
import 'cash.dart';

final _cardColors = [appColors[10], appColors[13]];

void _openAccounts(BuildContext context) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AccountsScreen()));

Future<void> markCardPaid(BuildContext context, Store store, Account card, CardStatus status) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!await trySave(context, () => store.saveAccount(card.paid(status.statementDate)))) return;
  messenger.showSnackBar(SnackBar(
      content: Text('${card.label} bill marked paid'),
      action: SnackBarAction(label: 'Undo', onPressed: () => store.saveAccount(store.account(card.id)!.paid(card.paidStatement)))));
}

Widget _figure(BuildContext context, String label, String value, {Color? color, bool end = false}) => Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value, style: TextStyle(fontSize: 20, color: color)),
      ],
    );

Widget _usage(int outstanding, int limit, Color color) => LinearProgressIndicator(
      value: limit > 0 ? (outstanding / limit).clamp(0, 1).toDouble() : 0,
      color: color,
      borderRadius: BorderRadius.circular(3),
      semanticsLabel: 'Limit used',
    );

class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final txns = store.txns;
    final cards = store.accountsOf(AccountType.card);
    final statuses = [for (final c in cards) cardStatus(c, txns, DateTime.now())];
    final outstanding = statuses.fold(0, (s, c) => s + c.outstanding);
    final limit = cards.fold(0, (s, c) => s + c.limit);
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: const Text('Cards'), actions: [IconButton(tooltip: 'Add card', onPressed: () => _openAccounts(context), icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (cards.isEmpty)
          Center(child: FilledButton(onPressed: () => _openAccounts(context), child: const Text('Add a credit card')))
        else
          SectionCard(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _figure(context, 'Outstanding', money(outstanding), color: expenseColor(context)),
              _figure(context, 'Limit available', money(limit - outstanding), end: true),
            ]),
          ]),
        for (var i = 0; i < cards.length; i++) ...[
          const SizedBox(height: 8),
          SectionCard(
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CardDetailScreen(cards[i].id))),
            children: [
              ItemRow(
                icon: Icons.credit_card,
                color: _cardColors[i % 2],
                title: cards[i].label,
                subtitle: cards[i].last4.isEmpty ? null : '•••• ${cards[i].last4}',
                amount: money(statuses[i].outstanding),
                amountColor: expenseColor(context),
                extra: 'of ${money(cards[i].limit)}',
              ),
              _usage(statuses[i].outstanding, cards[i].limit, _cardColors[i % 2]),
              const Divider(height: 24),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(statuses[i].billed > 0 ? '${money(statuses[i].billed)} due ${shortDate(statuses[i].dueDate)}' : 'Nothing due',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Statement on day ${cards[i].statementDay}', style: muted),
                  ]),
                ),
                if (statuses[i].billed > 0) FilledButton(onPressed: () => markCardPaid(context, store, cards[i], statuses[i]), child: const Text('Mark paid')),
              ]),
            ],
          ),
        ],
      ]),
    );
  }
}

class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen(this.id, {super.key});
  final String id;
  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  var _older = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final card = store.account(widget.id);
    if (card == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Card deleted')));
    final txns = store.txns;
    final status = cardStatus(card, txns, DateTime.now());
    final shown = txns
        .where((t) => t.accountId == card.id || t.toAccountId == card.id)
        .where((t) => dateOnly(t.date).isAfter(status.statementDate) != _older)
        .toList();
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(card.label), actions: [IconButton(tooltip: 'Edit card', onPressed: () => _openAccounts(context), icon: const Icon(Icons.edit_outlined))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SectionCard(title: 'Outstanding', children: [
          Text(money(status.outstanding), style: TextStyle(fontSize: 30, color: expenseColor(context))),
          Text('${money(card.limit - status.outstanding)} available', style: muted),
          const SizedBox(height: 8),
          _usage(status.outstanding, card.limit, _cardColors.first),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _figure(context, 'Billed, due ${shortDate(status.dueDate)}', money(status.billed)),
            _figure(context, 'Not billed yet', money(status.unbilled), end: true),
          ]),
        ]),
        const SizedBox(height: 8),
        if (status.billed > 0) ...[
          FilledButton(onPressed: () => markCardPaid(context, store, card, status), child: const Text('Mark paid')),
          const SizedBox(height: 8),
        ],
        SegmentedButton<bool>(
          segments: const [ButtonSegment(value: false, label: Text('This cycle')), ButtonSegment(value: true, label: Text('Older cycles'))],
          selected: {_older},
          onSelectionChanged: (v) => setState(() => _older = v.first),
        ),
        const SizedBox(height: 8),
        SectionCard(children: [
          if (shown.isEmpty) Text('No entries', style: muted),
          for (final t in shown) accountTxnRow(context, store, t, card),
        ]),
        const SizedBox(height: 12),
        Text('Paying the bill moves money from bank to card.\nIt is not counted as spending again.', textAlign: TextAlign.center, style: muted),
      ]),
    );
  }
}
