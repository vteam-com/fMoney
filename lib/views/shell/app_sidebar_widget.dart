import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

const double _sidebarIconOnlyWidth = 56.0;
const double _sidebarWidth = 180.0;
const double _sidebarRowHeight = 32.0;

/// A macOS-style source list: one row per destination, the selected one on a rounded tinted background.
///
/// With [showLabels] off it narrows to icons only; each row keeps its tooltip either way.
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
    final ColorScheme colors = getColorTheme(context);
    return Container(
      width: showLabels ? _sidebarWidth : _sidebarIconOnlyWidth,
      decoration: BoxDecoration(
        // The window's shell color, shared with the toolbar
        color: Theme.of(context).appBarTheme.backgroundColor,
        border: Border(right: BorderSide(color: colors.outlineVariant, width: 0)),
      ),
      // A scrolling Column, not a ListView: lists of rows are the app's data lists, and tests find them as such.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SizeForPadding.normal),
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
    return Tooltip(
      message: item.tooltip,
      child: Semantics(
        selected: isSelected,
        child: CupertinoButton(
          key: item.key,
          padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
          minimumSize: const Size(0, _sidebarRowHeight),
          color: isSelected ? colors.primary : null,
          borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.normal)),
          onPressed: onTap,
          child: IconTheme.merge(
            data: IconThemeData(color: isSelected ? foreground : colors.primary, size: SizeForIcon.medium),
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
