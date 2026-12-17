import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/pure/grabber_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

export 'package:material_ui/material_ui.dart';

const double _sidePanelExpandedMinExtra = 100.0;

/// Height the list pane keeps above the side panel: its view header, column header and footer, and a few rows.
const double _listPaneMinHeight = 240;

/// Gap between the list and the side panel, the same as the panel's inset from the window's sides and bottom.
const double _gapAboveSidePanel = SizeForPadding.normal;

/// A stateful widget for adaptive view with list.
class AdaptiveViewWithList extends StatefulWidget {
  const AdaptiveViewWithList({
    super.key,
    required this.top,
    required this.list,
    required this.bottom,
    required this.fieldDefinitions,
    required this.filters,
    required this.selectedItemsByUniqueId,
    required this.onSelectionChanged,
    required this.isMultiSelectionOn,
    required this.listController,
    this.flexBottom = 1,
    this.sortByFieldIndex = 0,
    this.sortAscending = true,
    this.onItemTap,
    this.onItemContextMenu,
    this.onColumnHeaderTap,
    this.onColumnHeaderLongPress,
    this.getColumnFooterWidget,
  });
  final Widget bottom;
  final FieldDefinitions fieldDefinitions;
  final FieldFilters filters;
  final int flexBottom;
  final Widget? Function(AnyField field)? getColumnFooterWidget;
  final bool isMultiSelectionOn;
  final List<DataObject> list;
  final ListController listController;
  final void Function(AnyField field)? onColumnHeaderLongPress;
  final void Function(int columnHeaderIndex)? onColumnHeaderTap;

  /// Called when the user right-clicks a row.
  final ListItemContextMenuCallback? onItemContextMenu;
  final void Function(BuildContext, int)? onItemTap;
  final void Function(int) onSelectionChanged;
  final ValueNotifier<List<int>> selectedItemsByUniqueId;

  final bool sortAscending;
  final int sortByFieldIndex;
  final Widget top;
  @override
  State<AdaptiveViewWithList> createState() => _AdaptiveViewWithListState();
}

class _AdaptiveViewWithListState extends State<AdaptiveViewWithList> {
  /// The side panel height while the user drags its grabber, null otherwise.
  double? _dragHeight;

  /// True while the pointer hovers the grabber.
  bool _isGrabberHovered = false;

  final FocusNode _keyboardFocusNode = FocusNode();

  /// The side panel height of the last layout, where a drag starts from.
  double _sidePanelHeight = Constants.sidePanelHeightWhenCollapsed.toDouble();

