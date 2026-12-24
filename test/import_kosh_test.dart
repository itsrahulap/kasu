import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/import_kosh.dart';
import 'package:hisab/store.dart';

void main() {
  final source = jsonEncode({
    'format': 'wallet-backup',
    'version': 1,
    'accounts': [{'id': 1, 'name': 'Bank', 'icon': 'bank', 'color': -15292340, 'startBalance': 1000}],
    'categories': [{'id': 2, 'name': 'Food', 'icon': 'dining', 'color': -10288616, 'type': 'EXPENSE', 'subcategories': ['Cafe']}],
    'budgets': [{'id': 3, 'name': 'Eat', 'icon': 'soup', 'color': -10288616, 'limit': 5000, 'periodUnit': 'Month', 'subcategories': ['2/Cafe']}],
    'transactions': [{'id': 4, 'type': 'EXPENSE', 'amount': 250, 'accountId': 1, 'categoryId': 2, 'subcategory': 'Cafe', 'time': '2026-12-01T10:00:00'}],
  });

  test('imports a Kosh backup once', () async {
    final store = Store();
    expect(await store.importKosh(readKosh(source)), 1);
    expect(await store.importKosh(readKosh(source)), 0);
    expect(store.accounts.single.opening, 1000);
    expect(store.budgets.single.categories, {'Food/Cafe'});
  });

  test('rejects other files', () {
    expect(() => readKosh('{"format":"x"}'), throwsFormatException);
    expect(() => readKosh('nope'), throwsFormatException);
  });
}
