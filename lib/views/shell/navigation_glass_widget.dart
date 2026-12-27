import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/glass_knob_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Width of an icons-only row at 100% text scale.
const double _iconOnlyWidth = 40.0;

/// Widest a labeled row grows at 100% text scale; longer labels end with an ellipsis.
const double _labeledMaxWidth = 180.0;

/// Height of a vertical row at 100% text scale: Apple's compact source-list row, used when height is short.
const double _rowMinHeight = 28.0;

/// Tallest a vertical row grows at 100% text scale, Apple's roomier sidebar row, and the height of the horizontal bar.
const double _rowMaxHeight = 40.0;

/// Icon size of the horizontal bar, Apple's tab bar size; the vertical list uses the app's medium icon size.
const double _tabIconSize = 24.0;

/// Room between the glass's rim and its rows.
const double _glassInset = SizeForPadding.small;

/// The app's main navigation on Liquid Glass, the same in every layout: a full-height glass panel of rows down the
/// side when [axis] is vertical, a floating glass capsule of icons along the bottom when horizontal. Every row is
/// an accent-colored icon (with its label when [showLabels]) and the current one sits on an accent capsule, as the
/// picked segment of the app's segmented control does.
///
/// Vertically, the list stays anchored at the top, like Apple's, and its rows share the height it gets: compact
/// when the window is short (scrolling if they still do not fit), roomier when it is tall. With [showLabels] the
/// panel is as wide as its longest label; off, it narrows to icons only. Sizes follow the text scale, and each row
/// keeps its tooltip either way.
class NavigationGlass extends StatelessWidget {
  const NavigationGlass({
    super.key,
    required this.axis,
    required this.items,
    required this.selectedIndex,
    required this.showLabels,
    required this.onSelected,
  });

  /// Whether the rows run down the side (vertical) or along the bottom (horizontal).
  final Axis axis;

  /// The destinations, in order.
  final List<MyNavigationItem> items;

  /// Called with the position of the row the user picks.
  final ValueChanged<int> onSelected;

  /// Position of the highlighted row, or null when the current view has none.
  final int? selectedIndex;

  /// Whether rows show their label next to the icon.
  final bool showLabels;
  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: axis == Axis.vertical ? _buildPanel(scaler) : _buildCapsule(),
    );
  }

  /// Builds the horizontal capsule: the icons side by side, sharing its width. Its sizes ignore the text scale, as
  /// Apple's tab bar does, so every icon fits a phone's width.
  Widget _buildCapsule() {
    return LiquidGlass(
      radius: SizeForRadius.capsule,
      child: Padding(
        padding: const EdgeInsets.all(_glassInset),
        child: Row(
          children: <Widget>[
            for (int index = 0; index < items.length; index++)
              Expanded(
                child: _buildRow(index, height: _rowMaxHeight, iconSize: _tabIconSize),
              ),
          ],
        ),
      ),
    );
  }

  /// Builds the vertical panel: rows sharing its height, top-anchored, its corners concentric with theirs.
  Widget _buildPanel(TextScaler scaler) {
    final double maxWidth = scaler.scale(showLabels ? _labeledMaxWidth : _iconOnlyWidth);
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double rowHeight = _rowHeight(scaler, constraints.maxHeight - 2 * _glassInset, items.length);
        return LiquidGlass(
          radius: rowHeight / glassControlHalf + _glassInset,
          child: Padding(
            padding: const EdgeInsets.all(_glassInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth, minWidth: showLabels ? 0 : maxWidth),
              // A scrolling Column, not a ListView: lists of rows are the app's data lists, and tests find them as such.
              child: IntrinsicWidth(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int index = 0; index < items.length; index++)
                        _buildRow(index, height: rowHeight, iconSize: scaler.scale(SizeForIcon.medium)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Builds the row of the item at [index], [height] tall with its icon [iconSize] wide.
  Widget _buildRow(int index, {required double height, required double iconSize}) {
    return _NavigationRow(
      item: items[index],
      isSelected: index == selectedIndex,
      showLabel: showLabels,
      height: height,
      iconSize: iconSize,
      onTap: () => onSelected(index),
    );
  }
}

/// Returns the height of each of [rowCount] rows sharing [availableHeight]: between Apple's compact source-list row
/// and its roomier sidebar row, both scaled by [scaler].
double _rowHeight(TextScaler scaler, double availableHeight, int rowCount) {
  return (availableHeight / rowCount).clamp(scaler.scale(_rowMinHeight), scaler.scale(_rowMaxHeight));
}

/// One row of [NavigationGlass]: the item's icon, and label when [showLabel], on an accent capsule when selected.
class _NavigationRow extends StatelessWidget {
  const _NavigationRow({
    required this.item,
    required this.isSelected,
    required this.showLabel,
    required this.height,
    required this.iconSize,
    required this.onTap,
  });

  /// Height of the row, already scaled for the text size.
  final double height;

  /// Size of the icon, already scaled for the text size.
  final double iconSize;
  final bool isSelected;
  final MyNavigationItem item;
  final VoidCallback onTap;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final ({Color background, Color foreground}) selection = selectedItemColors(context);
    final Color foreground = isSelected ? selection.foreground : colors.onSurface;
    return Tooltip(
      message: item.tooltip,
      child: Semantics(
        selected: isSelected,
        child: CupertinoButton(
          key: item.key,
          padding: EdgeInsets.zero,
          minimumSize: Size(0, height),
          onPressed: onTap,
          child: Stack(
            children: <Widget>[
              if (isSelected) Positioned.fill(child: GlassKnob(isGlass: false, color: selection.background)),
              Padding(
                // Icons alone are centered, so they need no room on their sides in a narrow slot.
                padding: EdgeInsets.symmetric(horizontal: showLabel ? SizeForPadding.normal : 0),
                child: SizedBox(
                  height: height,
                  child: IconTheme.merge(
                    data: IconThemeData(color: isSelected ? foreground : colors.primary, size: iconSize),
                    child: Row(
                      mainAxisAlignment: showLabel ? MainAxisAlignment.start : MainAxisAlignment.center,
                      children: <Widget>[
                        item.icon,
                        if (showLabel) ...<Widget>[
                          gapNormal(),
                          Expanded(
                            child: Text(
                              item.label,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: foreground, fontSize: SizeForText.medium),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
