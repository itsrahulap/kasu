import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/models.dart';
import 'package:hisab/screens/categories.dart';

void main() {
  test('week and all-time ranges', () {
    expect(periodRange(DateTime(2027, 1, 1), Span.week, const []), (DateTime(2026, 12, 28), DateTime(2027, 1, 3)));
    Txn at(DateTime d) => Txn(kind: TxnKind.expense, amount: 100, date: d, accountId: 'a', category: 'Food');
    final (from, to) = periodRange(DateTime.now(), Span.all, [at(DateTime(2999, 1, 1)), at(DateTime(2020, 3, 5))]);
    expect((from, to), (DateTime(2020, 3, 5), DateTime(2999, 1, 1)));
  });
}
