import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/components/filter_input_widget.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';
import 'package:money/widgets/list/multiple_selection_toggle_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';

/// Exports
export 'package:material_ui/material_ui.dart';
export 'package:money/widgets/pure/scale_down_widget.dart';

const int _zeroInt = 0;
const int _autoSubmitDisabled = -1;
const double _actionRowHeight = 40.0;
const double _filterWidth = 200.0;
const double _headerPadding = 8.0;
const double _headerSpacing = 10.0;

/// Corner radius of the banner that highlights the description.
const double _bannerRadius = 6.0;

/// Horizontal padding inside the description banner.
const double _bannerPaddingHorizontal = 8.0;

/// Vertical padding inside the description banner.
const double _bannerPaddingVertical = 2.0;

/// Gap between the banner's icon and its text.
const double _bannerIconGap = 4.0;

/// A widget that displays a header for a view.
///
/// This widget can display a title, description, item count, filter input,
/// clear filters button, and action buttons. It also supports multiple selection
/// and provides callbacks for various actions such as adding, merging, editing,
/// and deleting money objects.
class ViewHeader extends StatelessWidget {
  const ViewHeader({
    super.key,
    required this.title, // The title of the view.
    required this.itemCount, // The number of items in the view.
    required this.selectedItems, // A list of selected item indices.
    required this.description, // A description of the view.
    this.highlightDescription = false, // Shows the description as an info banner.
    this.textFilter = '', // The initial text for the filter input.
    this.onTextFilterChanged, // A callback for when the filter text changes.
    this.onClearAllFilters, // A callback for when the clear filters button is pressed.
    this.activeFilters = '', // The active filters, shown in the clear filters button tooltip.
    this.multipleSelection, // A flag indicating whether multiple selection is enabled.
    this.getActionButtons, // A callback that returns a list of action buttons.
    this.onScrollToTop, // scroll action - top
    this.onScrollToSelection, // scroll action - selection
    this.onScrollToBottom, // scroll action - bottom
    this.child, // An optional child widget to display in the header.
  });

  /// The active filters, one per line, listed under the clear filters button tooltip.
  final String activeFilters;
  final Widget? child;
  final String description;

  /// Creates a new instance of [ViewHeader].
  final List<Widget> Function(bool)? getActionButtons;

  /// Whether [description] says what a non-default list shows, and is shown as an info banner in the accent color.
  final bool highlightDescription;
  final num itemCount;
  final ViewHeaderMultipleSelection? multipleSelection;
  final void Function()? onClearAllFilters;
  final VoidCallback? onScrollToBottom;
  final VoidCallback? onScrollToSelection;
  final VoidCallback? onScrollToTop;
  final void Function(String)? onTextFilterChanged;
  final ValueNotifier<List<int>> selectedItems;
  final String textFilter;
  final String title;
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<int>>(
      valueListenable: selectedItems,
      builder:
          (
            BuildContext context,
            List<int> _,
            _,
            /*widget*/
          ) {
            return buildViewHeaderContainer(context, _buildContent(context));
          },
    );
  }

  /// Builds the container for the view header.
  static Widget buildViewHeaderContainer(BuildContext context, Widget child) {
    return Container(
      padding: const EdgeInsets.all(_headerPadding),
      decoration: BoxDecoration(color: getColorTheme(context).surfaceContainer),
      child: child,
    );
  }

  /// Builds the header content including title, action buttons, filters, and optional child.
  Widget _buildContent(BuildContext context) {
    final List<Widget> widgets = <Widget>[];

    widgets.add(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IntrinsicWidth(
            child: Row(
              children: <Widget>[
                ThreePartLabel(
                  text1: title,
                  text2: getIntAsText(itemCount.toInt()),
                ),
                if (onScrollToTop != null)
                  MyIconButton(
                    icon: Icons.first_page,
                    tooltip: SharedStrings.tooltipScrollToTop,
                    onPressed: onScrollToTop!,
                  ),
                if (onScrollToSelection != null)
                  MyIconButton(
                    icon: Icons.center_focus_strong,
                    tooltip: SharedStrings.tooltipScrollToSelection,
                    onPressed: onScrollToSelection!,
                  ),
                if (onScrollToBottom != null)
                  MyIconButton(
                    icon: Icons.last_page,
                    tooltip: SharedStrings.tooltipScrollToBottom,
                    onPressed: onScrollToBottom!,
                  ),
              ],
            ),
          ),
          IntrinsicWidth(
            child: highlightDescription
                ? _buildDescriptionBanner(context)
                : Text(
                    description,
                    style: getTextTheme(context).bodySmall!.copyWith(
                      color: getColorTheme(context).onSurfaceVariant,
                    ),
                  ),
          ),
        ],
      ),
    );

    if (multipleSelection != null || (getActionButtons != null)) {
      final List<Widget> listOfActionButtons = getActionButtons?.call(false) ?? <Widget>[];

      // Multiple-Selection
      if (multipleSelection != null) {
        listOfActionButtons.insert(
          _zeroInt,
          MultipleSelectionToggle(multipleSelection: multipleSelection),
        );
      }

      widgets.add(
        IntrinsicWidth(
          child: SizedBox(
            height: _actionRowHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: listOfActionButtons,
            ),
          ),
        ),
      );
    }

    if (child != null) {
      widgets.add(child!);
    }

    if (onTextFilterChanged != null) {
      widgets.add(
        SizedBox(
          width: _filterWidth,
          child: FilterInput(
            hintText: AppL10n.tr(AppTranslationKeys.filter),
            initialValue: textFilter,
            autoSubmitAfterSeconds: _autoSubmitDisabled,
            onChanged: (String text) {
              onTextFilterChanged!(text);
            },
          ),
        ),
      );
    }

    if (onClearAllFilters != null) {
      widgets.add(
        IconButton(
          icon: const Icon(Icons.filter_alt_off_outlined),
          tooltip: '${AppL10n.tr(AppTranslationKeys.clearFilters)}${SharedStrings.lineFeed}$activeFilters'.trim(),
          onPressed: onClearAllFilters,
        ),
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: _headerSpacing,
            runSpacing: _headerSpacing,
            alignment: WrapAlignment.spaceBetween,
            children: widgets,
          ),
        ),
      ],
    );
  }

  /// Builds [description] as an info banner in the accent color.
  Widget _buildDescriptionBanner(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final TextStyle style = getTextTheme(context).bodySmall!.copyWith(color: colors.onPrimaryContainer);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _bannerPaddingHorizontal, vertical: _bannerPaddingVertical),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(_bannerRadius),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, size: style.fontSize, color: colors.onPrimaryContainer),
          const SizedBox(width: _bannerIconGap),
          Text(description, style: style),
        ],
      ),
    );
  }
}
