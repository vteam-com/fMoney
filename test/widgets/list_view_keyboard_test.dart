import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';
import 'package:money/widgets/list/list_view.dart';

const int _rowCount = 200;
const int _arrowPresses = 150;

/// Height of one list row.
const double _rowHeight = 30;

/// Returns [count] payees named "Payee 0", "Payee 1"..., each with its index as id.
List<Payee> _payees(int count) => List<Payee>.generate(
  count,
  (int index) => Payee()
    ..uniqueId = index
    ..fieldName.value = 'Payee $index',
);

/// Pumps a list of [payees] in a window [width] wide, with [selectedIds] selected.
Future<void> _pumpList(
  WidgetTester tester,
  List<Payee> payees,
  ValueNotifier<List<int>> selectedIds,
  ScrollController scrollController, {
  double width = 800,
}) async {
  tester.view.physicalSize = Size(width, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MyListView<Payee>(
          fields: Payee.fieldsForColumnView.definitions,
          list: payees,
          selectedItemIds: selectedIds,
          scrollController: scrollController,
          columnWidths: ColumnWidthsNotifier.fromFields(Payee.fieldsForColumnView.definitions),
          widgetBuilders: entityWidgetBuilders,
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUp(() {
    DataFileController.instance = DataFileController();
    Data().clearExistingData();
  });

  tearDown(() {
    Data().clearExistingData();
    DataFileController.instance = null;
  });

  testWidgets('arrow keys keep moving the selection after the first selected row scrolls out of the list', (
    WidgetTester tester,
  ) async {
    final List<Payee> payees = List<Payee>.generate(
      _rowCount,
      (int index) => Payee()
        ..uniqueId = index
        ..fieldName.value = 'Payee $index',
    );
    final ValueNotifier<List<int>> selectedIds = ValueNotifier<List<int>>(<int>[0]);
    final ScrollController scrollController = ScrollController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyListView<Payee>(
            fields: Payee.fieldsForColumnView.definitions,
            list: payees,
            selectedItemIds: selectedIds,
            scrollController: scrollController,
            columnWidths: ColumnWidthsNotifier.fromFields(Payee.fieldsForColumnView.definitions),
            widgetBuilders: entityWidgetBuilders,
          ),
        ),
      ),
    );
    await tester.pump();

    for (int press = 0; press < _arrowPresses; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    expect(selectedIds.value, <int>[_arrowPresses]);

    for (int press = 0; press < _arrowPresses; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
    }
    expect(selectedIds.value, <int>[0]);

    scrollController.dispose();
    selectedIds.dispose();
  });

  testWidgets('End selects and scrolls to the last row, Home back to the first, in a wide and a narrow window', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[800, 360]) {
      final ValueNotifier<List<int>> selectedIds = ValueNotifier<List<int>>(<int>[3]);
      final ScrollController scrollController = ScrollController();
      await _pumpList(tester, _payees(_rowCount), selectedIds, scrollController, width: width);

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(selectedIds.value, <int>[_rowCount - 1]);
      expect(scrollController.offset, greaterThan(0));
      expect(find.text('Payee ${_rowCount - 1}'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(selectedIds.value, <int>[0]);
      expect(scrollController.offset, 0);
      expect(find.text('Payee 0'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      scrollController.dispose();
      selectedIds.dispose();
    }
  });

  testWidgets('an arrow key selects the first row when the selected item is no longer listed', (
    WidgetTester tester,
  ) async {
    final List<Payee> payees = _payees(5);
    // The selected payee was filtered out of the list
    final ValueNotifier<List<int>> selectedIds = ValueNotifier<List<int>>(<int>[99]);
    final ScrollController scrollController = ScrollController();
    await _pumpList(tester, payees, selectedIds, scrollController);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();

    expect(selectedIds.value, <int>[0]);
    expect(scrollController.offset, lessThan(_rowHeight));
    scrollController.dispose();
    selectedIds.dispose();
  });
}
