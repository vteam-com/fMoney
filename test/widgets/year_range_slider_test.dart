import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/widgets/pure/my_slider_widget.dart';
import 'package:money/widgets/timeline/years_range_selector.dart';

/// First year the slider offers.
const int _firstYear = 2015;

/// Last year the slider offers.
const int _lastYear = 2024;

/// Width of a phone screen.
const double _narrowWidth = 360;

/// Width of a desktop window.
const double _wideWidth = 1000;

void main() {
  /// Pumps a slider over [_firstYear]..[_lastYear], [width] wide, and returns the list each reported range,
  /// as `[min, max]`, is added to.
  Future<List<List<int>>> pumpSlider(WidgetTester tester, double width) async {
    final List<List<int>> ranges = <List<int>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: YearRangeSlider(
                yearRange: NumRange(min: _firstYear, max: _lastYear),
                initialRange: NumRange(min: _firstYear, max: _lastYear),
                onChanged: (NumRange range) => ranges.add(<int>[range.min.toInt(), range.max.toInt()]),
              ),
            ),
          ),
        ),
      ),
    );
    return ranges;
  }

  /// Taps the slider's track at [year], above the year labels.
  Future<void> tapYear(WidgetTester tester, int year) async {
    final Rect area = tester.getRect(find.byType(MySlider));
    final double trackWidth = area.width - sliderTrackInset * 2;
    final double share = (year - _firstYear) / (_lastYear - _firstYear);
    await tester.tapAt(Offset(area.left + sliderTrackInset + trackWidth * share, area.top + 4));
    await tester.pump();
  }

  /// Drags the year labels from the start year label by [dx] in small steps.
  Future<void> dragLabels(WidgetTester tester, String startYearLabel, double dx) async {
    const int steps = 20;
    final TestGesture gesture = await tester.startGesture(tester.getCenter(find.text(startYearLabel)));
    for (int i = 0; i < steps; i++) {
      await gesture.moveBy(Offset(dx / steps, 0));
    }
    await gesture.up();
    await tester.pump();
  }

  /// Narrows the range with the slider, then slides the whole range with the year labels.
  Future<void> narrowThenSlide(WidgetTester tester, double width) async {
    final List<List<int>> ranges = await pumpSlider(tester, width);

    await tapYear(tester, 2017);
    expect(ranges.last, <int>[2017, _lastYear]);
    expect(find.text('2017'), findsOneWidget);
    expect(find.textContaining('8'), findsOneWidget);

    await dragLabels(tester, '2017', -width);
    expect(ranges.last, <int>[_firstYear, 2022], reason: 'the range slides left until the first year, keeping 8 years');
    expect(find.text('$_firstYear'), findsOneWidget);
    expect(find.text('2022'), findsOneWidget);

    await dragLabels(tester, '$_firstYear', width);
    expect(ranges.last, <int>[2017, _lastYear], reason: 'the range slides right until the last year');
    expect(tester.takeException(), isNull);
  }

  testWidgets('narrowing then sliding the years on a wide screen', (WidgetTester tester) async {
    await narrowThenSlide(tester, _wideWidth);
  });

  testWidgets('narrowing then sliding the years on a narrow screen', (WidgetTester tester) async {
    await narrowThenSlide(tester, _narrowWidth);
  });
}
