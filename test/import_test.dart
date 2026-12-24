import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/import_csv.dart';
import 'package:hisab/ledger.dart';
import 'package:hisab/models.dart';
import 'package:hisab/store.dart';

const csv = '''
Date,Transaction,Account,Currency,Amount,Amount_INR,Category,Subcategory,Note
"2026-01-02T10:00:00","Expense","Credit card","INR","-96.12","-96.12","Food & Drinks","Daily Food","tea, ""two"""
"2026-01-02T11:00:00","Transfer","Credit card","INR","-50","-50",,,""
"2026-01-02T11:00:00","Transfer","Bank","INR","50","50",,,""
"2026-01-03T09:00:00","Income","Bank","INR","1000","1000","Salary","",""
''';

void main() {
  test('reads a TrackWallet export and importing twice adds nothing', () async {
    final store = Store();
    final first = readTrackWallet(csv, store.accounts);
    expect(await store.importAll(first.accounts, first.txns), 3);
    final again = readTrackWallet(csv, store.accounts);
    expect(await store.importAll(again.accounts, again.txns), 0);

    final bank = store.accounts.firstWhere((a) => a.name == 'Bank');
    final card = store.accounts.firstWhere((a) => a.name == 'Credit card');
    expect(store.accounts.length, 2);
    expect(card.type, AccountType.card);
    expect(balanceOf(bank, store.txns), 105000);
    expect(balanceOf(card, store.txns), -9612 - 5000);
    expect(store.txns.last.note, 'tea, "two"');
    expect(store.txns.first.salary, true);
  });

  test('rejects other files and half a transfer', () {
    expect(() => readTrackWallet('a,b\n1,2\n', []), throwsFormatException);
    final half = csv.split('\n').where((l) => !l.contains('"Transfer","Bank"')).join('\n');
    expect(() => readTrackWallet(half, []), throwsFormatException);
  });
}
