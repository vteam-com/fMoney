import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/widgets/dialogs/mutation_type_display_helper.dart';
import 'package:money/widgets/list/column_resize_handle_widget.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';
import 'package:money/widgets/list/list_item.dart';
import 'package:money/widgets/widgets_domain/data_object_widget_builders_model.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const double _rowHeightColumn = 30;
const double _rowHeightCard = 85;

/// Called when the user right-clicks the row of [uniqueId] at [globalPosition], after it got selected.
typedef ListItemContextMenuCallback = void Function(BuildContext context, int uniqueId, Offset globalPosition);

/// A stateful widget for my list view.
class MyListView<T extends DataObject> extends StatefulWidget {
  const MyListView({
    required this.fields,
    required this.list,
    required this.selectedItemIds,
    required this.scrollController,
    required this.columnWidths,
    required this.widgetBuilders,
    super.key,
    this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.onContextMenu,
    this.displayAsColumn = true,
    this.showRightAdornment = true,
    this.onSelectionChanged,
    this.isMultiSelectionOn = false,
  });

  /// Shared column-width notifier for pixel-aligned resizable layout.
  ///
  /// The body rows use pixel widths derived from the notifier's ratios and
  /// drag events update the notifier so the header stays in sync.
  final ColumnWidthsNotifier columnWidths;
  final bool displayAsColumn;
  final FieldDefinitions fields;
  final bool isMultiSelectionOn;
  final List<T> list;
  final ListItemContextMenuCallback? onContextMenu;
  final void Function(BuildContext, int uniqueId)? onDoubleTap;
  final void Function(BuildContext, int uniqueId)? onLongPress;
  final void Function(int /* uniqueId */)? onSelectionChanged;
  final void Function(BuildContext, int uniqueId)? onTap;
  final ScrollController scrollController;
  final ValueNotifier<List<int>> selectedItemIds;

  /// Controls whether right-side row adornments are rendered.
  final bool showRightAdornment;

  /// Entity-specific cell and small-screen widget builders.
  final DataObjectWidgetBuilders widgetBuilders;
  @override
  State<MyListView<T>> createState() => MyListViewState<T>();
}

/// State for my list view.
class MyListViewState<T extends DataObject> extends State<MyListView<T>> {
  /// Cached result of the cap-flip scan; valid for the current list instance.
  bool? _flipRightAdornmentCapsCache;

  /// Keyboard focus of the whole list: rows are recycled as they scroll, so focus must not live on one of them.
  final FocusNode _focusNode = FocusNode(debugLabel: 'MyListView');

  /// On-screen height of one row: [_rowHeight] scaled by the app zoom, used by all scroll math.
  double _rowExtent = _rowHeightColumn;
  double _rowHeight = _rowHeightColumn;
  double padding = 0;
  @override
  void initState() {
    super.initState();
    widget.columnWidths.addListener(_onColumnWidthsChanged);
  }

