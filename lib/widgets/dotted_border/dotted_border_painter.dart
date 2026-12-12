import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Outline shape drawn by a dotted border.
enum DottedBorderShape {
  /// A rectangle filling the bounds, with corners rounded by the widget's radius.
  roundedRectangle,

  /// The largest circle centered in the bounds.
  circle,
}

/// Strokes a [DottedBorderShape] outline with a dash pattern stretched so it closes seamlessly.
class DottedBorderPainter extends CustomPainter {
  /// Creates a painter for the given outline settings.
  const DottedBorderPainter({
    required this.color,
    required this.dashPattern,
    required this.radius,
    required this.shape,
    required this.strokeWidth,
  });

  /// Stroke color.
  final Color color;

  /// Alternating dash and gap lengths; `null` draws a solid outline.
  final List<double>? dashPattern;

  /// Corner radius for [DottedBorderShape.roundedRectangle].
  final Radius radius;

  /// Outline shape.
  final DottedBorderShape shape;

  /// Stroke thickness.
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final Path outline = _outlinePath(size);
    final List<double>? pattern = dashPattern;
    canvas.drawPath(pattern == null ? outline : dashOutline(outline, pattern), paint);
  }

  @override
  bool shouldRepaint(DottedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      !listEquals(oldDelegate.dashPattern, dashPattern) ||
      oldDelegate.radius != radius ||
      oldDelegate.shape != shape ||
      oldDelegate.strokeWidth != strokeWidth;

  /// Returns the undashed outline of [shape] within [size].
  Path _outlinePath(Size size) {
    final Rect bounds = Offset.zero & size;
    return switch (shape) {
      DottedBorderShape.roundedRectangle => Path()..addRRect(RRect.fromRectAndRadius(bounds, radius)),
      DottedBorderShape.circle =>
        Path()..addOval(Rect.fromCenter(center: bounds.center, width: size.shortestSide, height: size.shortestSide)),
    };
  }
}

/// Returns the dashes of [source], with [pattern] scaled per contour to a whole number of repeats.
Path dashOutline(Path source, List<double> pattern) {
  // An odd-length pattern swaps dash and gap each pass; doubling it gives one full cycle.
  final List<double> cycle = pattern.length.isOdd ? <double>[...pattern, ...pattern] : pattern;
  final double patternLength = cycle.fold(0, (double sum, double value) => sum + value);
  final Path dashes = Path();
  if (patternLength <= 0) {
    return dashes;
  }
  for (final PathMetric metric in source.computeMetrics()) {
    final int repeats = (metric.length / patternLength).round().clamp(1, 1 << 20);
    final double scale = metric.length / (repeats * patternLength);
    double distance = 0;
    int index = 0;
    while (distance < metric.length) {
      final double segment = cycle[index % cycle.length] * scale;
      if (index.isEven) {
        dashes.addPath(metric.extractPath(distance, distance + segment), Offset.zero);
      }
      distance += segment;
      index++;
    }
  }
  return dashes;
}
