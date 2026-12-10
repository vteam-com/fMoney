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
}
