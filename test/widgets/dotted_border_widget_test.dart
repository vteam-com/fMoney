import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dotted_border/dotted_border_painter.dart';
import 'package:money/widgets/dotted_border/dotted_border_widget.dart';

/// Sums the lengths of every contour in [path].
double _pathLength(Path path) => path.computeMetrics().fold(0, (double sum, PathMetric metric) => sum + metric.length);

/// Returns a closed square outline with sides of [side].
Path _square(double side) => Path()..addRect(Rect.fromLTWH(0, 0, side, side));

/// Returns a black, 1-wide painter with a 4 corner radius and the given [dashPattern] and [shape].
DottedBorderPainter _painter({
  List<double>? dashPattern = const <double>[3, 1],
  DottedBorderShape shape = DottedBorderShape.roundedRectangle,
}) => DottedBorderPainter(
  color: Colors.black,
  dashPattern: dashPattern,
  radius: const Radius.circular(4),
  shape: shape,
  strokeWidth: 1,
);

void main() {
  group('dashOutline', () {
    test('keeps dash-to-gap ratio and closes on a whole number of repeats', () {
      final Path dashes = dashOutline(_square(100), <double>[3, 1]);
      // 400 / 4 = 100 repeats, each with a 3-long dash.
      expect(_pathLength(dashes), closeTo(300, 0.5));
    });

    test('treats an odd-length pattern as a doubled cycle', () {
      expect(_pathLength(dashOutline(_square(100), <double>[2])), closeTo(200, 0.5));
    });

    test('returns an empty path for a zero-length pattern', () {
      expect(_pathLength(dashOutline(_square(10), <double>[0, 0])), 0);
    });
  });

  test('DottedBorderPainter repaints only when a setting changes', () {
    expect(_painter().shouldRepaint(_painter()), isFalse);
    expect(_painter().shouldRepaint(_painter(dashPattern: null)), isTrue);
    expect(_painter().shouldRepaint(_painter(shape: DottedBorderShape.circle)), isTrue);
  });

  for (final double width in <double>[400, 60]) {
    testWidgets('pads the child and paints both shapes at width $width', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: const Column(
                  children: <Widget>[
                    DottedBorderWidget(
                      color: Colors.black,
                      padding: EdgeInsets.all(5),
                      radius: Radius.circular(4),
                      child: SizedBox(width: 20, height: 10),
                    ),
                    DottedBorderWidget(
                      color: Colors.black,
                      shape: DottedBorderShape.circle,
                      dashPattern: null,
                      padding: EdgeInsets.zero,
                      child: SizedBox(width: 16, height: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DottedBorderWidget).first), const Size(30, 20));
      expect(tester.getSize(find.byType(DottedBorderWidget).last), const Size(16, 16));
    });
  }
}
