import 'package:flutter/widgets.dart';
import 'package:money/helpers/constants_helper.dart';

const double _swatchSize = 12;

/// A small rounded square of [color] followed by a gap, used as a key in chart legends and tooltips.
class ColorSwatchBox extends StatelessWidget {
  const ColorSwatchBox(this.color, {super.key});

  /// The fill color of the square.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _swatchSize,
      height: _swatchSize,
      margin: const EdgeInsets.only(right: SizeForPadding.normal),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(SizeForRadius.small)),
    );
  }
}
