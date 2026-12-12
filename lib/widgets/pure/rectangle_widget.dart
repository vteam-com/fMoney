import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/dotted_border/dotted_border_widget.dart';

const double _defaultBorderSize = 2;
const List<double> _transparentDashPattern = <double>[4.0, 2.0];

/// A stateless widget for my rectangle.
class MyRectangle extends StatelessWidget {
  const MyRectangle({
    required this.size,
    required this.colorFill,
    super.key,
    this.colorBorder,
    this.shape = BoxShape.rectangle,
    this.borderSize = _defaultBorderSize,
  });

  final double borderSize;

  /// Border color; defaults to the theme's outline color.
  final Color? colorBorder;
  final Color colorFill;
  final BoxShape shape;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DottedBorderWidget(
      shape: DottedBorderShape.circle,
      dashPattern: colorFill == Colors.transparent ? _transparentDashPattern : null,
      color: colorBorder ?? getColorTheme(context).outline,
      strokeWidth: borderSize,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: colorFill, shape: shape),
      ),
    );
  }
}
