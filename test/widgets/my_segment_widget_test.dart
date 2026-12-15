import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Segments: an icon with a label, a label only, an icon only, and a label beside a colored picture.
/// The first label takes its style from the text theme, as the pivot rows' labels do; the picture stands in for a
/// currency flag, whose colors must survive selection.
final List<ButtonSegment<int>> _segments = <ButtonSegment<int>>[
  ButtonSegment<int>(
    value: 0,
    icon: const Icon(Icons.list),
    label: Builder(
      builder: (BuildContext context) => Text('List', style: Theme.of(context).textTheme.titleLarge),
    ),
  ),
  const ButtonSegment<int>(value: 1, label: Text('Chart')),
  const ButtonSegment<int>(value: 2, icon: Icon(Icons.table_chart)),
  const ButtonSegment<int>(
    value: 3,
    label: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('EUR'),
        ColoredBox(key: _flagKey, color: Colors.blue, child: SizedBox(width: 10, height: 10)),
      ],
    ),
  ),
];

/// Finds the stand-in currency flag.
const Key _flagKey = Key('flag');

/// Pumps a segment selector laid out along [direction] with [selectedId], recording the selections.
Future<List<int>> _pumpSelector(
  WidgetTester tester, {
  required Axis direction,
  int selectedId = 0,
  Size size = const Size(800, 600),
  bool isCompact = false,
}) async {
  setTestWindowSize(tester, size);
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

/// The color [text] is painted in.
Color? _textColor(WidgetTester tester, String text) {
  return tester
      .widget<RichText>(find.descendant(of: find.text(text), matching: find.byType(RichText)))
      .text
      .style
      ?.color;
}

/// The color [icon] is painted in.
Color? _iconColor(WidgetTester tester, IconData icon) {
  return IconTheme.of(tester.element(find.byIcon(icon))).color;
}

void main() {
  testWidgets('horizontal: a sliding segmented control that reports the newly selected segment', (
    WidgetTester tester,
  ) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.horizontal);

    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.groupValue, 0);

    await tester.tap(find.text('Chart'));
    expect(selections, <int>[1]);
  });

  testWidgets('horizontal: the selected segment is drawn on the accent color', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.thumbColor, colors.primary);
    // the selected segment's text and icon are drawn in onPrimary, even a label styled from the text theme
    expect(_textColor(tester, 'List'), colors.onPrimary);
    expect(_iconColor(tester, Icons.list), colors.onPrimary);
    expect(_textColor(tester, 'Chart'), isNot(colors.onPrimary));
  });

  testWidgets('a selected segment keeps the colors of its pictures, such as a currency flag', (
    WidgetTester tester,
  ) async {
    await _pumpSelector(tester, direction: Axis.horizontal, selectedId: 3);

    final ColorScheme colors = Theme.of(tester.element(find.text('EUR'))).colorScheme;
    expect(_textColor(tester, 'EUR'), colors.onPrimary);
    expect(find.ancestor(of: find.byKey(_flagKey), matching: find.byType(ColorFiltered)), findsNothing);
  });

  testWidgets('vertical: one button per segment, the selected one highlighted', (WidgetTester tester) async {
    final List<int> selections = await _pumpSelector(tester, direction: Axis.vertical, selectedId: 1);

    expect(find.byType(MySegmentedControl), findsNothing);
    expect(find.byType(TextButton), findsNWidgets(4));
    // icon and label together, label only, icon only
    expect(find.byIcon(Icons.list), findsOneWidget);
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Chart'), findsOneWidget);
    expect(find.byIcon(Icons.table_chart), findsOneWidget);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    expect(_background(tester, find.text('Chart')), colors.primary);
    expect(_foreground(tester, find.text('Chart')), colors.onPrimary);
    expect(_textColor(tester, 'Chart'), colors.onPrimary);
    expect(_textColor(tester, 'List'), isNot(colors.onPrimary));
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

    expect(find.byType(MySegmentedControl), findsNothing);
    await tester.tap(find.text('Details'));
    expect(selections, <int>[7]);
    expect(taps, 0);
  });

  testWidgets('a compact selector sizes each segment to its label, in smaller type', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal, isCompact: true);

    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.proportionalWidth, isTrue);
    expect(DefaultTextStyle.of(tester.element(find.text('Chart'))).style.fontSize, SizeForText.small);
  });

  testWidgets('a regular selector keeps equal-width segments', (WidgetTester tester) async {
    await _pumpSelector(tester, direction: Axis.horizontal);

    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.proportionalWidth, isFalse);
  });

  group('myEnumSegmentSelector', () {
    /// Pumps an enum selector of [values] with [selected] chosen, recording the picks.
    Future<List<Axis>> pumpEnumSelector(
      WidgetTester tester, {
      List<Axis> values = Axis.values,
      Axis selected = Axis.horizontal,
      bool iconsOnly = false,
      bool withIcons = true,
    }) async {
      final List<Axis> picks = <Axis>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => myEnumSegmentSelector<Axis>(
                context: context,
                values: values,
                selected: selected,
                labelOf: (Axis axis) => axis.name,
                iconOf: withIcons ? (Axis axis) => axis == Axis.horizontal ? Icons.east : Icons.south : null,
                iconsOnly: iconsOnly,
                onChanged: picks.add,
              ),
            ),
          ),
        ),
      );
      return picks;
    }

    testWidgets('shows a captioned segment per value, the selected one chosen, and reports the value picked', (
      WidgetTester tester,
    ) async {
      final List<Axis> picks = await pumpEnumSelector(tester, selected: Axis.vertical);

      expect(tester.widget<MySegmentedControl>(find.byType(MySegmentedControl)).groupValue, Axis.vertical.index);
      expect(find.text('horizontal'), findsOneWidget);
      expect(find.byIcon(Icons.east), findsOneWidget);
      expect(find.byType(Tooltip), findsNothing);

      await tester.tap(find.text('horizontal'));
      expect(picks, <Axis>[Axis.horizontal]);
    });

    testWidgets('shows captions alone when given no icons', (WidgetTester tester) async {
      await pumpEnumSelector(tester, withIcons: false);

      expect(find.text('vertical'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('icons only keeps each caption as its tooltip', (WidgetTester tester) async {
      final List<Axis> picks = await pumpEnumSelector(tester, iconsOnly: true);

      expect(find.text('vertical'), findsNothing);
      expect(find.byTooltip('vertical'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.south));
      expect(picks, <Axis>[Axis.vertical]);
    });

    testWidgets('offers only the values given, in their order', (WidgetTester tester) async {
      final List<Axis> picks = await pumpEnumSelector(tester, values: <Axis>[Axis.vertical], selected: Axis.vertical);

      expect(find.text('horizontal'), findsNothing);
      await tester.tap(find.text('vertical'));
      expect(picks, <Axis>[Axis.vertical]);
    });
  });
}
