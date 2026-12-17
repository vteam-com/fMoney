import 'package:material_ui/material_ui.dart';

/// If the space for rendering the widget is too small this will scale the widget to fit
Widget scaleDown(
  Widget child, [
  AlignmentGeometry alignment = Alignment.center,
]) {
  return FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);
}
