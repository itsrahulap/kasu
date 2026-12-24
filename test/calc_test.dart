import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/screens/add_txn.dart';

void main() {
  test('keypad calculator', () {
    expect(evalExpr('2+3×4'), 14);
    expect(evalExpr('10÷4'), 2.5);
    expect(evalExpr('5+'), 5);
    expect(evalExpr('1÷0'), null);
  });
}
