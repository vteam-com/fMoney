import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/pure/split_decimals_text_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Formatted text using the supplied currency code and optional the currency/country flag
class QuantityWidget extends StatelessWidget {
  /// Constructor
  const QuantityWidget({
    required this.quantity,
    super.key,
    this.align = TextAlign.right,
  });

  final TextAlign align;

  /// Amount to display
  final double quantity;

  @override
  Widget build(BuildContext context) {
    // formatDoubleUpToFiveZero always formats with the en_US '.' decimal separator
    final (String leftSideOfDecimalPointAsString, String rightOfDecimalPoint) = splitAtDecimalSeparator(
      formatDoubleUpToFiveZero(quantity, showPlusSign: true),
      '.',
    );

    return buildSplitDecimalsText(
      integerPart: leftSideOfDecimalPointAsString,
      decimalPart: rightOfDecimalPoint,
      decimalFontSize: SizeForText.tiny,
      color: context.colorTheme.getTextColorToUseQuantity(quantity),
      align: align,
    );
  }
}
