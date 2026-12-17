import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// Shows a number as selectable, single-line text in tabular figures: [integerPart] in bold at [fontSize] (the
/// ambient size when null) then, when not empty, [decimalPart] at the smaller [decimalFontSize], all in [color] and
/// aligned by [align].
Widget buildSplitDecimalsText({
  required String integerPart,
  required String decimalPart,
  required double decimalFontSize,
  double? fontSize,
  Color? color,
  TextAlign align = TextAlign.right,
}) {
  return SelectableText.rich(
    maxLines: 1,
    textAlign: align,
    TextSpan(
      style: TextStyle(fontFeatures: tabularFigures, color: color, fontSize: fontSize, fontWeight: FontWeight.w600),
      children: <InlineSpan>[
        TextSpan(text: integerPart),
        if (decimalPart.isNotEmpty)
          TextSpan(
            text: decimalPart,
            style: TextStyle(fontSize: decimalFontSize),
          ),
      ],
    ),
  );
}
