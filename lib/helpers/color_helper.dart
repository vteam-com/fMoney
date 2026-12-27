import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:money/models/pairs_model.dart';

// Exports
export 'package:material_ui/material_ui.dart';

const double _minUnit = 0.0;
const double _maxUnit = 1.0;
const double _defaultTextOpacity = 0.7;
const double _colorMaxChannel = 255.0;

/// Added to both luminances in the WCAG contrast formula (it models ambient light).
const double _wcagLuminanceOffset = 0.05;
const int _hexRadix = 16;
const int _hexPadWidth = 2;
const int _hexLengthRgb = 6;
const int _hexLengthRgba = 8;
const String _opaqueAlphaHex = 'FF';

/// Collection of color utility functions for:
/// - Color manipulation (tinting, brightness, opacity)
/// - Format conversion (hex, HSL, RGB)
/// - Contrast calculation
/// - Theme-aware color selection
/// - Color state management

/// Adjusts the brightness of the input color to the specified value within the valid range (0.0 - 1.0).
Color adjustBrightness(Color color, double brightness) {
  // Ensure brightness is within valid range
  final double clampedBrightness = brightness.clamp(_minUnit, _maxUnit);

  // Convert color to HSL
  HSLColor hslColor = HSLColor.fromColor(color);

  // Adjust lightness component
  hslColor = hslColor.withLightness(clampedBrightness);

  // Convert back to RGB
  return hslColor.toColor();
}

/// Adjusts the opacity of a [TextStyle] object.
///
/// The [textStyle] parameter represents the original [TextStyle] object.
/// The [opacity] parameter determines the opacity value to be applied to the [textStyle.color].
/// By default, the [opacity] is set to 0.7.
///
/// Returns a new [TextStyle] object with the adjusted opacity.
/// The [color] property of the new [TextStyle] object is set to the original [textStyle.color] with the specified [opacity] applied.
/// All other properties of the [textStyle] are preserved in the new [TextStyle] object.
///
TextStyle adjustOpacityOfTextStyle(
  TextStyle textStyle, [
  double opacity = _defaultTextOpacity,
]) {
  return textStyle.copyWith(color: textStyle.color!.withValues(alpha: opacity));
}

/// Converts a given [Color] object to a hexadecimal string representation.
///
/// The [color] parameter represents the color to be converted.
/// The [alphaFirst] parameter determines whether the alpha value should be placed before the RGB values in the hexadecimal string. By default, it is set to false.
/// The [includeAlpha] parameter determines whether the alpha value should be included in the hexadecimal string. By default, it is set to true.
///
/// Returns the hexadecimal string representation of the color, including the alpha value if specified.
/// If [includeAlpha] is false, the returned string will only contain the RGB values.
/// If [alphaFirst] is true, the returned string will have the alpha value placed before the RGB values.
/// Otherwise, the returned string will have the RGB values followed by the alpha value.
///
String colorToHexString(
  Color color, {
  bool alphaFirst = false,
  bool includeAlpha = true,
}) {
  final String red = (color.r * _colorMaxChannel).toInt().toRadixString(_hexRadix).padLeft(_hexPadWidth, '0');
  final String green = (color.g * _colorMaxChannel).toInt().toRadixString(_hexRadix).padLeft(_hexPadWidth, '0');
  final String blue = (color.b * _colorMaxChannel).toInt().toRadixString(_hexRadix).padLeft(_hexPadWidth, '0');
  final String alpha = (color.a * _colorMaxChannel).toInt().toRadixString(_hexRadix).padLeft(_hexPadWidth, '0');
  if (includeAlpha == false) {
    return '#$red$green$blue';
  }
  if (alphaFirst) {
    return '#$alpha$red$green$blue';
  }
  return '#$red$green$blue$alpha';
}

/// Returns black or white, whichever has the higher WCAG contrast ratio against [color], for text drawn on it.
Color contrastColor(Color color) {
  return contrastRatio(color, Colors.black) >= contrastRatio(color, Colors.white) ? Colors.black : Colors.white;
}

/// Returns the WCAG 2 contrast ratio between [a] and [b], from 1 (same luminance) to 21 (black on white).
double contrastRatio(Color a, Color b) {
  final double lighter = max(a.computeLuminance(), b.computeLuminance());
  final double darker = min(a.computeLuminance(), b.computeLuminance());
  return (lighter + _wcagLuminanceOffset) / (darker + _wcagLuminanceOffset);
}

/// Returns a Color object based on a given hexadecimal color string.
///
/// The hexadecimal color string can be in the format "#RRGGBB" or "#AARRGGBB".
/// If the hexadecimal color string is in the format "#RRGGBB", the alpha value is set to 255 (fully opaque).
/// If the hexadecimal color string is in the format "#AARRGGBB", the alpha value is parsed from the string.
/// If the hexadecimal color string is not in a valid format, the function returns Colors.transparent.
///
/// @param hexColor The hexadecimal color string to convert to a Color object.
/// @return The Color object representing the given hexadecimal color string, or Colors.transparent if the string is not in a valid format.
///
Color getColorFromString(String hexColor) {
  String newHexColor = hexColor.trim().replaceAll('#', '');
  if (newHexColor.length == _hexLengthRgb) {
    newHexColor = '$_opaqueAlphaHex$newHexColor';
  }
  if (newHexColor.length == _hexLengthRgba) {
    return Color(int.parse('0x$newHexColor'));
  }
  return Colors.transparent;
}

/// Returns the colors of the selected item of a navigation or segmented control: the accent and what reads on it, so
/// every such selection looks alike.
({Color background, Color foreground}) selectedItemColors(BuildContext context) {
  final ColorScheme colors = getColorTheme(context);
  return (background: colors.primary, foreground: colors.onPrimary);
}

/// Returns the color scheme from the current theme.
ColorScheme getColorTheme(BuildContext context) {
  return getTheme(context).colorScheme;
}

/// Retrieves the hue and brightness values from the given Color object in the HSL color space.
Pair<double, double> getHueAndBrightnessFromColor(Color color) {
  // Convert color to HSL
  final HSLColor hslColor = HSLColor.fromColor(color);

  // Extract hue and lightness values
  final double hue = hslColor.hue;
  final double brightness = hslColor.lightness;

  return Pair<double, double>(hue, brightness);
}

/// Returns the text theme from the current theme.
TextTheme getTextTheme(BuildContext context) {
  return getTheme(context).textTheme;
}

/// Returns the small, muted text style of secondary details, such as captions and subtitles.
TextStyle? getSecondaryTextStyle(BuildContext context) =>
    getTextTheme(context).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant);

/// Returns the current theme data.
ThemeData getTheme(BuildContext context) {
  return Theme.of(context);
}

/// Converts HSV color values to RGB Color.
Color hsvToColor(double hue, double brightness) {
  final Color color = HSVColor.fromAHSV(_maxUnit, hue, _maxUnit, _maxUnit).toColor();
  return adjustBrightness(color, brightness);
}
