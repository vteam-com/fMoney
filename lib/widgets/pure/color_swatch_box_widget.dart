import 'package:flutter/widgets.dart';
import 'package:money/helpers/constants_helper.dart';

const double _swatchSize = 12;

/// A small rounded square of [color] followed by a gap, used as a key in chart legends and tooltips.
class ColorSwatchBox extends StatelessWidget {
  /// Creates a square of [color], or of [gradient] when given.
  const ColorSwatchBox(this.color, {super.key, this.gradient});

  /// The fill color of the square.
  final Color color;

  /// Fills the square instead of [color], such as with the stripes a chart draws a shape in.
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _swatchSize,
      height: _swatchSize,
      margin: const EdgeInsets.only(right: SizeForPadding.normal),
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(SizeForRadius.small),
      ),
    );
  }
}
