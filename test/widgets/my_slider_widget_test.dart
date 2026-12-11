import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_slider_widget.dart';

/// Width of the slider under test, so its track runs 40..360.
const double _width = 400;

/// Pumps [slider] at [_width] wide.
Future<void> _pump(WidgetTester tester, Widget slider) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: _width, child: slider),
        ),
      ),
    ),
  );
}

/// Returns the point on the slider's track at [share] of its length.
Offset _onTrack(WidgetTester tester, double share) {
  final Rect area = tester.getRect(find.byType(MySlider));
  final double trackWidth = area.width - sliderTrackInset * 2;
  return Offset(area.left + sliderTrackInset + trackWidth * share, area.center.dy);
}

void main() {
  testWidgets('tapping the track moves the knob there, snapped to the divisions', (WidgetTester tester) async {
    final List<double> values = <double>[];
    await _pump(tester, MySlider(value: 0, min: 0, max: 10, divisions: 10, onChanged: values.add));

    await tester.tapAt(_onTrack(tester, 0.62));

    expect(values, <double>[6]);
  });

  testWidgets('dragging the knob turns it to glass and reports each value', (WidgetTester tester) async {
    double value = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: _width,
              child: StatefulBuilder(
                builder: (BuildContext _, StateSetter setState) => MySlider(
                  value: value,
                  min: 0,
                  max: 100,
                  onChanged: (double newValue) => setState(() => value = newValue),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final TestGesture gesture = await tester.startGesture(_onTrack(tester, 0));
    await gesture.moveTo(_onTrack(tester, 0.25));
    await gesture.moveTo(_onTrack(tester, 0.5));
    await tester.pump();
    expect(find.byType(LiquidGlass), findsOneWidget);
    expect(value, closeTo(50, 0.01));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(LiquidGlass), findsNothing);
  });

  testWidgets('a range moves the nearest knob and never crosses its ends', (WidgetTester tester) async {
    final List<RangeValues> ranges = <RangeValues>[];
    await _pump(
      tester,
      MySlider.range(
        values: const RangeValues(2, 8),
        min: 0,
        max: 10,
        divisions: 10,
        onChanged: ranges.add,
      ),
    );

    await tester.tapAt(_onTrack(tester, 0.1));
    await tester.tapAt(_onTrack(tester, 0.9));
    await tester.tapAt(_onTrack(tester, 0.5));

    expect(ranges, const <RangeValues>[RangeValues(1, 8), RangeValues(2, 9), RangeValues(5, 8)]);
  });

  testWidgets('arrow keys move the focused knob one step', (WidgetTester tester) async {
    final List<double> values = <double>[];
    await _pump(tester, MySlider(value: 5, min: 0, max: 10, divisions: 10, onChanged: values.add));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);

    expect(values, <double>[6, 4]);
  });

  testWidgets('screen readers hear the values; a disabled slider ignores taps', (WidgetTester tester) async {
    await _pump(tester, MySlider.range(values: const RangeValues(0.25, 0.5), min: 0, max: 1, onChanged: null));

    await tester.tapAt(_onTrack(tester, 0.9));
    await tester.pump();

    expect(find.byType(LiquidGlass), findsNothing);
    expect(tester.getSemantics(find.byType(MySlider)).value, '0.25 – 0.50');
  });

  testWidgets('without its track, only the knob is drawn over what is behind it', (WidgetTester tester) async {
    await _pump(tester, MySlider(value: 3, min: 0, max: 10, showsTrack: false, onChanged: (double _) {}));

    expect(
      find.descendant(of: find.byType(MySlider), matching: find.byType(DecoratedBox)),
      findsOneWidget,
    );
  });
}
