import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/rectangle_widget.dart';

/// A stateless widget for my circle.
class MyCircle extends StatelessWidget {
  const MyCircle({
    required this.colorFill,
    required this.size,
    super.key,
    this.colorBorder,
    this.showBorder = false,
  });

  /// Border color; defaults to the theme's outline color.
  final Color? colorBorder;
  final Color colorFill;
  final bool showBorder;
  final double size;

  @override
  Widget build(BuildContext context) => MyRectangle(
    key: key,
    shape: BoxShape.circle,
    colorFill: colorFill,
    colorBorder: colorBorder,
    size: size,
    showBorder: showBorder,
  );
}
