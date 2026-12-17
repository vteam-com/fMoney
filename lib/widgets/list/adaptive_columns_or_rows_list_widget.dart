import 'package:flutter/foundation.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';
import 'package:money/widgets/list/list_item_footer_widget.dart';
import 'package:money/widgets/list/list_item_header_widget.dart';
import 'package:money/widgets/list/list_jump_bar_widget.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/widgets_domain/data_object_widget_builders_model.dart';

const double _minColumnLayoutWidth = 1500;

/// The least room in which columns fill the width instead of scrolling sideways at [_minColumnLayoutWidth]: what a list
/// gets in a window just wider than [Constants.screenWidthMedium] once the labeled navigation takes its share, so
/// lists fill exactly where they did when this was decided from the window.
const double _minColumnFillWidth = 1000;

/// A stateful widget for adaptive list columns or rows.
///
/// Creates a [ColumnWidthsNotifier] from [fieldDefinitions] and passes it to
/// the header, body, and footer so all three sections resize in lock-step.
class AdaptiveListColumnsOrRows extends StatefulWidget {
  const AdaptiveListColumnsOrRows({
    super.key,
    required this.list,
    required this.fieldDefinitions,
    required this.filters,
    required this.selectedItemsByUniqueId,
    required this.displayAsColumns,
    required this.listController,
    required this.widgetBuilders,
    this.showRightAdornment = true,
    this.sortByFieldIndex = 0,
    this.sortAscending = true,
    this.isMultiSelectionOn = false,
    this.onSelectionChanged,
    this.onContextMenu,
    this.onColumnHeaderTap,
    this.onColumnHeaderLongPress,
    this.onItemLongPress,
    this.getColumnFooterWidget,
    this.backgroundColorForHeaderFooter,
  });
  final Color? backgroundColorForHeaderFooter;
  final bool displayAsColumns;
  final FieldDefinitions fieldDefinitions;
  final FieldFilters filters;
  final Widget? Function(AnyField field)? getColumnFooterWidget;
  final bool isMultiSelectionOn;
  final List<DataObject> list;
  final ListController listController;
  final void Function(AnyField field)? onColumnHeaderLongPress;
  final void Function(int columnHeaderIndex)? onColumnHeaderTap;
  final ListItemContextMenuCallback? onContextMenu;
  final void Function(BuildContext context, int itemId)? onItemLongPress;
  final void Function(int uniqueId)? onSelectionChanged;
  final ValueNotifier<List<int>> selectedItemsByUniqueId;

  /// Controls whether right-side row adornments are rendered.
  final bool showRightAdornment;
  final bool sortAscending;
  final int sortByFieldIndex;

  /// Entity-specific cell and small-screen widget builders.
  final DataObjectWidgetBuilders widgetBuilders;
  @override
  State<AdaptiveListColumnsOrRows> createState() => _AdaptiveListColumnsOrRowsState();
}

/// State for [AdaptiveListColumnsOrRows].
class _AdaptiveListColumnsOrRowsState extends State<AdaptiveListColumnsOrRows> {
  late ColumnWidthsNotifier _columnWidths;

  /// Cached first row index of each initial letter of the sorted column.
  Map<String, int> _jumpLetterIndexes = <String, int>{};

  /// Inputs [_jumpLetterIndexes] was computed from: the list, the sorted field and the direction.
  (List<DataObject>, AnyField, bool)? _jumpLetterIndexesKey;

