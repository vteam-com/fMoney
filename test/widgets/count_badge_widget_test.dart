import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/count_badge_widget.dart';

void main() {
  /// Pumps a [CountBadge] of [count] in [color] over an icon.
  Future<void> pumpBadge(WidgetTester tester, int count, {Color? color}) => tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: CountBadge(count: count, color: color, child: const Icon(Icons.chat)),
      ),
    ),
  );

  testWidgets('a count badge shows its count over its child', (WidgetTester tester) async {
    await pumpBadge(tester, 3, color: Colors.green);

    expect(find.byIcon(Icons.chat), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(tester.widget<Badge>(find.byType(Badge)).backgroundColor, Colors.green);
  });

  testWidgets('a count badge hides at zero', (WidgetTester tester) async {
    await pumpBadge(tester, 0);

    expect(find.byIcon(Icons.chat), findsOneWidget);
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
  });

  testWidgets('a count badge caps a large count', (WidgetTester tester) async {
    await pumpBadge(tester, 1500);

    expect(find.text('999+'), findsOneWidget);
  });
}
