import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

/// Pumps [rows] as an Apple grouped list [width] wide.
Future<void> _pumpRows(WidgetTester tester, List<Widget> rows, {double width = 800}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SectionCard(title: 'Section', separated: true, children: rows),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a row shows its leading glyph, title, subtitle, detail and trailing widget, and runs its tap', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await _pumpRows(tester, <Widget>[
      GroupedRow(
        leading: const Icon(CupertinoIcons.globe),
        title: 'Language',
        subtitle: const Text('Shown in menus'),
        detail: '12',
        trailing: const Text('English'),
        onTap: () => taps++,
      ),
    ]);

    expect(find.byIcon(CupertinoIcons.globe), findsOneWidget);
    expect(find.text('Shown in menus'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('Language'));
    expect(taps, 1);
  });

  testWidgets('a row opening something else ends with a chevron', (WidgetTester tester) async {
    await _pumpRows(tester, <Widget>[GroupedRow(title: 'Import a file', chevron: true, onTap: () {})]);

    expect(find.byIcon(CupertinoIcons.chevron_forward), findsOneWidget);
  });

  testWidgets('a toggle row ends with a switch that tapping anywhere flips', (WidgetTester tester) async {
    final List<bool> values = <bool>[];
    await _pumpRows(tester, <Widget>[GroupedRow.toggle(title: 'Dark mode', value: false, onChanged: values.add)]);

    expect(tester.widget<MySwitch>(find.byType(MySwitch)).value, isFalse);
    await tester.tap(find.text('Dark mode'));
    expect(values, <bool>[true]);
  });

  testWidgets('a checkbox row starts with Apple\'s checkbox, flipped by the box or anywhere on the row', (
    WidgetTester tester,
  ) async {
    final List<bool> values = <bool>[];
    await _pumpRows(tester, <Widget>[
      GroupedRow.checkbox(title: 'Groceries', value: true, detail: '3', onChanged: values.add),
    ]);

    final CupertinoCheckbox checkbox = tester.widget<CupertinoCheckbox>(find.byType(CupertinoCheckbox));
    expect(checkbox.value, isTrue);
    final ColorScheme colors = Theme.of(tester.element(find.text('Groceries'))).colorScheme;
    expect(checkbox.activeColor, colors.primary);
    expect(checkbox.checkColor, colors.onPrimary);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text('Groceries'));
    await tester.tap(find.byType(CupertinoCheckbox));
    expect(values, <bool>[false, false]);
  });

  testWidgets('a choice row marks the picked option with a checkmark, and screen readers hear which', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final List<String> picks = <String>[];
    await _pumpRows(tester, <Widget>[
      GroupedRow.choice(title: 'Row 1', isSelected: true, onSelected: () => picks.add('Row 1')),
      GroupedRow.choice(title: 'Row 2', isSelected: false, onSelected: () => picks.add('Row 2')),
    ]);

    expect(
      find.ancestor(of: find.byIcon(CupertinoIcons.checkmark_alt), matching: find.widgetWithText(GroupedRow, 'Row 1')),
      findsOneWidget,
    );
    expect(find.byIcon(CupertinoIcons.checkmark_alt), findsOneWidget);
    expect(tester.getSemantics(find.text('Row 1')), isSemantics(isSelected: true, isInMutuallyExclusiveGroup: true));
    await tester.tap(find.text('Row 2'));
    expect(picks, <String>['Row 2']);
    semantics.dispose();
  });

  for (final double width in <double>[320, 1000]) {
    testWidgets('rows with long titles and every end fit a ${width.toInt()} pixel wide list', (
      WidgetTester tester,
    ) async {
      final String long = List<String>.filled(12, 'Transactions').join(' ');
      await _pumpRows(tester, width: width, <Widget>[
        GroupedRow(leading: const Icon(CupertinoIcons.globe), title: long, detail: '1,234', chevron: true),
        GroupedRow.toggle(title: long, subtitle: Text(long), value: true, onChanged: (bool _) {}),
        GroupedRow.checkbox(title: long, value: false, detail: '99', onChanged: (bool _) {}),
        GroupedRow.choice(title: long, isSelected: true, detail: '7', onSelected: () {}),
      ]);

      expect(tester.takeException(), isNull);
    });
  }
}
