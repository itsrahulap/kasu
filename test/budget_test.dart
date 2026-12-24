import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasu/home_widgets.dart';
import 'package:kasu/ledger.dart';
import 'package:kasu/models.dart';
import 'package:kasu/store.dart';

Txn spend(String account, String category, String sub, int amount, DateTime date) =>
    Txn(kind: TxnKind.expense, amount: amount, date: date, accountId: account, category: category, sub: sub);

void main() {
  test('budget window follows period, interval and start day', () {
    Budget b(Period p, int every, DateTime start) => Budget(name: 'b', limit: 1, period: p, every: every, start: start);
    expect(budgetWindow(b(Period.month, 1, DateTime(2026, 1, 31)), DateTime(2026, 3, 1)), (from: DateTime(2026, 2, 28), to: DateTime(2026, 3, 30)));
    expect(budgetWindow(b(Period.week, 2, DateTime(2026, 12, 1)), DateTime(2026, 12, 23)), (from: DateTime(2026, 12, 15), to: DateTime(2026, 12, 28)));
    expect(budgetWindow(b(Period.year, 1, DateTime(2024, 4, 1)), DateTime(2026, 3, 31)), (from: DateTime(2025, 4, 1), to: DateTime(2026, 3, 31)));
  });

  test('budget counts only its accounts and categories', () {
    final day = DateTime(2026, 12, 10);
    final txns = [spend('a', 'Food & Drinks', 'Groceries', 100, day), spend('a', 'Food & Drinks', 'Delivery', 20, day), spend('b', 'Housing', '', 3, day)];
    int spent(Set<String> accounts, Set<String> categories) =>
        budgetSpent(Budget(name: 'b', limit: 1, start: DateTime(2026, 12), accounts: accounts, categories: categories), txns, day);
    expect(spent({}, {}), 123);
    expect(spent({'b'}, {}), 3);
    expect(spent({}, {'Food & Drinks/Groceries'}), 100);
    expect(spent({}, {'Food & Drinks', 'Housing'}), 123);
  });

  test('renaming a category moves its transactions and budgets', () async {
    final store = Store();
    await store.saveTxn(spend('a', 'Food & Drinks', 'Groceries', 100, DateTime(2026, 12, 10)));
    await store.saveBudget(Budget(id: 'x', name: 'x', limit: 1, categories: {'Food & Drinks/Groceries'}));
    final food = expenseCategories.first;
    await store.saveCategory(TxnKind.expense, 0, food.copyWith(name: 'Food'));
    await store.renameSub(TxnKind.expense, 0, 'Groceries', 'Market');
    expect((store.txns.single.category, store.txns.single.sub), ('Food', 'Market'));
    expect(store.budgets.single.categories, {'Food/Market'});
    expect(store.categoryUsed(TxnKind.expense, 'Food'), true);
  });

  test('unknown and deleted categories fall back to Other', () async {
    final store = Store();
    final count = expenseCategories.length;
    await store.importAll(const [], [spend('a', 'Nope', 'x', 1, DateTime(2026, 12, 1)), spend('a', 'food & drinks', 'Nope', 2, DateTime(2026, 12, 2))]);
    expect([for (final t in store.txns) (t.category, t.sub)], [('Food & Drinks', ''), ('Other', '')]);
    expect(expenseCategories.length, count);

    await store.saveBudget(Budget(id: 'x', name: 'x', limit: 1, categories: {'Food & Drinks', 'Split'}));
    await store.deleteCategory(TxnKind.expense, expenseCategories.indexWhere((c) => c.name == 'Split'));
    expect(store.budgets.single.categories, {'Food & Drinks'});
    await store.deleteCategory(TxnKind.expense, 0);
    expect(store.txns.every((t) => t.category == 'Other'), true);
    expect(store.budgets.single.categories, {'Other'});
  });

  test('default budgets are added once and only use existing categories', () async {
    final store = Store();
    await store.seedBudgets();
    expect(store.budgets.length, 10);
    final known = {for (final c in expenseCategories) ...[c.name, '${c.name}/', for (final s in c.subs) '${c.name}/$s']};
    expect(store.budgets.expand((b) => b.categories).where((c) => !known.contains(c)), isEmpty);
    await store.seedBudgets();
    expect(store.budgets.length, 10);
  });

  test('subcategory style falls back to the parent and survives json', () {
    const c = Category('Food', 0, 1, ['Tea', 'Meals'], {'Tea': [20, 9]});
    final back = Category.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, Object?>);
    expect([back.subIcon('Tea'), back.subColor('Tea'), back.subIcon('Meals'), back.subColor('Meals')], [20, 9, 0, 1]);
  });

  test('widget data sums this month and reports overspent budgets', () async {
    final store = Store();
    await store.saveAccount(Account(id: 'a', name: 'a', type: AccountType.bank, opening: 1000));
    await store.saveTxn(spend('a', 'Other', '', 700, DateTime(2026, 12, 3)));
    await store.saveBudget(Budget(id: 'x', name: 'x', limit: 500, start: DateTime(2026, 12)));
    final data = widgetData(store, DateTime(2026, 12, 4));
    expect((data['balance'], data['spent'], data['count'], data['left0'], data['percent0']), ('3₹', '7₹', '1', '2₹ over', '140'));
    await store.saveBudget(Budget(id: 'y', name: 'y', limit: 900, start: DateTime(2026, 12)));
    await store.saveWidgetBudgets(['y', 'gone']);
    final picked = widgetData(store, DateTime(2026, 12, 4));
    expect((picked['count'], picked['name0']), ('1', 'y'));
    await store.saveAccount(Account(id: 'c', name: 'Visa', type: AccountType.card, statementDay: 1, dueDay: 5, last4: '1234'));
    await store.saveTxn(spend('c', 'Other', '', 900, DateTime(2026, 11, 20)));
    final due = widgetData(store, DateTime(2026, 12, 4));
    expect((due['dues'], due['dueName0'], due['dueWhen0'], due['dueAmount0'], due['dueSoon0']), ('1', 'Visa •• 1234', 'Due 5 Dec', '9₹', '1'));
    expect(widgetData(store, DateTime(2026, 12, 6))['dueWhen0'], 'Overdue 5 Dec');
  });
}
