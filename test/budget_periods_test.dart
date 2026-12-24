import 'package:flutter_test/flutter_test.dart';
import 'package:kasu/ledger.dart';
import 'package:kasu/models.dart';

void main() {
  test('budget periods run from the start to today', () {
    final monthly = budgetPeriods(Budget(name: 'm', limit: 1, start: DateTime(2026, 1, 1)), DateTime(2026, 12, 24));
    expect((monthly.length, monthly.first.from, monthly.last.to), (12, DateTime(2026, 1, 1), DateTime(2026, 12, 31)));
    final once = budgetPeriods(Budget(name: 'o', limit: 1, period: Period.once, start: DateTime(2024, 6, 1), end: DateTime(2030, 12, 31)), DateTime(2026, 12, 24));
    expect(once, [(from: DateTime(2024, 6, 1), to: DateTime(2030, 12, 31))]);
    expect(budgetPeriods(Budget(name: 'f', limit: 1, start: DateTime(2027, 3, 1)), DateTime(2026, 12, 24)).length, 1);
  });

  test('budget series adds up spending and projects the rest of the period', () {
    Txn spend(int day, int amount) => Txn(kind: TxnKind.expense, amount: amount, date: DateTime(2026, 12, day, 9), accountId: 'a');
    final month = (from: DateTime(2026, 12), to: DateTime(2026, 12, 31));
    final s = budgetSeries([spend(1, 100), spend(3, 300)], month, DateTime(2026, 12, 4));
    expect(s.values.take(4), [100, 100, 400, 400]);
    expect((s.actual, s.values.length, s.values.last), (4, 31, 3100));
    expect(budgetSeries([], month, DateTime(2026, 11, 30)).values, isEmpty);
    final long = budgetSeries([spend(1, 100)], (from: DateTime(2026, 12), to: DateTime(2027, 11, 30)), DateTime(2026, 12, 10));
    expect((long.monthly, long.actual, long.values.length), (true, 1, 13));
  });
}
