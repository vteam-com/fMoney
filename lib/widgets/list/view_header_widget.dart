import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/components/filter_input_widget.dart';
import 'package:money/widgets/components/info_banner_widget.dart';
import 'package:money/widgets/components/three_part_label_widget.dart';
import 'package:money/widgets/list/multiple_selection_toggle_widget.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';

/// Exports
export 'package:material_ui/material_ui.dart';
export 'package:money/widgets/pure/scale_down_widget.dart';

const int _zeroInt = 0;
const int _autoSubmitDisabled = -1;
const double _filterWidth = 200.0;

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
      padding: const EdgeInsets.all(SizeForPadding.normal),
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
        // Room between the scroll buttons' glass and the description
        spacing: SizeForPadding.small,
        children: <Widget>[
          // The scroll buttons go under the title when a narrow header has no room beside it
          Wrap(
            // Room between the count and the scroll buttons' glass, so the glass does not touch the text
            spacing: SizeForPadding.large,
            runSpacing: SizeForPadding.normal,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ThreePartLabel(
                text1: title,
                text2: getIntAsText(itemCount.toInt()),
              ),
              if (onScrollToTop != null || onScrollToSelection != null || onScrollToBottom != null)
                GlassGroup(
                  children: <Widget>[
                    if (onScrollToTop != null)
                      MyIconButton(
                        icon: CupertinoIcons.arrow_up_to_line,
                        tooltip: SharedStrings.tooltipScrollToTop,
                        onPressed: onScrollToTop!,
                      ),
                    if (onScrollToSelection != null)
                      MyIconButton(
                        icon: CupertinoIcons.scope,
                        tooltip: SharedStrings.tooltipScrollToSelection,
                        onPressed: onScrollToSelection!,
                      ),
                    if (onScrollToBottom != null)
                      MyIconButton(
                        icon: CupertinoIcons.arrow_down_to_line,
                        tooltip: SharedStrings.tooltipScrollToBottom,
                        onPressed: onScrollToBottom!,
                      ),
                  ],
                ),
            ],
          ),
          IntrinsicWidth(
            child: highlightDescription
                ? InfoBanner.note(description)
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

      if (listOfActionButtons.isNotEmpty) {
        widgets.add(GlassGroup(children: listOfActionButtons));
      }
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
        MyIconButton(
          icon: CupertinoIcons.line_horizontal_3_decrease_circle,
          tooltip: '${AppL10n.tr(AppTranslationKeys.clearFilters)}${SharedStrings.lineFeed}$activeFilters'.trim(),
          onPressed: onClearAllFilters,
        ),
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: SizeForPadding.normal,
            runSpacing: SizeForPadding.normal,
            alignment: WrapAlignment.spaceBetween,
            children: widgets,
          ),
        ),
      ],
    );
  }
}
