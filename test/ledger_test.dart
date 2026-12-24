import 'package:flutter_test/flutter_test.dart';
import 'package:kasu/ledger.dart';
import 'package:kasu/models.dart';
import 'package:kasu/store.dart';
import 'package:kasu/widgets.dart';

void main() {
  final bank = Account(id: 'b', name: 'Bank', type: AccountType.bank, opening: 1000000);
  final card = Account(id: 'c', name: 'Card', type: AccountType.card, limit: 15000000, statementDay: 15, dueDay: 3);
  Txn txn(TxnKind kind, int amount, int day, String from, [String? to]) =>
      Txn(kind: kind, amount: amount, date: DateTime(2026, 12, day, 18), accountId: from, toAccountId: to);

  test('short name replaces the account name and cards keep their number', () {
    final card = Account(name: 'Very Long Bank Card', type: AccountType.card, last4: '4321');
    expect(card.numbered, 'Very Long Bank Card •• 4321');
    final renamed = Account.fromJson(Account(name: card.name, type: card.type, last4: card.last4, shortName: 'Blue').toJson());
    expect((renamed.label, renamed.numbered), ('Blue', 'Blue •• 4321'));
  });

  test('transfers move money without counting as spending', () {
    final txns = [txn(TxnKind.expense, 50000, 10, 'c'), txn(TxnKind.transfer, 50000, 20, 'b', 'c')];
    expect(balanceOf(bank, txns), 950000);
    expect(balanceOf(card, txns), 0);
    expect(sumOf(txns, TxnKind.expense), 50000);
  });

  test('card spends split into billed and unbilled, payments reduce billed', () {
    final txns = [txn(TxnKind.expense, 1426000, 15, 'c'), txn(TxnKind.expense, 416000, 22, 'c')];
    var s = cardStatus(card, txns, DateTime(2026, 12, 23));
    expect((s.outstanding, s.billed, s.unbilled), (1842000, 1426000, 416000));
    expect(s.dueDate, DateTime(2027, 1, 3));
    s = cardStatus(card, [...txns, txn(TxnKind.transfer, 1426000, 23, 'b', 'c')], DateTime(2026, 12, 23));
    expect((s.outstanding, s.billed, s.unbilled), (416000, 0, 416000));
  });

  test('monthly due date keeps its day across short months', () {
    var bill = Bill(name: 'Rent', amount: 100, due: DateTime(2027, 1, 31), accountId: 'b');
    final feb = nextDue(bill);
    expect(feb, DateTime(2027, 2, 28));
    bill = Bill(name: 'Rent', amount: 100, due: feb, anchorDay: 31, accountId: 'b');
    expect(nextDue(bill), DateTime(2027, 3, 31));
  });

  test('paying a bill records one expense and moves the due date', () async {
    final store = Store();
    final bill = Bill(name: 'Internet', amount: 99900, due: DateTime(2026, 12, 30), accountId: 'b');
    await store.saveBill(bill);
    await store.payBill(bill, on: DateTime(2026, 12, 23));
    expect(store.txns.single.amount, 99900);
    expect(store.bills.single.due, DateTime(2027, 1, 30));
  });

  test('money formats with spaces and rejects bad input', () {
    expect(money(11060000), '110 600₹');
    expect(money(-4050), '-40.50₹');
    expect(parseMoney('1,200.50'), 120050);
    expect(parseMoney('-5'), null);
    expect(parseMoney('abc'), null);
  });

  test('balance series ends on the current balance', () {
    final txns = [txn(TxnKind.transfer, 200, 12, 'b', 'c'), txn(TxnKind.expense, 500, 10, 'b')];
    final series = balanceSeries([bank], txns, DateTime(2026, 12, 9), DateTime(2026, 12, 12));
    expect([for (final p in series) p.$2], [1000000, 999500, 999500, 999300]);
    expect(balanceSeries([bank], txns, DateTime(2026, 12, 9), DateTime(2026, 12, 12), monthly: true).single.$2, 999300);
  });
}
