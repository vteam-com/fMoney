import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';

/// Rows in the list, many more than fit on screen.
const int _rowCount = 120;

/// Scroll offset the user left the list at.
const double _userOffset = 600;

/// Rows left after a filter narrows the list: fewer than [_userOffset] can scroll to.
const int _filteredRowCount = 20;

/// Returns [count] payees named `P000`, `P001`, ...
List<DataObject> _payees([int count = _rowCount]) => <DataObject>[
  for (int i = 0; i < count; i++)
    Payee()
      ..uniqueId = i + 1
      ..fieldName.value = 'P${i.toString().padLeft(3, '0')}',
];

/// Pumps [rowCount] rows under [key], as a view does when an edit or filter rebuilds it with a new key.
Future<void> _pumpList(
  WidgetTester tester,
  Key key,
  ListController listController,
  List<int> selectedIds, {
  int rowCount = _rowCount,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AdaptiveListColumnsOrRows(
          key: key,
          list: _payees(rowCount),
          fieldDefinitions: Payee.fieldsForColumnView.definitions,
          filters: FieldFilters(),
          selectedItemsByUniqueId: ValueNotifier<List<int>>(selectedIds),
          displayAsColumns: true,
          listController: listController,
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

  testWidgets('a list recreated by an edit keeps the scroll position', (WidgetTester tester) async {
    final ListController listController = ListController();
    await _pumpList(tester, const Key('before edit'), listController, <int>[]);
    listController.scrollController.jumpTo(_userOffset);
    await tester.pump();

    await _pumpList(tester, const Key('after edit'), listController, <int>[]);

    expect(listController.scrollController.offset, _userOffset);
    listController.dispose();
  });

  testWidgets('a list recreated by an edit brings the selected row back into view', (WidgetTester tester) async {
    final ListController listController = ListController();
    await _pumpList(tester, const Key('before edit'), listController, <int>[]);
    expect(find.text('P119'), findsNothing);

    // The edited row moved to the end of the list, as a new sort order may do.
    await _pumpList(tester, const Key('after edit'), listController, <int>[_rowCount]);

    expect(find.text('P119'), findsOneWidget);
    listController.dispose();
  });

  testWidgets('a list narrowed below the scroll position starts at the top', (WidgetTester tester) async {
    final ListController listController = ListController();
    await _pumpList(tester, const Key('before filter'), listController, <int>[]);
    listController.scrollController.jumpTo(_userOffset);
    await tester.pump();

    await _pumpList(tester, const Key('after filter'), listController, <int>[], rowCount: _filteredRowCount);

    expect(listController.scrollController.offset, 0);
    expect(find.text('P000').hitTestable(), findsOneWidget);
    listController.dispose();
  });
}
