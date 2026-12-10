import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/charts/chart_palette_helper.dart';

void main() {
  test('the "Other" series is a neutral gray, darker in the dark theme', () {
    final Color light = chartOtherColor(darkTheme: false);
    final Color dark = chartOtherColor(darkTheme: true);

    for (final Color gray in <Color>[light, dark]) {
      expect(gray.r, gray.g);
      expect(gray.g, gray.b);
    }
    expect(dark.computeLuminance(), lessThan(light.computeLuminance()));
  });

  test('series colors come from the palette of the theme brightness', () {
    expect(chartSeriesColor(0, darkTheme: false), isNot(chartSeriesColor(0, darkTheme: true)));
    expect(chartSeriesColor(7, darkTheme: false), isNot(chartSeriesColor(0, darkTheme: false)));
  });
}
