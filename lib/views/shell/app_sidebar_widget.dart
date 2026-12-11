import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Width of the icons-only sidebar at 100% text scale.
const double _sidebarIconOnlyWidth = 40.0;

/// Widest the labeled sidebar grows at 100% text scale; longer labels end with an ellipsis.
const double _sidebarMaxWidth = 180.0;

/// Height of a sidebar row at 100% text scale.
const double _sidebarRowHeight = 28.0;

/// Apple's source list: one row per destination, the selected one on a rounded tinted background, straight on the
/// window's shell color, so the sidebar, the toolbar and the view headers read as one tinted background.
///
/// With [showLabels] on it is as wide as its longest label; off, it narrows to icons only. Its widths, rows and
/// icons follow the text scale. Each row keeps its tooltip either way.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.showLabels,
    required this.onSelected,
  });

  /// The destinations, top to bottom.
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
    final double maxWidth = scaler.scale(showLabels ? _sidebarMaxWidth : _sidebarIconOnlyWidth);
    return Padding(
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, minWidth: showLabels ? 0 : maxWidth),
        // A scrolling Column, not a ListView: lists of rows are the app's data lists, and tests find them as such.
        child: IntrinsicWidth(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int index = 0; index < items.length; index++)
                  _SidebarRow(
                    item: items[index],
                    isSelected: index == selectedIndex,
                    showLabel: showLabels,
                    onTap: () => onSelected(index),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of [AppSidebar].
class _SidebarRow extends StatelessWidget {
  const _SidebarRow({required this.item, required this.isSelected, required this.showLabel, required this.onTap});

  final bool isSelected;
  final MyNavigationItem item;
  final VoidCallback onTap;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final Color foreground = isSelected ? colors.onPrimary : colors.onSurface;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    return Tooltip(
      message: item.tooltip,
      child: Semantics(
        selected: isSelected,
        child: CupertinoButton(
          key: item.key,
          padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
          minimumSize: Size(0, scaler.scale(_sidebarRowHeight)),
          color: isSelected ? colors.primary : null,
          borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.normal)),
          onPressed: onTap,
          child: IconTheme.merge(
            data: IconThemeData(
              color: isSelected ? foreground : colors.primary,
              size: scaler.scale(SizeForIcon.medium),
            ),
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
    );
  }
}
