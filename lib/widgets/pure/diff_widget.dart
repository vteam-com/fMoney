import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

const double _diffBackgroundAlpha = 0.3;

/// Wraps text in the theme's error tint to indicate an old value.
Widget diffTextOldValue(String text) {
  return Builder(
    builder: (BuildContext context) {
      final Color color = context.colorTheme.error;
      return diffText(text, color.withValues(alpha: _diffBackgroundAlpha), color, true);
    },
  );
}

/// Wraps text in the theme's success tint to indicate a new value.
Widget diffTextNewValue(String text) {
  return Builder(
    builder: (BuildContext context) {
      final Color color = context.colorTheme.success;
      return diffText(text, color.withValues(alpha: _diffBackgroundAlpha), color, false);
    },
  );
}

/// Wraps text in a colored background for diff display.
Widget diffText(
  String text,
  Color backgroundColor,
  Color _, // textColor,
  bool _, // lineTrough,
) {
  return Container(
    padding: const EdgeInsets.all(SizeForPadding.nano),
    color: backgroundColor,
    child: Text(text, style: const TextStyle(fontSize: SizeForText.tiny)),
  );
}
