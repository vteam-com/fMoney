import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/models/pairs_model.dart';

void main() {
  group('contrastColor Function Tests', () {
    test('test_contrast_color_luminance_threshold', () {
      const Color lightColor = Color.fromRGBO(200, 200, 200, 1.0);
      const Color darkColor = Color.fromRGBO(50, 50, 50, 1.0);
      final Color contrastForLight = contrastColor(lightColor);
      final Color contrastForDark = contrastColor(darkColor);

      expect(contrastForLight, equals(Colors.black));
      expect(contrastForDark, equals(Colors.white));
    });
  });

  group('getHueAndBrightnessFromColor Function Tests', () {
    test('test_getHueAndBrightnessFromColor', () {
      // Arrange
      final Color color = Colors.blue;

      // Act
      final Pair<double, double> result = getHueAndBrightnessFromColor(color);

      // Assert
      expect(result.first, closeTo(206.6, 0.05));
      expect(result.second, closeTo(0.5, 0.05));
    });
  });

  group('hsvToColor Test', () {
    group('colorToHexString', () {
      test('converts Color to hexadecimal string correctly', () {
        // Arrange
        const Color colorSource = Colors.purple;
        const String expectedHexString = '#9c27b0ff';

        // Act
        final String result = colorToHexString(colorSource);

        // Assert
        expect(result, expectedHexString);
      });

      test('handles opaque colors correctly', () {
        // Arrange
        const Color colorSource = Color(0xFFFF0000);
        const String expectedHexString = '#ff0000ff';

        // Act
        final String result = colorToHexString(colorSource);

        // Assert
        expect(result, expectedHexString);
      });

      test('handles transparent colors correctly', () {
        // Arrange
        const Color colorSource = Color(0x80FF0000);
        const String expectedHexString = '#ff000080';

        // Act
        final String result = colorToHexString(colorSource);

        // Assert
        expect(result, expectedHexString);
      });

      test('leaves the alpha out when asked', () {
        expect(colorToHexString(const Color(0x80FF0000), includeAlpha: false), '#ff0000');
      });
    });

    test('builds a fully saturated hue at the requested brightness', () {
      expect(colorToHexString(hsvToColor(0, 0.5)), '#ff0000ff');
      expect(colorToHexString(hsvToColor(120, 0.25)), '#008000ff');
    });

    test('clamps the brightness to black and white', () {
      expect(colorToHexString(hsvToColor(240, -1)), '#000000ff');
      expect(colorToHexString(hsvToColor(240, 2)), '#ffffffff');
    });
  });
}
