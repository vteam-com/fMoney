import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/my_segment_widget.dart';

/// Segments: an icon with a label, a label only, and an icon only.
/// The first label sets its own color, as the pending-changes dialog's colored counts do.
const List<ButtonSegment<int>> _segments = <ButtonSegment<int>>[
  ButtonSegment<int>(
    value: 0,
    icon: Icon(Icons.list),
    label: Text('List', style: TextStyle(color: Colors.green)),
  ),
  ButtonSegment<int>(value: 1, label: Text('Chart')),
  ButtonSegment<int>(value: 2, icon: Icon(Icons.table_chart)),
];

/// Pumps a segment selector laid out along [direction] with [selectedId], recording the selections.
Future<List<int>> _pumpSelector(
  WidgetTester tester, {
  required Axis direction,
  int selectedId = 0,
  Size size = const Size(800, 600),
  bool isCompact = false,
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
            isCompact: isCompact,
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

/// The color filter painted over the segment that shows [label], or null when it is drawn in its own colors.
ColorFilter? _accentFilter(WidgetTester tester, Finder label) {
  final Finder filtered = find.ancestor(of: label, matching: find.byType(ColorFiltered));
  return filtered.evaluate().isEmpty ? null : tester.widget<ColorFiltered>(filtered).colorFilter;
}

void main() {
  testWidgets('horizontal: a sliding segmented control that reports the newly selected segment', (
    WidgetTester tester,
  ) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.horizontal);

    final CupertinoSlidingSegmentedControl<int> control = tester.widget<CupertinoSlidingSegmentedControl<int>>(
      find.byType(CupertinoSlidingSegmentedControl<int>),
    );
    expect(control.groupValue, 0);

    await tester.tap(find.text('Chart'));
    expect(selections, <int>[1]);
  });

  testWidgets('horizontal: the selected segment is drawn on the accent color', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    final CupertinoSlidingSegmentedControl<int> control = tester.widget<CupertinoSlidingSegmentedControl<int>>(
      find.byType(CupertinoSlidingSegmentedControl<int>),
    );
    expect(control.thumbColor, colors.primary);
    // the selected segment is painted in onPrimary, even its label that sets its own color
    expect(_accentFilter(tester, find.text('List')), ColorFilter.mode(colors.onPrimary, BlendMode.srcIn));
    expect(_accentFilter(tester, find.text('Chart')), isNull);
  });

  testWidgets('vertical: one button per segment, the selected one highlighted', (WidgetTester tester) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.vertical, selectedId: 1);

    expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsNothing);
    expect(find.byType(TextButton), findsNWidgets(3));
    // icon and label together, label only, icon only
    expect(find.byIcon(Icons.list), findsOneWidget);
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Chart'), findsOneWidget);
    expect(find.byIcon(Icons.table_chart), findsOneWidget);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    expect(_background(tester, find.text('Chart')), colors.primary);
    expect(_foreground(tester, find.text('Chart')), colors.onPrimary);
    expect(_accentFilter(tester, find.text('Chart')), ColorFilter.mode(colors.onPrimary, BlendMode.srcIn));
    expect(_accentFilter(tester, find.text('List')), isNull);
    expect(_background(tester, find.text('List')), Colors.transparent);
    expect(_foreground(tester, find.text('List')), colors.onSurface);

    await tester.tap(find.byIcon(Icons.table_chart));
    await tester.tap(find.text('List'));
    expect(selections, <int>[2, 0]);
  });

  testWidgets('a single segment shows as is and keeps its taps from what lies behind', (WidgetTester tester) async {
    final List<int> selections = <int>[];
    int taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GestureDetector(
            onTap: () => taps++,
            child: Builder(
              builder: (BuildContext context) => mySegmentSelector(
                context: context,
                segments: const <ButtonSegment<int>>[ButtonSegment<int>(value: 7, label: Text('Details'))],
                selectedId: 7,
                onSelectionChanged: selections.add,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CupertinoSlidingSegmentedControl<int>), findsNothing);
    await tester.tap(find.text('Details'));
    expect(selections, <int>[7]);
    expect(taps, 0);
  });

  testWidgets('a compact selector sizes each segment to its label, in smaller type', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal, isCompact: true);

    final CupertinoSlidingSegmentedControl<int> control = tester.widget<CupertinoSlidingSegmentedControl<int>>(
      find.byType(CupertinoSlidingSegmentedControl<int>),
    );
    expect(control.proportionalWidth, isTrue);
    expect(DefaultTextStyle.of(tester.element(find.text('Chart'))).style.fontSize, SizeForText.small);
  });

  testWidgets('a regular selector keeps equal-width segments', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal);

    final CupertinoSlidingSegmentedControl<int> control = tester.widget<CupertinoSlidingSegmentedControl<int>>(
      find.byType(CupertinoSlidingSegmentedControl<int>),
    );
    expect(control.proportionalWidth, isFalse);
  });
}
