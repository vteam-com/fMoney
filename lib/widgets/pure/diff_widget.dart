import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

const double _diffBackgroundAlpha = 0.25;

/// Shows [text] as a value being replaced or removed: struck through on the theme's error tint.
Widget diffTextOldValue(String text) {
  return Builder(
    builder: (BuildContext context) =>
        diffText(text, context.colorTheme.error.withValues(alpha: _diffBackgroundAlpha), lineThrough: true),
  );
}

/// Shows [text] as a new value, on the theme's success tint.
Widget diffTextNewValue(String text) {
  return Builder(
    builder: (BuildContext context) =>
        diffText(text, context.colorTheme.success.withValues(alpha: _diffBackgroundAlpha)),
  );
}

/// Shows [text] on a rounded [backgroundColor] chip, struck through when [lineThrough].
Widget diffText(String text, Color backgroundColor, {bool lineThrough = false}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.small, vertical: SizeForPadding.nano),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(SizeForRadius.small),
    ),
    child: Text(text, style: TextStyle(decoration: lineThrough ? TextDecoration.lineThrough : null)),
  );
}
