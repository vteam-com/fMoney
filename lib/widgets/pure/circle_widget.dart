import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/dotted_border/dotted_border_widget.dart';

const double _borderSize = 2;
const List<double> _transparentDashPattern = <double>[4.0, 2.0];

/// A filled circle in a ring, dashed when the fill is transparent.
class MyCircle extends StatelessWidget {
  /// Creates a circle [size] wide filled with [colorFill].
  const MyCircle({
    required this.colorFill,
    required this.size,
    super.key,
    this.colorBorder,
  });

  /// Border color; defaults to the theme's outline color.
  final Color? colorBorder;
  final Color colorFill;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DottedBorderWidget(
      shape: DottedBorderShape.circle,
      dashPattern: colorFill == Colors.transparent ? _transparentDashPattern : null,
      color: colorBorder ?? getColorTheme(context).outline,
      strokeWidth: _borderSize,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: colorFill, shape: BoxShape.circle),
      ),
    );
  }
}
