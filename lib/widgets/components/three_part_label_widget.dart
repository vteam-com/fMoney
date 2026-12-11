import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

const double _iconSlotWidth = 40;

/// A stateless widget for three part label.
class ThreePartLabel extends StatelessWidget {
  const ThreePartLabel({
    super.key,
    this.icon,
    this.text1 = '',
    this.text2 = '',
    this.small = false,
    this.isVertical = false,
  });

  final Widget? icon;
  final bool isVertical;
  final bool small;
  final String text1;
  final String text2;

  @override
  Widget build(BuildContext context) {
    return isVertical
        ? Column(children: <Widget>[renderText1(context), renderText2(context)])
        // Shrink-wrapped, the first text can give way where the width is bounded (a menu, in a longer language) and
        // still sizes to its content where it is not (a header row).
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Icon
              SizedBox(width: icon == null ? null : _iconSlotWidth, child: icon),
              // Text1 <space> Text2; no space before an empty second text
              Flexible(child: renderText1(context)),
              if (text2.isNotEmpty) ...<Widget>[gapHuge(), renderText2(context)],
            ],
          );
  }

  /// Renders the first text block with size-dependent styling.
  Widget renderText1(BuildContext context) {
    if (small) {
      return Text(text1, style: getTextTheme(context).labelLarge);
    } else {
      return Text(text1, style: getTextTheme(context).titleLarge);
    }
  }

  /// Renders the second text block with bodySmall styling.
  Widget renderText2(BuildContext context) {
    return Text(text2, style: getTextTheme(context).bodySmall);
  }
}
