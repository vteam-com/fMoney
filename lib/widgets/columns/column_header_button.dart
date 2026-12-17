import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/columns/column_cell_helper.dart';

/// Builds a column header button with optional sorting/filter indicators.
///
/// When [fixedWidth] is provided the button is wrapped in a [SizedBox] of that
/// width (for pixel-aligned layout); otherwise it is wrapped in an
/// [Expanded] with weight [flex] (for proportional flex layout).
Widget buildColumnHeaderButton({
  required BuildContext context,
  required String text,
  TextAlign textAlign = TextAlign.left,
  SortIndicator sortIndicator = SortIndicator.none,
  int flex = 1,
  bool hasFilters = false,
  VoidCallback? onPressed,
  VoidCallback? onLongPress,
  double? fixedWidth,
}) {
  return buildColumnCell(
    tooltip: '$text${SharedStrings.lineFeed}${_getTooltipText(sortIndicator, hasFilters)}'.trim(),
    fixedWidth: fixedWidth,
    flex: flex,
    onPressed: onPressed,
    onLongPress: onLongPress,
    child: _buildTextAndSortAndFilter(context, textAlign, text, _buildAdorners(sortIndicator, hasFilters)),
  );
}

/// Constrains the header label to the space left by its sort/filter adorners, aligned by [align]: a right-aligned
/// label takes all the room so it hugs the adorners on the right edge.
Widget _buildTextAndSortAndFilter(
  BuildContext context,
  TextAlign align,
  String text,
  Widget adorner,
) {
  final bool isRight = align == TextAlign.right || align == TextAlign.end;
  final bool isCenter = align == TextAlign.center;
  final Text label = Text(
    text,
    softWrap: false,
    textAlign: isRight ? TextAlign.right : (isCenter ? TextAlign.center : TextAlign.left),
    overflow: TextOverflow.clip,
    style: getTextTheme(context).labelSmall!.copyWith(color: getColorTheme(context).secondary),
  );
  return Row(
    mainAxisAlignment: isRight
        ? MainAxisAlignment.end
        : (isCenter ? MainAxisAlignment.center : MainAxisAlignment.start),
    children: <Widget>[
      if (isRight) Expanded(child: label) else Flexible(child: label),
      adorner,
    ],
  );
}

/// Builds the trailing adorners for a header cell.
Widget _buildAdorners(
  SortIndicator sortIndicator,
  bool hasFilters,
) {
  return Row(
    children: <Widget>[
      buildSortIconNameWidget(sortIndicator),
      _buildAdornerFoFilter(hasFilters),
    ],
  );
}

/// Builds a sort icon widget with optional rotation for ascending state.
Widget buildSortIconNameWidget(SortIndicator sortIndicator) {
  switch (sortIndicator) {
    case SortIndicator.sortAscending:
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationX(pi), // Rotate 180 degrees on both X and Y axes
        child: const Icon(
          CupertinoIcons.sort_down,
          size: SizeForIcon.medium,
        ), // Rotate 180 degrees for descending
      );
    case SortIndicator.sortDescending:
      return const Icon(CupertinoIcons.sort_down, size: SizeForIcon.medium);
    case SortIndicator.none:
      return const SizedBox();
  }
}

/// Builds the filter icon adorner when filtering is active.
Widget _buildAdornerFoFilter(bool filterOn) {
  if (filterOn) {
    return const Icon(CupertinoIcons.line_horizontal_3_decrease, size: SizeForIcon.medium);
  }
  return const SizedBox();
}

/// Builds tooltip text describing the current sorting and filtering state.
String _getTooltipText(SortIndicator sortIndicator, bool filterOn) {
  String tooltip = filterOn ? '${SharedStrings.labelFiltering}${SharedStrings.lineFeed}' : '';

  switch (sortIndicator) {
    case SortIndicator.sortAscending:
      tooltip += SharedStrings.labelSortingAscending;
    case SortIndicator.sortDescending:
      tooltip += SharedStrings.labelSortingDescending;
    case SortIndicator.none:
      break;
  }
  return tooltip;
}

enum SortIndicator { none, sortAscending, sortDescending }

/// Returns a SortIndicator based on current sort and target column.
SortIndicator getSortIndicator(
  int currentSort,
  int sortToMatch,
  bool ascending,
) {
  if (sortToMatch == currentSort) {
    return ascending ? SortIndicator.sortAscending : SortIndicator.sortDescending;
  }
  return SortIndicator.none;
}