  /// The tallest the side panel can be in the last layout, so the list keeps [_listPaneMinHeight].
  double _sidePanelMaxHeight = double.infinity;

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    MoneyObjects.sortList(
      widget.list,
      widget.fieldDefinitions,
      widget.sortByFieldIndex,
      widget.sortAscending,
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _sidePanelHeight = _sidePanelHeightIn(constraints.maxHeight);
        final bool displayAsColumns = context.isWidthSmall == false;

        return Focus(
          focusNode: _keyboardFocusNode,
          // On web, route/view focus can be requested before the list is laid
          // out, which trips focus traversal assertions.
          autofocus: !kIsWeb,
          onKeyEvent: _handleKeyboardShortcuts,
          child: ValueListenableBuilder<List<int>>(
            valueListenable: widget.selectedItemsByUniqueId,
            builder:
                (
                  BuildContext _,
                  List<int> selectedItems,
                  _,
                ) {
                  keepUnused(selectedItems);
                  return Column(
                    children: <Widget>[
                      Expanded(child: topSection(displayAsColumns)),
                      const SizedBox(height: _gapAboveSidePanel),
                      SizedBox(
                        height: _sidePanelHeight,
                        // The grabber sits inside the top of the panel, in the room the panel keeps for it.
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(child: widget.bottom),
                            Positioned(top: 0, left: 0, right: 0, child: _buildGrabber()),
                          ],
                        ),
                      ),
                    ],
                  );
                },
          ),
        );
      },
    );
  }

  /// Builds the top section widget containing title and content.
  Widget topSection(bool displayAsColumns) {
    return Column(
      children: <Widget>[
        // Top - Title area
        widget.top,

        // Middle
        Expanded(
          child: AdaptiveListColumnsOrRows(
            // List of Money Object instances
            list: widget.list,
            fieldDefinitions: widget.fieldDefinitions,
            filters: widget.filters,
            sortByFieldIndex: widget.sortByFieldIndex,
            sortAscending: widget.sortAscending,
            listController: widget.listController,
            widgetBuilders: entityWidgetBuilders,

            // Display as Cards or Columns
            // On small device you can display rows a Cards instead of Columns
            displayAsColumns: displayAsColumns,
            showRightAdornment: false,
            onColumnHeaderTap: widget.onColumnHeaderTap,
            onColumnHeaderLongPress: widget.onColumnHeaderLongPress,
            getColumnFooterWidget: widget.getColumnFooterWidget,

            // Selection
            onItemTap: widget.onItemTap,
            selectedItemsByUniqueId: widget.selectedItemsByUniqueId,
            isMultiSelectionOn: widget.isMultiSelectionOn,
            onSelectionChanged: widget.onSelectionChanged,
            onContextMenu: widget.onItemContextMenu,
          ),
        ),
      ],
    );
  }

  /// Builds the side panel's grabber: tap it to expand or collapse the panel, drag it to resize the panel.
  Widget _buildGrabber() {
    return Semantics(
      key: const Key('SidePanelSplitter'),
      button: true,
      label: AppL10n.tr(AppTranslationKeys.sidePanelExpandCollapseTooltip),
      onTap: _toggleSidePanel,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeRow,
        onEnter: (_) => setState(() => _isGrabberHovered = true),
        onExit: (_) => setState(() => _isGrabberHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // The panel follows the whole drag, its first pixels included, so it stays under the pointer.
          dragStartBehavior: DragStartBehavior.down,
          onTap: _toggleSidePanel,
          onVerticalDragStart: (_) => setState(() => _dragHeight = _sidePanelHeight),
          onVerticalDragUpdate: _onGrabberDragged,
          onVerticalDragEnd: (_) => _onGrabberReleased(),
          child: Grabber(highlighted: _isGrabberHovered || _dragHeight != null),
        ),
      ),
    );
  }

  /// The lowest a side panel can be expanded.
  double get _expandedMinHeight => Constants.sidePanelHeightWhenCollapsed + _sidePanelExpandedMinExtra;

  /// Handles keyboard shortcuts that toggle the side panel.
  KeyEventResult _handleKeyboardShortcuts(FocusNode _, KeyEvent event) {
    if (event is KeyDownEvent) {
      // F9 shortcut
      if (event.logicalKey == LogicalKeyboardKey.f9) {
        _toggleSidePanel();
        return KeyEventResult.handled;
      }

      // Command+J for macOS or Ctrl+J for Windows/Linux
      if (event.logicalKey == LogicalKeyboardKey.keyJ &&
          (Platform.isMacOS ? HardwareKeyboard.instance.isMetaPressed : HardwareKeyboard.instance.isControlPressed)) {
        _toggleSidePanel();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// Follows the pointer: dragging the grabber up makes the side panel taller.
  void _onGrabberDragged(DragUpdateDetails details) {
    final double dragged = (_dragHeight ?? _sidePanelHeight) - details.delta.dy;
    // Held within its limits, so dragging back past one moves it at once.
    setState(() => _dragHeight = dragged.clamp(Constants.sidePanelHeightWhenCollapsed.toDouble(), _sidePanelMaxHeight));
  }

  /// Settles the side panel where the user let go of its grabber, like a sheet on its detents: below halfway between
  /// collapsed and the lowest expanded height it collapses; otherwise it expands at that height, which is remembered.
  void _onGrabberReleased() {
    final double dragged = _dragHeight ?? _sidePanelHeight;
    final double halfway = (Constants.sidePanelHeightWhenCollapsed + _expandedMinHeight) / 2;
    final bool expand = dragged >= halfway;
    if (expand) {
      PreferenceController.to.sidePanelHeight = math.max(dragged, _expandedMinHeight).toInt();
    }
    setState(() => _dragHeight = null);
    PreferenceController.to.isSidePanelExpanded = expand;
  }

  /// The side panel's height in a view [height] tall: the height being dragged, else the one the user picked when
  /// expanded; never so tall that the list above it cannot show its header, footer and a few rows.
  double _sidePanelHeightIn(double height) {
    final double collapsed = Constants.sidePanelHeightWhenCollapsed.toDouble();
    final bool isExpanded = PreferenceController.to.isSidePanelExpanded;
    final double target = _dragHeight ?? (isExpanded ? PreferenceController.to.sidePanelHeight.toDouble() : collapsed);
    // While dragged it follows the pointer down to collapsed, so the user sees where it will settle.
    final double minSize = isExpanded && _dragHeight == null ? _expandedMinHeight : collapsed;
    // In a view too short for both, the side panel keeps its own minimum.
    _sidePanelMaxHeight = height.isFinite
        ? math.max(minSize, height - _listPaneMinHeight - _gapAboveSidePanel)
        : double.infinity;
    return target.clamp(minSize, _sidePanelMaxHeight);
  }

  /// Expands a collapsed side panel, or collapses an expanded one.
  void _toggleSidePanel() {
    setState(() {
      PreferenceController.to.isSidePanelExpanded = !PreferenceController.to.isSidePanelExpanded;
    });
    HapticFeedback.lightImpact();
  }
}
