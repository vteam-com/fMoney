import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Pumps a control of three segments, One, Two and Three, with [picked] picked, recording each pick in [picks].
Future<void> _pump(WidgetTester tester, {required int picked, required List<int> picks, bool proportional = false}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: MySegmentedControl(
            groupValue: picked,
            proportionalWidth: proportional,
            onValueChanged: picks.add,
            children: const <int, Widget>{0: Text('One'), 1: Text('Two'), 2: Text('Three')},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the thumb sits under the picked segment, and a tap picks another', (WidgetTester tester) async {
    final List<int> picks = <int>[];
    await _pump(tester, picked: 1, picks: picks);
    await tester.pump();

    final Finder thumb = find.byType(AnimatedPositioned);
    expect(tester.getCenter(thumb).dx, closeTo(tester.getCenter(find.text('Two')).dx, 1));

    await tester.tap(find.text('Three'));
    expect(picks, <int>[2]);
  });

  testWidgets('a regular control has equal segments; a proportional one fits each label', (WidgetTester tester) async {
    await _pump(tester, picked: 0, picks: <int>[]);
    await tester.pumpAndSettle();
    final double regularOne = tester.getSize(find.byType(AnimatedPositioned)).width;

    await _pump(tester, picked: 2, picks: <int>[]);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AnimatedPositioned)).width, closeTo(regularOne, 1));

    await _pump(tester, picked: 0, picks: <int>[], proportional: true);
    await tester.pumpAndSettle();
    final double fittedOne = tester.getSize(find.byType(AnimatedPositioned)).width;
    await _pump(tester, picked: 2, picks: <int>[], proportional: true);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AnimatedPositioned)).width, greaterThan(fittedOne));
  });

  testWidgets('dragging turns the thumb to glass and picks the segment let go over', (WidgetTester tester) async {
    final List<int> picks = <int>[];
    await _pump(tester, picked: 0, picks: picks);
    await tester.pump();

    /// The color inherited by the label reading [text].
    Color? colorOf(String text) => DefaultTextStyle.of(tester.element(find.text(text))).style.color;
    expect(colorOf('One'), Theme.of(tester.element(find.text('Two'))).colorScheme.onPrimary);

    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text('One')));
    await gesture.moveTo(tester.getCenter(find.text('Two')));
    await gesture.moveTo(tester.getCenter(find.text('Three')));
    await tester.pump();
    // The track's glass and the dragged thumb's glass.
    expect(find.byType(LiquidGlass), findsNWidgets(2));
    // On clear glass the picked label keeps the usual color.
    expect(colorOf('One'), colorOf('Two'));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(picks, <int>[2]);
    expect(find.byType(LiquidGlass), findsOneWidget);
  });

  testWidgets('dragging back to the picked segment picks nothing new', (WidgetTester tester) async {
    final List<int> picks = <int>[];
    await _pump(tester, picked: 0, picks: picks);
    await tester.pump();

    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text('One')));
    await gesture.moveTo(tester.getCenter(find.text('Two')));
    await gesture.moveTo(tester.getCenter(find.text('One')));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(picks, isEmpty);
  });

  testWidgets('on a glass dialog, the control keeps its own glass, like the buttons beside it', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: LiquidGlass(
              radius: 20,
              child: MySegmentedControl(
                groupValue: 0,
                onValueChanged: (int _) {},
                children: const <int, Widget>{0: Text('One'), 1: Text('Two')},
              ),
            ),
          ),
        ),
      ),
    );

    // the dialog's glass and the control's own
    expect(find.byType(LiquidGlass), findsNWidgets(2));
  });

  testWidgets('a wrapping control flows onto more lines, rounds as a card, and picks by tap only', (
    WidgetTester tester,
  ) async {
    final List<int> picks = <int>[];

    /// Pumps a wrapping control of four segments in a room [width] wide.
    Future<void> pumpWrapping(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: MySegmentedControl(
                  groupValue: 0,
                  wraps: true,
                  onValueChanged: picks.add,
                  children: const <int, Widget>{
                    0: Text('Accounts'),
                    1: Text('Categories'),
                    2: Text('Payees'),
                    3: Text('Transactions'),
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpWrapping(1000);
    expect(tester.getTopLeft(find.text('Transactions')).dy, tester.getTopLeft(find.text('Accounts')).dy);
    expect(tester.widget<LiquidGlass>(find.byType(LiquidGlass)).radius, SizeForRadius.capsule);

    await pumpWrapping(200);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Transactions')).dy, greaterThan(tester.getTopLeft(find.text('Accounts')).dy));
    expect(tester.widget<LiquidGlass>(find.byType(LiquidGlass)).radius, SizeForRadius.card);

    // a segment on the second line is picked by a tap
    await tester.tap(find.text('Transactions'));
    expect(picks, <int>[3]);

    // a drag along a line does not slide the thumb across lines
    await tester.drag(find.text('Accounts'), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(picks, <int>[3]);
  });
}
