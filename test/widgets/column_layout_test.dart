import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/columns/column_header_button.dart';
import 'package:money/widgets/list/column_resize_handle_widget.dart';
import 'package:money/widgets/list/column_selection_checkbox_widget.dart';
import 'package:money/widgets/list/column_widths_notifier.dart';
import 'package:money/widgets/list/list_item.dart';
import 'package:money/widgets/list/list_item_footer_widget.dart';
import 'package:money/widgets/list/list_item_header_widget.dart';
import 'package:money/widgets/list/list_view.dart';
import 'package:money/widgets/widgets_domain/data_object_widget_builders_model.dart';

import '../helpers/test_fixtures_helper.dart';

/// Minimal row for the list body.
class _Row extends DataObject {
  int _id = 1;

  @override
  int get uniqueId => _id;

  @override
  set uniqueId(int value) => _id = value;
}

/// Row of a payment segment that draws the top and/or bottom cap of the right adornment stripe.
class _CapRow extends DataObject {
  /// Creates row [id], drawing the top cap when [topCap] and the bottom cap when [bottomCap].
  _CapRow(this._id, {this.topCap = false, this.bottomCap = false});

  int _id;

  /// Whether this row starts the stripe.
  final bool topCap;

  /// Whether this row ends the stripe.
  final bool bottomCap;

  @override
  int get uniqueId => _id;

  @override
  set uniqueId(int value) => _id = value;

  @override
  bool getShowRightAdornmentTopCap() => topCap;

  @override
  bool getShowRightAdornmentBottomCap() => bottomCap;
}

/// Builders that always fall back to the generic field widgets.
final DataObjectWidgetBuilders _genericBuilders = DataObjectWidgetBuilders(
  buildFieldWidget: (DataObject _, AnyField _) => null,
  buildEditWidget: (DataObject _, AnyField _, void Function(bool) _) => null,
  buildSmallScreen: (DataObject _) => const SizedBox(),
);

/// Returns a text column named and showing [name], optionally [hidden].
AnyField _column(String name, {bool hidden = false}) => AnyField(
  type: FieldType.text,
  name: name,
  defaultValue: '',
  columnWidth: hidden ? ColumnWidth.hidden : ColumnWidth.normal,
  getValueForDisplay: (dynamic _) => name,
);

