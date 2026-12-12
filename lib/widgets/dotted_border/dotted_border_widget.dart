import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dotted_border/dotted_border_painter.dart';

export 'package:money/widgets/dotted_border/dotted_border_painter.dart' show DottedBorderShape;

/// Paints a dashed outline behind [child], sized to the child plus [padding].
class DottedBorderWidget extends StatelessWidget {
  /// Creates a dashed outline around [child].
  const DottedBorderWidget({
    required this.child,
    required this.color,
    super.key,
    this.shape = DottedBorderShape.roundedRectangle,
    this.radius = Radius.zero,
    this.strokeWidth = 1,
    this.dashPattern = const <double>[3, 1],
    this.padding = EdgeInsets.zero,
  });

  /// The widget drawn on top of the outline.
  final Widget child;

  /// Stroke color of the outline.
  final Color color;

  /// Alternating dash and gap lengths; `null` draws a solid outline.
  final List<double>? dashPattern;

  /// Space between the outline and [child].
  final EdgeInsets padding;

  /// Corner radius, used only by [DottedBorderShape.roundedRectangle].
  final Radius radius;

  /// Outline shape.
  final DottedBorderShape shape;

  /// Stroke thickness of the outline.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DottedBorderPainter(
        color: color,
        dashPattern: dashPattern,
        radius: radius,
        shape: shape,
        strokeWidth: strokeWidth,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
