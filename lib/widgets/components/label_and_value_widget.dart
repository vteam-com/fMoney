import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/quantity_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

/// A caption on the left and a right-aligned number on the right: an amount or a quantity.
class LabelAndValue extends StatelessWidget {
  /// Shows [amount] in [currencyIso4217], colored by its sign.
  const LabelAndValue.amount({
    super.key,
    required this.caption,
    required double amount,
    this.currencyIso4217 = Constants.defaultCurrency,
    this.onCaptionTap,
    this.small = false,
  }) : value = amount,
       isQuantity = false;

  /// Shows [quantity], such as a number of shares.
  const LabelAndValue.quantity({
    super.key,
    required this.caption,
    required double quantity,
    this.onCaptionTap,
    this.small = false,
  }) : value = quantity,
       isQuantity = true,
       currencyIso4217 = Constants.defaultCurrency;

  /// Text on the left.
  final String caption;

  /// Currency of an amount.
  final String currencyIso4217;

  /// Whether [value] is a quantity rather than an amount.
  final bool isQuantity;

  /// Called when the caption is tapped; null leaves it plain text.
  final VoidCallback? onCaptionTap;

  /// Whether the caption uses the small body style.
  final bool small;

  /// The number on the right.
  final double value;

  @override
  Widget build(BuildContext context) {
    final Text text = Text(caption, style: small ? getTextTheme(context).bodySmall : getTextTheme(context).bodyMedium);
    final VoidCallback? onTap = onCaptionTap;
    return Row(
      children: <Widget>[
        Expanded(
          child: onTap == null
              ? text
              : MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(onTap: onTap, child: text),
                ),
        ),
        if (isQuantity)
          QuantityWidget(quantity: value, align: TextAlign.right)
        else
          WidgetFromData(
            amountModel: AmountModel(amount: value, iso4217: currencyIso4217, showCurrency: false, autoColor: true),
          ),
      ],
    );
  }
}
