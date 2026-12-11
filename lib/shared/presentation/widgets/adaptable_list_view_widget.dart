import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';
import 'package:multi_split_view/multi_split_view.dart';

export 'package:material_ui/material_ui.dart';

const double _zeroDouble = 0.0;
const double _sidePanelExpandedMinExtra = 100.0;

/// Height the list pane keeps above the side panel: its view header, column header and footer, and a few rows.
const double _listPaneMinHeight = 240;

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
    this.applySorting = true,
    this.showRightAdornment = false,
    this.onItemTap,
    this.onItemContextMenu,
    this.onColumnHeaderTap,
    this.onColumnHeaderLongPress,
    this.getColumnFooterWidget,
  });
  final bool applySorting;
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

  /// Controls whether right-side row adornments are rendered in this list.
  final bool showRightAdornment;
  final bool sortAscending;
  final int sortByFieldIndex;
  final Widget top;
  @override
  State<AdaptiveViewWithList> createState() => _AdaptiveViewWithListState();
}

class _AdaptiveViewWithListState extends State<AdaptiveViewWithList> {
  bool _isPersistingSidePanelHeight = false;
  final FocusNode _keyboardFocusNode = FocusNode();

  /// The tallest the side panel can be in the height the view has, so the list keeps [_listPaneMinHeight].
  double? _sidePanelMaxHeight;
  final MultiSplitViewController _splitController = MultiSplitViewController();
  @override
  void initState() {
    super.initState();

    // final double hightOfTopPanel = widget.preferences.sidePanelDistance;
    _splitController.areas = <Area>[
      Area(flex: 1),
      Area(
        size: PreferenceController.to.sidePanelHeight.toDouble(),
        min: Constants.sidePanelHeightWhenCollapsed.toDouble(),
      ),
    ];
    // start listening to user change
    _splitController.addListener(_rebuild);
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _splitController.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.applySorting) {
      MoneyObjects.sortList(
        widget.list,
        widget.fieldDefinitions,
        widget.sortByFieldIndex,
        widget.sortAscending,
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        _configureSplitPanelAreas(constraints.maxHeight);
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
                  return MultiSplitView(
                    controller: _splitController,
                    axis: Axis.vertical,
                    dividerBuilder: _buildSplitDivider,
                    builder: (BuildContext _, Area area) {
                      return area.index == 0 ? topSection(displayAsColumns) : widget.bottom;
                    },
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
            showRightAdornment: widget.showRightAdornment,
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

  /// Builds the draggable divider widget between the main list and side panel.
  Widget _buildSplitDivider(
    Axis axis,
    int index,
    bool resizable,
    bool dragging,
    bool highlighted,
    MultiSplitViewThemeData themeData,
  ) {
    keepUnused(axis, index, resizable, dragging);
    keepUnused(themeData);
    return ColoredBox(
      key: const Key('SidePanelSplitter'),
      color: highlighted ? ThemeController.to.primaryColor : Colors.transparent,
    );
  }

  /// Configures the split controller areas based on persisted side panel state, in a view [height] tall: the side
  /// panel never takes so much that the list above it cannot show its header, footer and a few rows.
  void _configureSplitPanelAreas(double height) {
    final double minSize = PreferenceController.to.isSidePanelExpanded
        ? Constants.sidePanelHeightWhenCollapsed + _sidePanelExpandedMinExtra
        : Constants.sidePanelHeightWhenCollapsed + _zeroDouble;
    final double targetSize = PreferenceController.to.isSidePanelExpanded
        ? PreferenceController.to.sidePanelHeight.toDouble()
        : Constants.sidePanelHeightWhenCollapsed.toDouble();
    // In a view too short for both, the side panel keeps its own minimum.
    final double? maxSize = height.isFinite
        ? math.max(minSize, height - _listPaneMinHeight - MultiSplitViewThemeData.defaultDividerThickness)
        : null;
    _sidePanelMaxHeight = maxSize;

    final Area panel = _splitController.areas[1];
    if (panel.min != minSize) {
      // The max goes first: the area refuses a max below its min, so it must not linger above the new min.
      panel.max = null;
      panel.min = minSize;
    }
    if (panel.max != maxSize) {
      panel.max = maxSize;
    }

    // The area clamps a size it is given, not the one it has when its max changes.
    final double size = maxSize == null ? targetSize : math.min(targetSize, maxSize);
    if (panel.size != size) {
      panel.size = size;
    }
  }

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

  /// Whether the side panel's [size] is its maximum, below the height the user picked.
  bool _isHeldAtMax(double size) {
    final double? max = _sidePanelMaxHeight;
    return max != null && size >= max && PreferenceController.to.sidePanelHeight > max;
  }

  /// Persists side panel size changes after the current frame.
  void _persistSidePanelHeightIfNeeded() {
    if (!mounted || _isPersistingSidePanelHeight || !PreferenceController.to.isSidePanelExpanded) {
      return;
    }

    final double? currentSize = _splitController.areas[1].size;
    if (currentSize == null) {
      return;
    }

    final int newHeight = currentSize.toInt();
    // A side panel held at its maximum by a short window keeps the height the user picked, for a taller window.
    if (PreferenceController.to.sidePanelHeight == newHeight || _isHeldAtMax(currentSize)) {
      return;
    }

    _isPersistingSidePanelHeight = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isPersistingSidePanelHeight = false;
      if (!mounted || !PreferenceController.to.isSidePanelExpanded) {
        return;
      }

      final double? scheduledSize = _splitController.areas[1].size;
      if (scheduledSize == null) {
        return;
      }

      final int scheduledHeight = scheduledSize.toInt();
      if (PreferenceController.to.sidePanelHeight != scheduledHeight && !_isHeldAtMax(scheduledSize)) {
        PreferenceController.to.sidePanelHeight = scheduledHeight;
      }
    });
  }

  /// Persists side panel size changes when rebuilding.
  void _rebuild() {
    _persistSidePanelHeightIfNeeded();
  }

  void _toggleSidePanel() {
    setState(() {
      PreferenceController.to.isSidePanelExpanded = !PreferenceController.to.isSidePanelExpanded;
    });
    HapticFeedback.lightImpact();
  }
}
