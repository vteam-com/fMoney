import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

export 'package:material_ui/material_ui.dart';

/// Separator between details sharing one line of a [MyListItemAsCard].
const String cardDetailsSeparator = ' · ';

/// Joins the non-empty [details] into one card line, separated by [cardDetailsSeparator].
String joinCardDetails(List<String> details) {
  return details.where((String detail) => detail.isNotEmpty).join(cardDetailsSeparator);
}

/// A stateless widget for my list item as card.
class MyListItemAsCard extends StatelessWidget {
  /// Constructor
  const MyListItemAsCard({
    super.key,
    // Left
    //       Top
    //            String
    this.leftTopAsString,
    //            Widget
    this.leftTopAsWidget,

    //       Bottom
    //            String
    this.leftBottomAsString,
    //            Widget
    this.leftBottomAsWidget,

    // Right
    //       Top
    //            String
    this.rightTopAsString,
    //            Widget
    this.rightTopAsWidget,
    //            Amount
    this.rightTopAsAmount,

    //       Bottom
    //            String
    this.rightBottomAsString,
    //       Bottom
    //            Widget
    this.rightBottomAsWidget,
    //
    this.bottomBorder = true,
  });

  final bool bottomBorder;
  final String? leftBottomAsString;
  final Widget? leftBottomAsWidget;
  final String? leftTopAsString;
  final Widget? leftTopAsWidget;
  final String? rightBottomAsString;
  final Widget? rightBottomAsWidget;

  /// Amount shown in title size at the top right, when [rightTopAsWidget] is not given.
  final AmountModel? rightTopAsAmount;
  final String? rightTopAsString;
  final Widget? rightTopAsWidget;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              either(
                leftTopAsWidget,
                leftTopAsString,
                Theme.of(context).textTheme.titleMedium,
                TextAlign.left,
              ),
              either(
                leftBottomAsWidget,
                leftBottomAsString,
                adjustOpacityOfTextStyle(
                  Theme.of(context).textTheme.bodyMedium!,
                ),
                TextAlign.left,
              ),
            ],
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            either(
              rightTopAsWidget ??
                  (rightTopAsAmount == null
                      ? null
                      : WidgetFromData(amountModel: rightTopAsAmount!, size: DataWidgetSize.title)),
              rightTopAsString,
              Theme.of(context).textTheme.titleLarge,
              TextAlign.right,
            ),
            either(
              rightBottomAsWidget,
              rightBottomAsString,
              adjustOpacityOfTextStyle(Theme.of(context).textTheme.bodyMedium!),
              TextAlign.right,
            ),
          ],
        ),
      ],
    );
  }

  /// Returns widget [a] if condition is true, otherwise returns [b].
  Widget either(
    Widget? a,
    String? b,
    TextStyle? style,
    TextAlign? align,
  ) {
    if (a != null) {
      return a;
    }
    if (b != null) {
      return AnimatedOpacity(
        duration: const Duration(milliseconds: DurationInMs.slow),
        opacity: 1,
        child: Text(
          b,
          overflow: TextOverflow.ellipsis,
          style: style,
          textAlign: align,
        ),
      );
    }
    return const Text('');
  }
}
