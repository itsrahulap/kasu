import 'dart:async';

import 'package:flutter/services.dart';

import 'ledger.dart';
import 'models.dart';
import 'screens/accounts.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

const widgetChannel = MethodChannel('hisab/widgets');

int epochDay(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

String hex(Color color) => '#${color.toARGB32().toRadixString(16).substring(2)}';

Map<String, String> widgetData(Store store, DateTime now) {
  final today = dateOnly(now), txns = store.txns;
  final month = inMonth(txns, today).toList();
  final accounts = store.accounts.where((a) => store.balanceAccounts.isEmpty || store.balanceAccounts.contains(a.id));
  final chosen = [for (final id in store.widgetBudgets) ...store.budgets.where((b) => b.id == id)];
  final budgets = (chosen.isEmpty ? store.budgets : chosen).take(3).toList();
  final cards = store.accountsOf(AccountType.card);
  final dues = [
    for (final c in cards)
      if (cardStatus(c, txns, today) case final status when status.billed > 0) (card: c, status: status),
  ]..sort((a, b) => a.status.dueDate.compareTo(b.status.dueDate));
  return {
    'cards': '${cards.length}',
    'dues': '${dues.length}',
    'dueTotal': money(dues.fold(0, (s, d) => s + d.status.billed)),
    for (final (i, d) in dues.take(3).indexed) ...{
      'dueName$i': d.card.numbered,
      'dueDate$i': 'Due ${shortDate(d.status.dueDate)}',
      'dueOn$i': '${epochDay(d.status.dueDate)}',
      'dueFrom$i': '${epochDay(d.status.statementDate)}',
      'dueAmount$i': money(d.status.billed),
      'dueColor$i': hex(colorOfAccount(d.card)),
    },
    'balance': money(totalBalance(accounts, txns, upTo: today)),
    'spark': balanceSeries(accounts, txns, DateTime(today.year, today.month, today.day - 29), today).map((p) => p.$2).join(','),
    'month': '${monthNames[today.month - 1]} ${today.year}',
    'spent': money(sumOf(month, TxnKind.expense)),
    'income': money(sumOf(month, TxnKind.income)),
    'count': '${budgets.length}',
    for (final (i, b) in budgets.indexed) ...() {
      final spent = budgetSpent(b, txns, today), left = b.limit - spent;
      final percent = b.limit > 0 ? spent * 100 ~/ b.limit : 0;
      return {
        'name$i': b.name,
        'left$i': left < 0 ? '${money(-left)} over' : '${money(left)} left',
        'percent$i': '${percent.clamp(0, 999)}',
        'over$i': left < 0 ? '1' : '0',
        'color$i': hex(budgetColor(percent)),
        'icon$i': '${appIcons[b.icon].codePoint}',
      };
    }(),
  };
}

Future<void> pushHomeWidgets(Store store) async {
  try {
    await widgetChannel.invokeMethod<void>('update', widgetData(store, DateTime.now()));
  } on PlatformException catch (_) {
  } on MissingPluginException catch (_) {}
}

void syncHomeWidgets(Store store) {
  Timer? wait;
  store.addListener(() {
    wait?.cancel();
    wait = Timer(const Duration(milliseconds: 300), () => pushHomeWidgets(store));
  });
  pushHomeWidgets(store);
}
