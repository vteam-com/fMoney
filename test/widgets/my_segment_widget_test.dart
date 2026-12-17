import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/state/theme_controller.dart';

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

/// Pumps a segment selector with [selectedId], recording the selections.
Future<List<int>> _pumpSelector(
  WidgetTester tester, {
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
            isCompact: isCompact,
          ),
        ),
      ),
    ),
  );
  return selections;
}

/// The contrast ratio between [a] and [b], as WCAG defines it.
double _contrast(Color a, Color b) {
  final double lighter = a.computeLuminance() > b.computeLuminance() ? a.computeLuminance() : b.computeLuminance();
  final double darker = a.computeLuminance() > b.computeLuminance() ? b.computeLuminance() : a.computeLuminance();
  return (lighter + 0.05) / (darker + 0.05);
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
    final List<int> selections = await _pumpSelector(tester);

    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.groupValue, 0);

    await tester.tap(find.text('Chart'));
    expect(selections, <int>[1]);
  });

  testWidgets('horizontal: the selected segment is on the accent tint of the selected buttons, its label bold', (
    WidgetTester tester,
  ) async {
    await _pumpSelector(tester, selectedId: 1);

    final ColorScheme colors = Theme.of(tester.element(find.text('Chart'))).colorScheme;
    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.thumbColor, colors.primary.withValues(alpha: accentGlassTintAlpha));
    // on the light tint, the selected segment keeps the label color, so it reads in every theme
    expect(_textColor(tester, 'Chart'), _textColor(tester, 'EUR'));
    expect(_iconColor(tester, Icons.list), isNot(colors.onPrimary));
    expect(
      tester
          .widget<RichText>(find.descendant(of: find.text('Chart'), matching: find.byType(RichText)))
          .text
          .style
          ?.fontWeight,
      FontWeight.w600,
    );
  });

  testWidgets('the selected segment\'s label reads at 4.5:1 on its tinted thumb, with every theme color and '
      'brightness', (WidgetTester tester) async {
    for (int colorIndex = 0; ; colorIndex++) {
      final ThemeController themes = ThemeController()..colorSelected = colorIndex;
      for (final ThemeData theme in <ThemeData>[themes.themeDataLight, themes.themeDataDark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) => mySegmentSelector(
                  context: context,
                  segments: const <ButtonSegment<int>>[
                    ButtonSegment<int>(value: 0, label: Text('Day')),
                    ButtonSegment<int>(value: 1, label: Text('Year')),
                  ],
                  selectedId: 0,
                  onSelectionChanged: (int _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final bool isDark = theme.brightness == Brightness.dark;
        // the track's clear glass over the shell where it least contrasts with the label (liquid_glass_widget.dart)
        final Color track = Color.alphaBlend(
          CupertinoColors.white.withValues(alpha: isDark ? 0.12 : 0.32),
          theme.appBarTheme.backgroundColor!,
        );
        final Color thumb = Color.alphaBlend(
          tester.widget<MySegmentedControl>(find.byType(MySegmentedControl)).thumbColor,
          track,
        );
        expect(
          _contrast(_textColor(tester, 'Day')!, thumb),
          greaterThanOrEqualTo(4.5),
          reason: 'theme color $colorIndex, ${theme.brightness}',
        );
      }
      if (themes.colorSelected != colorIndex) {
        break;
      }
    }
  });

  testWidgets('a selected segment keeps the colors of its pictures, such as a currency flag', (
    WidgetTester tester,
  ) async {
    await _pumpSelector(tester, selectedId: 3);

    expect(_textColor(tester, 'EUR'), _textColor(tester, 'Chart'));
    expect(find.ancestor(of: find.byKey(_flagKey), matching: find.byType(ColorFiltered)), findsNothing);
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
    await _pumpSelector(tester, isCompact: true);

    final MySegmentedControl control = tester.widget<MySegmentedControl>(
      find.byType(MySegmentedControl),
    );
    expect(control.proportionalWidth, isTrue);
    expect(DefaultTextStyle.of(tester.element(find.text('Chart'))).style.fontSize, SizeForText.small);
  });

  testWidgets('a regular selector keeps equal-width segments', (WidgetTester tester) async {
    await _pumpSelector(tester);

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
