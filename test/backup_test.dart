import 'package:flutter_test/flutter_test.dart';
import 'package:kasu/models.dart';
import 'package:kasu/store.dart';

void main() {
  test('a backup restores into a fresh app once', () async {
    final old = Store();
    await old.saveAccount(Account(id: 'a', name: 'Cash', type: AccountType.cash, opening: 500));
    await old.saveCategory(TxnKind.expense, null, const Category('Food', 0, 1));
    await old.importAll(const [], [Txn(id: 't', kind: TxnKind.expense, amount: 100, date: DateTime(2026, 12, 1), accountId: 'a', category: 'Food')]);
    await old.saveBudget(Budget(id: 'b', name: 'Trip', limit: 900, period: Period.once, end: DateTime(2030, 12, 31), categories: {'Food'}));

    final store = Store();
    await store.saveAccount(Account(name: 'Cash', type: AccountType.cash));
    expect(await store.importBackup(old.exportBackup()), 1);
    expect(await store.importBackup(old.exportBackup()), 0);
    expect(store.accounts.single.opening, 500);
    expect(store.budgets.single.end, DateTime(2030, 12, 31));
  });

  test('a damaged backup changes nothing', () async {
    final store = Store();
    await expectLater(store.importBackup('{"format":"hisab-backup","version":1,"accounts":[{}]}'), throwsFormatException);
    expect(store.accounts, isEmpty);
  });

  test('account order can be changed and survives a backup', () async {
    final store = Store();
    for (final id in ['a', 'b', 'c']) {
      await store.saveAccount(Account(id: id, name: id, type: AccountType.bank));
    }
    await store.moveAccount(2, 0);
    expect([for (final a in store.accounts) a.id], ['c', 'a', 'b']);
    final restored = Store();
    await restored.importBackup(store.exportBackup());
    expect([for (final a in restored.accounts) a.id], ['c', 'a', 'b']);
  });
}
