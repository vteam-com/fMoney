import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// Pumps [card] alone at the top of a page [width] wide.
Future<void> _pumpCard(WidgetTester tester, Widget card, {double width = 800}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(alignment: Alignment.topLeft, child: card),
      ),
    ),
  );
}

void main() {
  testWidgets('a section shows its heading above the card, then its detail in secondary text and its trailing '
      'widget', (WidgetTester tester) async {
    await _pumpCard(
      tester,
      const SectionCard(title: 'Dividend', detail: '2', trailing: Icon(Icons.copy), children: <Widget>[Text('row')]),
    );

    expect(tester.getBottomLeft(find.text('Dividend')).dy, lessThan(tester.getTopLeft(find.byType(Card)).dy));
    final Text detail = tester.widget<Text>(find.text('2'));
    expect(detail.style?.color, Theme.of(tester.element(find.text('2'))).colorScheme.onSurfaceVariant);
    expect(find.byIcon(Icons.copy), findsOneWidget);
    // Apple's card corner, from the app's theme
    final RoundedRectangleBorder shape = ThemeController().themeDataLight.cardTheme.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, const BorderRadius.all(Radius.circular(SizeForRadius.card)));
  });

  testWidgets('in a set height, the content scrolls under a footer that stays in view', (WidgetTester tester) async {
    await _pumpCard(
      tester,
      SectionCard(
        title: 'Rows',
        height: 200,
        footer: const Text('Total'),
        children: <Widget>[for (int i = 0; i < 30; i++) Text('row $i')],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Card)).height, lessThanOrEqualTo(200));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Total').hitTestable(), findsOneWidget);
  });

  testWidgets('in a set height, a child in an Expanded fills the room left instead of scrolling', (
    WidgetTester tester,
  ) async {
    await _pumpCard(
      tester,
      const SizedBox(
        height: 400,
        child: SectionCard(
          height: double.infinity,
          children: <Widget>[
            Text('header'),
            Expanded(
              child: ColoredBox(key: Key('list'), color: Colors.red),
            ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.getSize(find.byKey(const Key('list'))).height, greaterThan(300));
  });

  for (final double width in <double>[320, 1000]) {
    testWidgets('a card is never wider than its max width nor than a ${width.toInt()} pixel wide page', (
      WidgetTester tester,
    ) async {
      await _pumpCard(
        tester,
        width: width,
        SectionCard(
          title: 'A heading long enough to need the room of the whole card and more',
          detail: '1,234',
          maxWidth: 500,
          children: <Widget>[Text(List<String>.filled(30, 'word').join(' '))],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(SectionCard)).width, lessThanOrEqualTo(width < 500 ? width : 500));
    });
  }
}
