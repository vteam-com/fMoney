import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/columns/column_cell_helper.dart';

/// Pumps [cells] in a row [width] wide.
Future<void> _pumpRow(WidgetTester tester, List<Widget> cells, {double width = 400}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: Row(children: cells),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a cell with no action is a plain cell of its fixed width, as tall as a tappable one', (
    WidgetTester tester,
  ) async {
    await _pumpRow(tester, <Widget>[
      buildColumnCell(fixedWidth: 120, child: const Text('Total')),
      buildColumnCell(fixedWidth: 80, onPressed: () {}, child: const Text('Name')),
    ]);

    expect(find.byType(TextButton), findsOneWidget);
    expect(find.ancestor(of: find.text('Total'), matching: find.byType(TextButton)), findsNothing);
    final Size plain = tester.getSize(find.ancestor(of: find.text('Total'), matching: find.byType(SizedBox)).first);
    final Size tappable = tester.getSize(find.ancestor(of: find.text('Name'), matching: find.byType(SizedBox)).first);
    expect(plain.width, 120);
    expect(plain.height, tappable.height);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant(<TargetPlatform>{TargetPlatform.macOS, TargetPlatform.iOS}));

  testWidgets('a tappable cell reports taps and long presses and shows its tooltip', (WidgetTester tester) async {
    int taps = 0;
    int longPresses = 0;
    await _pumpRow(tester, <Widget>[
      buildColumnCell(
        tooltip: 'Sort by name',
        onPressed: () => taps++,
        onLongPress: () => longPresses++,
        child: const Text('Name'),
      ),
    ]);

    await tester.tap(find.text('Name'));
    await tester.longPress(find.text('Name'));
    expect(taps, 1);
    expect(longPresses, 1);
    expect(find.byTooltip('Sort by name'), findsOneWidget);
  });

  testWidgets('without a fixed width, cells share a narrow row by their flex', (WidgetTester tester) async {
    await _pumpRow(tester, width: 90, <Widget>[
      buildColumnCell(flex: 2, child: const Text('A')),
      buildColumnCell(child: const Text('B')),
    ]);

    expect(tester.getSize(find.byType(Expanded).first).width, 60);
    expect(tester.getSize(find.byType(Expanded).last).width, 30);
    expect(tester.takeException(), isNull);
  });
}
