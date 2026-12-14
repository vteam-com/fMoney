import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Distance, in logical pixels, from one stripe to the next.
const double _hatchPeriod = 6;

/// Share of each period a stripe covers; the rest stays clear.
const double _hatchStripe = 0.5;

const Color _clear = Color(0x00000000);

/// Diagonal stripes of a color on clear, used in charts to mark amounts below zero.
///
/// The stripes are laid from the canvas origin rather than from each shape, so they keep one width whatever the size
/// of the shape they fill, and line up across neighbouring shapes.
class ChartHatchGradient extends LinearGradient {
  /// Creates stripes of [color].
  ChartHatchGradient(Color color)
    : super(
        colors: <Color>[color, color, _clear, _clear],
        stops: const <double>[0, _hatchStripe, _hatchStripe, 1],
        tileMode: TileMode.repeated,
      );

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) =>
      ui.Gradient.linear(Offset.zero, const Offset(_hatchPeriod, _hatchPeriod) / sqrt2, colors, stops, tileMode);

  /// Stays stripes while a chart animates a shape into them, rather than turning into a plain gradient.
  @override
  Gradient lerpFrom(Gradient? a, double t) => this;

  /// Stays stripes while a chart animates a shape out of them, until the shape takes its new fill.
  @override
  Gradient lerpTo(Gradient? b, double t) => this;
}
