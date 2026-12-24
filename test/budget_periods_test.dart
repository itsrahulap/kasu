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
}