  @override
  void dispose() {
    widget.columnWidths.removeListener(_onColumnWidthsChanged);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MyListView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.columnWidths != widget.columnWidths) {
      oldWidget.columnWidths.removeListener(_onColumnWidthsChanged);
      widget.columnWidths.addListener(_onColumnWidthsChanged);
    }
    if (!identical(oldWidget.list, widget.list)) {
      _flipRightAdornmentCapsCache = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextScaler textScaler = MediaQuery.textScalerOf(context);
    final bool flipRightAdornmentCaps = widget.showRightAdornment && _shouldFlipRightAdornmentCaps();

    if (widget.displayAsColumn) {
      _rowHeight = _rowHeightColumn;
      padding = SizeForPadding.normal;
    } else {
      _rowHeight = _rowHeightCard;
      padding = 0;
    }

    _rowExtent = textScaler.scale(_rowHeight);

    return Focus(
      focusNode: _focusNode,
      autofocus: !kIsWeb && widget.selectedItemIds.value.isNotEmpty,
      canRequestFocus: !kIsWeb,
      skipTraversal: kIsWeb,
      onKeyEvent: onListViewKeyEvent,
      child: ListView.builder(
        primary: false,
        scrollDirection: Axis.vertical,
        controller: widget.scrollController,
        itemCount: widget.list.length,
        itemExtent: _rowExtent,
        itemBuilder: (BuildContext context, int index) {
          final T itemInstance = getMoneyObjectFromIndex(index);
          final bool isLastItemOfTheList = (index == widget.list.length - 1);
          final bool isSelected = widget.selectedItemIds.value.contains(
            itemInstance.uniqueId,
          );
          final Color rightAdornmentColor = widget.showRightAdornment
              ? itemInstance.getRightAdornmentColor()
              : Colors.transparent;
          final bool rawTopCap = widget.showRightAdornment && itemInstance.getShowRightAdornmentTopCap();
          final bool rawBottomCap = widget.showRightAdornment && itemInstance.getShowRightAdornmentBottomCap();
          final bool showRightAdornmentTopCap = flipRightAdornmentCaps ? rawBottomCap : rawTopCap;
          final bool showRightAdornmentBottomCap = flipRightAdornmentCaps ? rawTopCap : rawBottomCap;
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.isMultiSelectionOn)
                  Checkbox(
                    value: isSelected,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          // selectedItem notifies onSelectionChanged itself
                          selectedItem(itemInstance.uniqueId);
                        }
                        if (value == false) {
                          widget.selectedItemIds.value.remove(
                            itemInstance.uniqueId,
                          );
                          widget.onSelectionChanged?.call(itemInstance.uniqueId);
                        }
                        _focusNode.requestFocus();
                      });
                    },
                  ),
                Expanded(
                  child: MyListItem(
                    onTap: () {
                      if (widget.selectedItemIds.value.contains(
                        itemInstance.uniqueId,
                      )) {
                        widget.selectedItemIds.value.remove(
                          itemInstance.uniqueId,
                        );
                      } else {
                        if (widget.isMultiSelectionOn == false) {
                          // single selection
                          widget.selectedItemIds.value.clear();
                        }
                        widget.selectedItemIds.value.add(itemInstance.uniqueId);
                      }
                      widget.onSelectionChanged?.call(itemInstance.uniqueId);

                      _focusNode.requestFocus();
                    },
                    onLongPress: () {
                      widget.onLongPress?.call(context, itemInstance.uniqueId);
                      _focusNode.requestFocus();
                    },
                    onContextMenu: widget.onContextMenu == null
                        ? null
                        : (Offset position) {
                            if (!widget.selectedItemIds.value.contains(itemInstance.uniqueId)) {
                              selectedItem(itemInstance.uniqueId);
                            }
                            widget.onContextMenu!(context, itemInstance.uniqueId, position);
                          },
                    isSelected: isSelected,
                    adornmentColor: itemInstance.mutation.getColor(context),
                    rightAdornmentColor: rightAdornmentColor,
                    showRightAdornmentTopCap: showRightAdornmentTopCap,
                    showRightAdornmentBottomCap: showRightAdornmentBottomCap,
                    child: LayoutBuilder(
                      builder: (BuildContext _, BoxConstraints constraints) {
                        return _buildListItemContent(
                          isSelected,
                          itemInstance,
                          isLastItemOfTheList,
                          constraints.maxWidth,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// return -1 if not found
  int getListIndexFromUniqueId(int uniqueId) {
    return widget.list.indexWhere(
      (T element) => element.uniqueId == uniqueId,
    );
  }

  /// don't make it flush to the top, we do this in order to give some clue that there's other item above,
  double getListOffsetOfItemIndex(int index) => index * _rowExtent;

  /// Returns the item at the specified [index].
  T getMoneyObjectFromIndex(int index) {
    return widget.list[index];
  }

  /// use this if total item count is known
  /// Returns the range of item indices currently visible in the viewport.
  NumRange indexOfItemsInView() {
    final int itemCount = widget.list.length;
    final double scrollOffset = widget.scrollController.position.pixels;
    final double viewportHeight = widget.scrollController.position.viewportDimension;
    final double scrollRange =
        widget.scrollController.position.maxScrollExtent - widget.scrollController.position.minScrollExtent;

    final int firstVisibleItemIndex = (scrollOffset / (scrollRange + viewportHeight) * itemCount).ceil();
    final int lastVisibleItemIndex = firstVisibleItemIndex + numberOfItemOnViewPort() - 1;

    return NumRange(min: firstVisibleItemIndex, max: lastVisibleItemIndex);
  }

  /// Moves the current selection by [incrementBy] and updates selection state.
  int moveCurrentSelection(int incrementBy) {
    int itemIdToSelect = -1;
    final int firstSelectedIndex = getListIndexFromUniqueId(
      widget.selectedItemIds.value.first,
    );
    if (firstSelectedIndex != -1) {
      final int newIndexToSelect = firstSelectedIndex + incrementBy; // go up
      if (isIndexInRange(widget.list, newIndexToSelect)) {
        final T itemFoundAtNewIndexPosition = widget.list[newIndexToSelect];
        itemIdToSelect = itemFoundAtNewIndexPosition.uniqueId;
      }
    } else {
      itemIdToSelect = widget.list.first.uniqueId;
    }

    scrollToId(itemIdToSelect);
    return itemIdToSelect;
  }

  /// Returns the number of items that fit within the current viewport height.
  int numberOfItemOnViewPort() {
    final double viewportHeight = widget.scrollController.position.viewportDimension;
    final int numberOfItemDisplayed = (viewportHeight / _rowExtent).floor();
    return numberOfItemDisplayed;
  }

  /// Handles key events for list navigation and selection.
  KeyEventResult onListViewKeyEvent(
    FocusNode _,
    KeyEvent event,
  ) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowUp:
          if (widget.selectedItemIds.value.isNotEmpty) {
            final int itemIdToSelect = moveCurrentSelection(-1);
            if (itemIdToSelect != -1) {
              selectedItem(itemIdToSelect);
            }
          }
          return KeyEventResult.handled;

        case LogicalKeyboardKey.arrowDown:
          if (widget.selectedItemIds.value.isNotEmpty) {
            final int itemIdToSelect = moveCurrentSelection(1);
            if (itemIdToSelect != -1) {
              selectedItem(itemIdToSelect);
            }
          }
          return KeyEventResult.handled;

        case LogicalKeyboardKey.home:
          final int idToSelect = widget.list.first.uniqueId;
          selectedItem(idToSelect);
          widget.scrollController.jumpTo(getListOffsetOfItemIndex(0));
          return KeyEventResult.handled;

        case LogicalKeyboardKey.end:
          final int idToSelect = widget.list.last.uniqueId;
          selectedItem(idToSelect);
          widget.scrollController.jumpTo(
            getListOffsetOfItemIndex(widget.list.length - 1),
          );
          return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  /// Scrolls so the item at [index] becomes the first visible row, or as close as the scroll range allows.
  void scrollIndexToTop(int index) {
    if (!widget.scrollController.hasClients || !isIndexInRange(widget.list, index)) {
      return;
    }
    final ScrollPosition position = widget.scrollController.position;
    widget.scrollController.jumpTo(
      (index * _rowExtent).clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  /// if the uniqueID is valid,
  /// if the index of this ID is valid
  /// if the item is not in view
  /// then and only then we scroll the item into view
  /// Scrolls to the item with the given [uniqueId] if valid.
  void scrollToId(int uniqueId) {
    if (-1 != uniqueId) {
      final int index = getListIndexFromUniqueId(uniqueId);
      scrollToIndex(index);
    }
  }

  /// Scrolls to the item at the specified [index] if in range.
  void scrollToIndex(int index) {
    if (!widget.scrollController.hasClients) {
      // not yet attached to a list
      return;
    }

    if (isIndexInRange(widget.list, index)) {
      final NumRange viewingIndexRange = indexOfItemsInView();
      if (isBetweenOrEqual(
        index,
        viewingIndexRange.min,
        viewingIndexRange.max,
      )) {
        // item is already on the screen
        // print('$index is range $viewingIndexRange');
      } else {
        // item is outside the view port list

        //print('$index is Out of range $viewingIndexRange -----------');

        // make the default scroll near the top
        late double desiredNewPosition;
        if (index == viewingIndexRange.min - 1) {
          // scroll up by one
          desiredNewPosition = widget.scrollController.offset - _rowExtent;
        } else {
          if (index == viewingIndexRange.max + 1) {
            desiredNewPosition = widget.scrollController.offset + _rowExtent;
          } else {
            desiredNewPosition = _rowExtent * index;
          }
        }
        final int numberOfItems = (desiredNewPosition / _rowExtent).floor();
        desiredNewPosition = numberOfItems * _rowExtent;

        //print('current offset ${_scrollController.offset}, requesting $desiredNewPosition for index $index');
        widget.scrollController.jumpTo(desiredNewPosition);
      }
    }
  }

  /// Selects the item with the given [uniqueId] and updates callbacks.
  void selectedItem(int uniqueId) {
    if (widget.isMultiSelectionOn == false) {
      // single selection so remove any other selection before selecting an item
      widget.selectedItemIds.value.clear();
    }

    // only add if not already there
    if (!widget.selectedItemIds.value.contains(uniqueId)) {
      widget.selectedItemIds.value.add(uniqueId);
      widget.onSelectionChanged?.call(uniqueId);
    }
  }

  /// Builds the list row content for either column view or compact small-screen view.
  Widget _buildListItemContent(
    bool isSelected,
    DataObject itemInstance,
    bool isLastItemOfTheList,
    double maxRowWidth,
  ) {
    return widget.displayAsColumn
        ? _buildResizableColumnsRow(itemInstance, maxRowWidth)
        : Container(
            padding: const EdgeInsets.all(SizeForPadding.normal),
            decoration: BoxDecoration(
              color: isSelected ? getColorTheme(context).primaryContainer : getColorTheme(context).surface,
              border: Border(
                bottom: BorderSide(
                  width: 1,
                  color: isLastItemOfTheList ? Colors.transparent : Theme.of(context).dividerColor,
                ),
              ),
            ),
            child: widget.widgetBuilders.buildSmallScreen(itemInstance),
          );
  }

  /// Builds one table row with draggable separators between columns.
  Widget _buildResizableColumnsRow(DataObject itemInstance, double maxRowWidth) {
    if (maxRowWidth <= 0) {
      return buildRowOfColumns(widget.fields, itemInstance, widget.widgetBuilders);
    }

    return Row(
      children: buildVisibleColumnCells(
        fields: widget.fields,
        ratios: widget.columnWidths.value,
        maxWidth: maxRowWidth,
        buildCell: (int fieldIndex, double width) => SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
            child: buildFieldCellWidget(itemInstance, widget.fields[fieldIndex], widget.widgetBuilders),
          ),
        ),
        buildGap: (int leftColumnPosition, double contentWidth) => ColumnResizeHandle(
          columnWidths: widget.columnWidths,
          leftColumnPosition: leftColumnPosition,
          contentWidth: contentWidth,
        ),
      ),
    );
  }

  /// Scans the list for the first top/bottom cap rows to decide cap flipping.
  ///
  /// Flipping happens when rows are shown in reverse chronological order: the
  /// payment boundary appears above the segment start, so top/bottom cap
  /// rendering must be swapped to keep markers anchored to visual boundaries.
  bool _computeShouldFlipRightAdornmentCaps() {
    int? firstTopCapIndex;
    int? firstBottomCapIndex;
    for (int i = 0; i < widget.list.length; i++) {
      final DataObject row = getMoneyObjectFromIndex(i);
      if (firstTopCapIndex == null && row.getShowRightAdornmentTopCap()) {
        firstTopCapIndex = i;
      }
      if (firstBottomCapIndex == null && row.getShowRightAdornmentBottomCap()) {
        firstBottomCapIndex = i;
      }
      if (firstTopCapIndex != null && firstBottomCapIndex != null) {
        break;
      }
    }
    if (firstTopCapIndex == null || firstBottomCapIndex == null) {
      return false;
    }
    return firstBottomCapIndex < firstTopCapIndex;
  }

  /// Triggers a rebuild when the shared notifier emits a new value.
  void _onColumnWidthsChanged() {
    setState(() {});
  }

  /// Returns true when right-adornment caps should be visually flipped.
  ///
  /// The O(n) scan result is cached per list instance so repeated rebuilds do
  /// not re-walk the whole list.
  bool _shouldFlipRightAdornmentCaps() {
    return _flipRightAdornmentCapsCache ??= _computeShouldFlipRightAdornmentCaps();
  }
}
