import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/presentation/widgets/adaptable_list_view_widget.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/list/view_header_widget.dart';

/// Interacts with money object views through rendered widgets, without accessing State.
extension MoneyObjectsViewTestHelper on WidgetTester {
  /// Returns the main list configuration under the view of type [T].
  AdaptiveViewWithList moneyObjectsList<T extends Widget>() =>
      widget<AdaptiveViewWithList>(find.descendant(of: find.byType(T), matching: find.byType(AdaptiveViewWithList)));

  /// Selects the item with [uniqueId] by tapping its row in the main list.
  Future<void> selectMoneyObject<T extends Widget>(int uniqueId) async {
    final List<DataObject> items = listItems<T>();
    final int index = items.indexWhere((DataObject item) => item.uniqueId == uniqueId);
    if (index == -1) {
      throw StateError('Item with uniqueId=$uniqueId not found in list of ${items.length} items');
    }
    final Finder mainList = find.descendant(of: find.byType(T), matching: find.byType(MyListView<DataObject>));
    final Finder row = find.descendant(
      of: mainList,
      matching: find.byWidgetPredicate((Widget widget) => widget is IndexedSemantics && widget.index == index),
    );
    await ensureVisible(row);
    await tap(row);
    await pumpAndSettle();
  }

  /// Gets the selected item IDs from the rendered header, including empty lists.
  List<int> selectedIds<T extends Widget>() =>
      widget<ViewHeader>(find.descendant(of: find.byType(T), matching: find.byType(ViewHeader))).selectedItems.value;

  /// Gets the items supplied to the main list, or none when its empty state is shown.
  List<DataObject> listItems<T extends Widget>() {
    final Finder list = find.descendant(of: find.byType(T), matching: find.byType(AdaptiveViewWithList));
    if (list.evaluate().isEmpty) {
      final ViewHeader header = widget<ViewHeader>(
        find.descendant(of: find.byType(T), matching: find.byType(ViewHeader)),
      );
      expect(header.itemCount, 0);
      return <DataObject>[];
    }
    return widget<AdaptiveViewWithList>(list).list;
  }

  /// Gets the number of items in the list.
  int listLength<T extends Widget>() => listItems<T>().length;

  /// Gets the configuration supplied to the rendered side panel.
  SidePanelSupport getSidePanelSupport<T extends Widget>() =>
      widget<SidePanel>(find.descendant(of: find.byType(T), matching: find.byType(SidePanel))).sidePanelSupport;
}
