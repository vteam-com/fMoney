import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/vertical_line_with_tooltip_widget.dart';

/// Pumps a line of [height] and returns its size.
Future<Size> _pumpLine(WidgetTester tester, double height) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: VerticalLineWithTooltip(height: height, color: Colors.blue, tooltip: 'March'),
        ),
      ),
    ),
  );
  expect(find.byTooltip('March'), findsOneWidget);
  return tester.getSize(find.byType(VerticalLineWithTooltip));
}

void main() {
  testWidgets('a zero height still leaves a small area to hover for the tooltip', (WidgetTester tester) async {
    expect(await _pumpLine(tester, 0), const Size(5, 5));
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('a line is drawn in its color, at least one pixel tall', (WidgetTester tester) async {
    expect(await _pumpLine(tester, 40), const Size(5, 40));
    final BoxDecoration decoration = tester.widget<Container>(find.byType(Container)).decoration! as BoxDecoration;
    expect(decoration.color, Colors.blue);

    expect(await _pumpLine(tester, 0.2), const Size(5, 1));
  });
}
