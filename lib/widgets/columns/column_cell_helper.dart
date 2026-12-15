import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// A Material 3 [TextButton]'s minimum height before visual density and touch target adjust it.
const double _buttonBaseMinHeight = 40;

/// Horizontal padding inside every column cell.
const EdgeInsets _cellPadding = EdgeInsets.symmetric(horizontal: SizeForPadding.small);

/// Square-cornered style shared by tappable column cells.
final ButtonStyle _cellButtonStyle = ButtonStyle(
  shape: WidgetStateProperty.all<OutlinedBorder>(const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
  padding: WidgetStateProperty.all<EdgeInsetsGeometry>(_cellPadding),
);

/// Builds one list column header or footer cell around [child], sized to its column.
///
/// With [onPressed] or [onLongPress] it is a square-cornered [TextButton]; without, a plain cell
/// of the same padding and minimum height. [fixedWidth] sizes it for pixel-aligned layouts;
/// otherwise it takes a [flex] share of its row. A non-null [tooltip] shows on hover.
Widget buildColumnCell({
  required Widget child,
  String? tooltip,
  VoidCallback? onPressed,
  VoidCallback? onLongPress,
  double? fixedWidth,
  int flex = 1,
}) {
  final Widget content = onPressed == null && onLongPress == null
      ? Builder(
          builder: (BuildContext context) => ConstrainedBox(
            constraints: BoxConstraints(minHeight: _buttonMinHeight(Theme.of(context))),
            child: Padding(padding: _cellPadding, child: child),
          ),
        )
      // ignore: a11y_button - a list column cell, sized and aligned to its column
      : TextButton(style: _cellButtonStyle, onPressed: onPressed, onLongPress: onLongPress, child: child);
  final Widget cell = tooltip == null ? content : Tooltip(message: tooltip, child: content);
  if (fixedWidth != null) {
    return SizedBox(width: fixedWidth, child: cell);
  }
  return Expanded(flex: flex, child: cell);
}

/// Returns the height a [TextButton] takes at least in [theme], so a cell without actions is as tall as one with.
double _buttonMinHeight(ThemeData theme) {
  final double densityHeight = theme.visualDensity
      .effectiveConstraints(const BoxConstraints(minHeight: _buttonBaseMinHeight))
      .minHeight;
  return theme.materialTapTargetSize == MaterialTapTargetSize.padded
      ? max(densityHeight, kMinInteractiveDimension)
      : densityHeight;
}
