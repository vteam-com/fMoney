import 'package:flutter_test/flutter_test.dart';
import 'package:money/views/panels/charts/transaction_timeline_chart.dart';

void main() {
  test('monthly keys sort as text in date order', () {
    final List<String> keys = <DateTime>[
      DateTime(2024, 11, 5),
      DateTime(2024, 2, 1),
      DateTime(2023, 12, 31),
      DateTime(2024, 10, 9),
    ].map((DateTime date) => timelineKeyOf(TimelineScale.monthly, date)).toList()..sort();

    expect(keys, <String>['2023\n12', '2024\n02', '2024\n10', '2024\n11']);
  });
}
