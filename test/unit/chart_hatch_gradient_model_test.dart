import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/widgets/charts/chart_hatch_gradient_model.dart';

void main() {
  test('stays stripes while a chart animates a shape into or out of them', () {
    final ChartHatchGradient hatch = ChartHatchGradient(const Color(0xFFFF0000));

    expect(Gradient.lerp(null, hatch, 0.5), same(hatch));
    expect(Gradient.lerp(hatch, null, 0.5), same(hatch));
    expect(Gradient.lerp(hatch, ChartHatchGradient(const Color(0xFF00FF00)), 0.5), isA<ChartHatchGradient>());
  });
}