/// Pumps a one-row list body showing [fields].
Future<void> _pumpBody(WidgetTester tester, FieldDefinitions fields, ScrollController scrollController) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MyListView<DataObject>(
          fields: fields,
          list: <DataObject>[_Row()],
          selectedItemIds: ValueNotifier<List<int>>(<int>[]),
          scrollController: scrollController,
          columnWidths: ColumnWidthsNotifier.fromFields(fields),
          widgetBuilders: _genericBuilders,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a narrow column header clips its label without overflowing or hiding its indicators', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    int longPresses = 0;
    const String label = 'Recipient account';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 56.4,
              height: 48,
              child: Builder(
                builder: (BuildContext context) => Row(
                  children: <Widget>[
                    buildColumnHeaderButton(
                      context: context,
                      text: label,
                      sortIndicator: SortIndicator.sortAscending,
                      hasFilters: true,
                      onPressed: () => taps++,
                      onLongPress: () => longPresses++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final Rect labelRect = tester.getRect(find.text(label));
    final Rect sortRect = tester.getRect(find.byIcon(CupertinoIcons.sort_down));
    final Rect filterRect = tester.getRect(find.byIcon(CupertinoIcons.line_horizontal_3_decrease));
    final Rect buttonRect = tester.getRect(find.byType(TextButton));
    expect(labelRect.right, lessThanOrEqualTo(sortRect.left));
    expect(sortRect.right, lessThanOrEqualTo(filterRect.left));
    expect(filterRect.right, lessThanOrEqualTo(buttonRect.right));
    expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, startsWith(label));

    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(longPresses, 1);
  });

  for (final TextAlign align in <TextAlign>[TextAlign.left, TextAlign.center, TextAlign.right]) {
    testWidgets('a $align column header places its label and sort indicator that way', (WidgetTester tester) async {
      const String label = 'Amount';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 48,
                child: Builder(
                  builder: (BuildContext context) => Row(
                    children: <Widget>[
                      buildColumnHeaderButton(
                        context: context,
                        text: label,
                        textAlign: align,
                        sortIndicator: SortIndicator.sortDescending,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final Rect buttonRect = tester.getRect(find.byType(Tooltip));
      final Rect labelRect = tester.getRect(find.text(label));
      final Rect sortRect = tester.getRect(find.byIcon(CupertinoIcons.sort_down));
      expect(labelRect.right, lessThanOrEqualTo(sortRect.left));
      final double leftGap = labelRect.left - buttonRect.left;
      final double rightGap = buttonRect.right - sortRect.right;
      expect(tester.widget<Text>(find.text(label)).textAlign, align);
      switch (align) {
        case TextAlign.left:
          expect(leftGap, lessThan(rightGap));
        case TextAlign.right:
          // The label takes all the room left of the indicator, its text drawn against it
          expect(rightGap, moreOrLessEquals(leftGap));
        default:
          expect(leftGap, moreOrLessEquals(rightGap, epsilon: 1));
      }
    });
  }

  group('buildVisibleColumnCells', () {
    test('skips hidden columns, sizes cells by ratio and puts a gap between neighbours', () {
      final List<String> built = <String>[];
      buildVisibleColumnCells(
        fields: <AnyField>[_column('A'), _column('B', hidden: true), _column('C')],
        ratios: <double>[0.25, 0.75],
        maxWidth: 200 + columnResizeHandleWidth,
        buildCell: (int fieldIndex, double width) {
          built.add('cell $fieldIndex $width');
          return const SizedBox();
        },
        buildGap: (int leftColumnPosition, double contentWidth) {
          built.add('gap $leftColumnPosition $contentWidth');
          return const SizedBox();
        },
      );

      expect(built, <String>['cell 0 50.0', 'gap 0 200.0', 'cell 2 150.0']);
    });

    test('counts gaps from the visible fields, and a column without a ratio gets no width', () {
      final List<Widget> cells = buildVisibleColumnCells(
        fields: <AnyField>[_column('A'), _column('B'), _column('C')],
        ratios: <double>[1],
        maxWidth: 100,
        buildCell: (int _, double width) => SizedBox(width: width),
        buildGap: (int _, double _) => const Divider(),
      );

      expect(cells.whereType<Divider>().length, 2);
      expect(cells.whereType<SizedBox>().map((SizedBox box) => box.width), <double>[
        100 - 2 * columnResizeHandleWidth,
        0,
        0,
      ]);
    });
  });

  group('ColumnResizeHandle', () {
    testWidgets('dragging moves the boundary between its two columns', (WidgetTester tester) async {
      final ColumnWidthsNotifier widths = ColumnWidthsNotifier(<double>[0.5, 0.5]);
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              height: 20,
              child: ColumnResizeHandle(
                columnWidths: widths,
                leftColumnPosition: 0,
                contentWidth: 200,
                showDivider: true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(VerticalDivider), findsOneWidget);

      await tester.drag(find.byType(ColumnResizeHandle), const Offset(40, 0));

      expect(widths.value.first, greaterThan(0.5));
      expect(widths.value.first + widths.value.last, closeTo(1, 1e-9));
      widths.dispose();
    });

    testWidgets('the body handle draws no divider', (WidgetTester tester) async {
      final ColumnWidthsNotifier widths = ColumnWidthsNotifier(<double>[0.5, 0.5]);
      await tester.pumpWidget(
        MaterialApp(
          home: ColumnResizeHandle(columnWidths: widths, leftColumnPosition: 0, contentWidth: 200),
        ),
      );
      expect(find.byType(VerticalDivider), findsNothing);
      widths.dispose();
    });
  });

  testWidgets('the list body follows a column hidden without changing the number of fields', (
    WidgetTester tester,
  ) async {
    final ScrollController scrollController = ScrollController();

    await _pumpBody(tester, <AnyField>[_column('A'), _column('B'), _column('C')], scrollController);
    expect(find.text('B'), findsOneWidget);
    expect(find.byType(ColumnResizeHandle), findsNWidgets(2));

    await _pumpBody(tester, <AnyField>[_column('A'), _column('B', hidden: true), _column('C')], scrollController);
    expect(find.text('B'), findsNothing);
    expect(find.text('C'), findsOneWidget);
    expect(find.byType(ColumnResizeHandle), findsOneWidget);

    scrollController.dispose();
  });

  testWidgets('with multi-selection the header, rows and footer line up their check boxes and columns', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[800, 360]) {
      setTestWindowSize(tester, Size(width, 600));
      final ScrollController scrollController = ScrollController();
      final FieldDefinitions fields = <AnyField>[_column('A'), _column('B')];
      final ColumnWidthsNotifier widths = ColumnWidthsNotifier.fromFields(fields);
      final List<bool> selectAll = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                MyListItemHeader<DataObject>(
                  columns: fields,
                  filterOn: FieldFilters(),
                  sortByColumn: 0,
                  sortAscending: true,
                  onTap: (int _) {},
                  columnWidths: widths,
                  onSelectAll: selectAll.add,
                ),
                Expanded(
                  child: MyListView<DataObject>(
                    fields: fields,
                    list: <DataObject>[_Row()],
                    selectedItemIds: ValueNotifier<List<int>>(<int>[]),
                    scrollController: scrollController,
                    columnWidths: widths,
                    widgetBuilders: _genericBuilders,
                    isMultiSelectionOn: true,
                  ),
                ),
                MyListItemFooter<DataObject>(
                  columns: fields,
                  multiSelectionOn: true,
                  getColumnFooterWidget: (AnyField field) => Text('${field.name} total'),
                  columnWidths: widths,
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final List<double> boxLefts = tester
          .widgetList<ColumnSelectionCheckbox>(find.byType(ColumnSelectionCheckbox))
          .map((ColumnSelectionCheckbox box) => tester.getTopLeft(find.byWidget(box)).dx)
          .toList();
      expect(boxLefts, hasLength(3));
      expect(boxLefts.toSet(), hasLength(1), reason: 'header, row and footer check boxes share one column');
      expect(
        tester.getTopLeft(find.text('B total')).dx,
        moreOrLessEquals(
          tester.getTopLeft(find.descendant(of: find.byType(Tooltip).at(1), matching: find.text('B'))).dx,
        ),
        reason: 'the footer cells start where the header cells do',
      );
      expect(find.byType(CupertinoCheckbox).hitTestable(), findsNWidgets(2), reason: "the footer's box is unseen");

      await tester.tap(find.byKey(Constants.keyCheckboxToggleSelectAll));
      expect(selectAll, <bool>[true]);
      scrollController.dispose();
    }
  });

  testWidgets('dragging a column boundary in the header resizes that column in the rows, wide and narrow', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[800, 360]) {
      setTestWindowSize(tester, Size(width, 600));
      final ScrollController scrollController = ScrollController();
      final FieldDefinitions fields = <AnyField>[_column('A'), _column('B')];
      final ColumnWidthsNotifier widths = ColumnWidthsNotifier.fromFields(fields);
      final Finder bodyRows = find.byType(MyListView<DataObject>);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                MyListItemHeader<DataObject>(
                  columns: fields,
                  filterOn: FieldFilters(),
                  sortByColumn: 0,
                  sortAscending: true,
                  onTap: (int _) {},
                  columnWidths: widths,
                ),
                Expanded(
                  child: MyListView<DataObject>(
                    fields: fields,
                    list: <DataObject>[_Row()],
                    selectedItemIds: ValueNotifier<List<int>>(<int>[]),
                    scrollController: scrollController,
                    columnWidths: widths,
                    widgetBuilders: _genericBuilders,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      /// Returns the width of the row cell showing [name].
      double cellWidth(String name) => tester
          .getSize(
            find
                .ancestor(
                  of: find.descendant(of: bodyRows, matching: find.text(name)),
                  matching: find.byType(SizedBox),
                )
                .first,
          )
          .width;
      final double before = cellWidth('A');

      final Finder headerHandle = find.descendant(
        of: find.byType(MyListItemHeader<DataObject>),
        matching: find.byType(ColumnResizeHandle),
      );
      await tester.drag(headerHandle, const Offset(40, 0));
      await tester.pump();

      expect(cellWidth('A'), greaterThan(before));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      scrollController.dispose();
      widths.dispose();
    }
  });

  testWidgets('rows listed newest first swap the caps of the right stripe, so they mark its visual ends', (
    WidgetTester tester,
  ) async {
    final ScrollController scrollController = ScrollController();
    final FieldDefinitions fields = <AnyField>[_column('A')];
    // Reverse chronological order: the end of the segment comes first
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyListView<DataObject>(
            fields: fields,
            list: <DataObject>[_CapRow(1, bottomCap: true), _CapRow(2), _CapRow(3, topCap: true)],
            selectedItemIds: ValueNotifier<List<int>>(<int>[]),
            scrollController: scrollController,
            columnWidths: ColumnWidthsNotifier.fromFields(fields),
            widgetBuilders: _genericBuilders,
          ),
        ),
      ),
    );

    final List<MyListItem> rows = tester.widgetList<MyListItem>(find.byType(MyListItem)).toList();
    expect(rows.first.showRightAdornmentTopCap, isTrue);
    expect(rows.first.showRightAdornmentBottomCap, isFalse);
    expect(rows.last.showRightAdornmentTopCap, isFalse);
    expect(rows.last.showRightAdornmentBottomCap, isTrue);
    scrollController.dispose();
  });

  testWidgets('a list squeezed until its rows have no width left still lays out without overflow', (
    WidgetTester tester,
  ) async {
    final ScrollController scrollController = ScrollController();
    final FieldDefinitions fields = <AnyField>[_column('A')];
    // The row padding takes all of these 16 pixels
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 16,
              child: MyListView<DataObject>(
                fields: fields,
                list: <DataObject>[_Row()],
                selectedItemIds: ValueNotifier<List<int>>(<int>[]),
                scrollController: scrollController,
                columnWidths: ColumnWidthsNotifier.fromFields(fields),
                widgetBuilders: _genericBuilders,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(MyListItem), findsOneWidget);
    expect(find.byType(ColumnResizeHandle), findsNothing);
    expect(tester.takeException(), isNull);
    scrollController.dispose();
  });
}