  /// Gives the jump bar access to the list body so it can scroll a row to the top.
  final GlobalKey<MyListViewState<DataObject>> _listViewKey = GlobalKey<MyListViewState<DataObject>>();
  @override
  void initState() {
    super.initState();
    _columnWidths = ColumnWidthsNotifier.fromFields(widget.fieldDefinitions);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreScrollPosition());
  }

  @override
  void dispose() {
    _columnWidths.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AdaptiveListColumnsOrRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.fieldDefinitions, widget.fieldDefinitions)) {
      _columnWidths.dispose();
      _columnWidths = ColumnWidthsNotifier.fromFields(widget.fieldDefinitions);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Column theContent = Column(
      children: <Widget>[
        // Header
        if (widget.displayAsColumns)
          MyListItemHeader<DataObject>(
            backgroundColor: _headerFooterColor,
            columns: widget.fieldDefinitions,
            filterOn: widget.filters,
            sortByColumn: widget.sortByFieldIndex,
            sortAscending: widget.sortAscending,
            columnWidths: _columnWidths,
            itemsAreAllSelected: widget.list.length == widget.selectedItemsByUniqueId.value.length,
            onSelectAll: widget.isMultiSelectionOn
                ? (bool selectAllRequested) {
                    widget.selectedItemsByUniqueId.value.clear();
                    if (selectAllRequested) {
                      for (final DataObject item in widget.list) {
                        widget.selectedItemsByUniqueId.value.add(item.uniqueId);
                      }
                    }
                    widget.onSelectionChanged?.call(-1);
                  }
                : null,
            onTap: (int index) => widget.onColumnHeaderTap?.call(index),
            onLongPress: (AnyField field) => widget.onColumnHeaderLongPress?.call(field),
          ),

        // The actual List
        Expanded(
          flex: 1,
          child: MyListView<DataObject>(
            key: _listViewKey,
            fields: widget.fieldDefinitions,
            list: widget.list,
            selectedItemIds: widget.selectedItemsByUniqueId,
            isMultiSelectionOn: widget.isMultiSelectionOn,
            showRightAdornment: widget.showRightAdornment,
            onSelectionChanged: widget.onSelectionChanged,
            displayAsColumn: widget.displayAsColumns,
            onLongPress: widget.onItemLongPress,
            onContextMenu: widget.onContextMenu,
            scrollController: widget.listController.scrollController,
            columnWidths: _columnWidths,
            widgetBuilders: widget.widgetBuilders,
          ),
        ),

        // Footer
        if (widget.displayAsColumns && widget.getColumnFooterWidget != null)
          MyListItemFooter<DataObject>(
            backgroundColor: _headerFooterColor,
            columns: widget.fieldDefinitions,
            multiSelectionOn: widget.isMultiSelectionOn,
            columnWidths: _columnWidths,
            getColumnFooterWidget: widget.getColumnFooterWidget!,
          ),
      ],
    );

    // Columns given little room scroll sideways at a readable width.
    final Widget content = widget.displayAsColumns
        ? LayoutBuilder(
            builder: (BuildContext _, BoxConstraints constraints) => constraints.maxWidth > _minColumnFillWidth
                ? theContent
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: _minColumnLayoutWidth, child: theContent),
                  ),
          )
        : theContent;

    // The jump bar sits outside the horizontal scroll so it stays visible,
    // and beside header, body and footer alike so their columns stay aligned.
    final AnyField? jumpField = _sortedJumpBarField();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: content),
        if (jumpField != null)
          ListJumpBar(
            firstIndexByLetter: _firstIndexByLetter(jumpField),
            onJump: (int index) => _listViewKey.currentState?.scrollIndexToTop(index),
          ),
      ],
    );
  }

  /// Returns the first row index of each initial letter of [field], recomputed only when the list, field or direction changes.
  Map<String, int> _firstIndexByLetter(AnyField field) {
    final (List<DataObject>, AnyField, bool) key = (widget.list, field, widget.sortAscending);
    if (_jumpLetterIndexesKey != key) {
      _jumpLetterIndexesKey = key;
      _jumpLetterIndexes = firstIndexByJumpLetter(
        widget.list.map(
          (DataObject row) => field.getJumpBarText(row) ?? field.getValueForDisplay(row)?.toString() ?? '',
        ),
      );
    }
    return _jumpLetterIndexes;
  }

  /// The color behind the header and footer: the one given, else the theme's low surface.
  Color get _headerFooterColor => widget.backgroundColorForHeaderFooter ?? getColorTheme(context).surfaceContainerLow;

  /// Puts a list recreated by a rebuild (an edit, a filter change) back where the user was, then brings the
  /// first selected row into view, which a new sort order may have moved.
  /// A list now too short to reach that offset, as after a narrowing filter, starts at the top instead.
  void _restoreScrollPosition() {
    final ScrollController controller = widget.listController.scrollController;
    if (!mounted || !controller.hasClients) {
      return;
    }
    final ScrollPosition position = controller.position;
    final double previousOffset = widget.listController.scrollPosition.value;
    if (previousOffset > 0 && previousOffset <= position.maxScrollExtent) {
      controller.jumpTo(previousOffset);
    }
    final List<int> selected = widget.selectedItemsByUniqueId.value;
    if (selected.isNotEmpty) {
      _listViewKey.currentState?.scrollToId(selected.first);
    }
  }

  /// Returns the field the list is sorted on when it supports the jump bar: a text column, or one with [Field.hasJumpBarText].
  AnyField? _sortedJumpBarField() {
    if (!isIndexInRange(widget.fieldDefinitions, widget.sortByFieldIndex)) {
      return null;
    }
    final AnyField field = widget.fieldDefinitions[widget.sortByFieldIndex];
    return field.hasJumpBarText || field.type == FieldType.text ? field : null;
  }
}
