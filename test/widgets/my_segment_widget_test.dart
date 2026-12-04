import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/my_segment_widget.dart';

/// Segments: an icon with a label, a label only, and an icon only.
const List<ButtonSegment<int>> _segments = <ButtonSegment<int>>[
  ButtonSegment<int>(value: 0, icon: Icon(Icons.list), label: Text('List')),
  ButtonSegment<int>(value: 1, label: Text('Chart')),
  ButtonSegment<int>(value: 2, icon: Icon(Icons.table_chart)),
];

/// Pumps a segment selector laid out along [direction] with [selectedId], recording the selections.
Future<List<int>> _pumpSelector(
  WidgetTester tester, {
  required Axis direction,
  int selectedId = 0,
  bool? showSelectedIcon,
  Size size = const Size(800, 600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final List<int> selections = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => mySegmentSelector(
            context: context,
            segments: _segments,
            selectedId: selectedId,
            onSelectionChanged: selections.add,
            direction: direction,
            showSelectedIcon: showSelectedIcon,
          ),
        ),
      ),
    ),
  );
  return selections;
}

/// The background color of the vertical button that shows [label].
Color? _background(WidgetTester tester, Finder label) {
  final TextButton button = tester.widget<TextButton>(find.ancestor(of: label, matching: find.byType(TextButton)));
  return button.style!.backgroundColor!.resolve(<WidgetState>{});
}

/// The text color of the vertical button that shows [label].
Color? _foreground(WidgetTester tester, Finder label) {
  final TextButton button = tester.widget<TextButton>(find.ancestor(of: label, matching: find.byType(TextButton)));
  return button.style!.foregroundColor!.resolve(<WidgetState>{});
}

void main() {
  testWidgets('horizontal: a segmented button that reports the newly selected segment', (WidgetTester tester) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.horizontal);

    final SegmentedButton<int> button = tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>));
    expect(button.selected, <int>{0});
    expect(button.showSelectedIcon, isFalse, reason: 'the check mark is only shown on wide screens');

    await tester.tap(find.text('Chart'));
    expect(selections, <int>[1]);
  });

  testWidgets('horizontal: wide screens show the check mark unless told otherwise', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal, size: const Size(1600, 800));
    expect(tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>)).showSelectedIcon, isTrue);

    await _pumpSelector(tester, direction: Axis.horizontal, size: const Size(1600, 800), showSelectedIcon: false);
    expect(tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>)).showSelectedIcon, isFalse);
  });

  testWidgets('vertical: one button per segment, the selected one highlighted', (WidgetTester tester) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.vertical, selectedId: 1);

    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.byType(TextButton), findsNWidgets(3));
    // icon and label together, label only, icon only
    expect(find.byIcon(Icons.list), findsOneWidget);
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Chart'), findsOneWidget);
    expect(find.byIcon(Icons.table_chart), findsOneWidget);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    expect(_background(tester, find.text('Chart')), colors.primaryContainer);
    expect(_foreground(tester, find.text('Chart')), colors.onPrimaryContainer);
    expect(_background(tester, find.text('List')), Colors.transparent);
    expect(_foreground(tester, find.text('List')), colors.onSurface);

    await tester.tap(find.byIcon(Icons.table_chart));
    await tester.tap(find.text('List'));
    expect(selections, <int>[2, 0]);
  });
}
