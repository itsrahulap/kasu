import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/period.dart';

void main() {
  test('week starts on Sunday, all time starts at the first entry', () {
    final week = Span.of(Range.week, 0, DateTime(2027, 1, 1), DateTime(2027, 1, 1));
    expect((week.start, week.last), (DateTime(2026, 12, 27), DateTime(2027, 1, 2)));
    final all = Span.of(Range.all, 0, DateTime(2027, 1, 1), DateTime(2020, 3, 5));
    expect(all.start, DateTime(2020, 3, 5));
  });
}
