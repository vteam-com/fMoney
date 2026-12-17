import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
            thumbColor: Colors.teal,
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

    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text('One')));
    await gesture.moveTo(tester.getCenter(find.text('Two')));
    await gesture.moveTo(tester.getCenter(find.text('Three')));
    await tester.pump();
    // The track's glass and the dragged thumb's glass.
    expect(find.byType(LiquidGlass), findsNWidgets(2));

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
                thumbColor: Colors.teal,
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
}
