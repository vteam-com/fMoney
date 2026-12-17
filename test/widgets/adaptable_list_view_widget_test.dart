import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/aliases/aliases_view.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';
import 'package:money/widgets/pure/grabber_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

import '../helpers/test_fixtures_helper.dart';

/// The side panel height the user picked, taller than a short window leaves room for.
const int _pickedPanelHeight = 400;

/// How far the tests drag the grabber up.
const double _dragUp = -60;

/// How far the test drags the grabber down: past halfway to collapsed.
const double _dragDown = 300;

/// A phone-sized window.
const Size _narrowWindowSize = Size(390, 844);

/// The grabber between the list and the side panel.
final Finder _grabber = find.byKey(const Key('SidePanelSplitter'));

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
    createTestAlias('ATT.*', Data().payees.getOrCreate('AT&T'));
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('a short window keeps room for the list and the side panel height the user picked', (
    WidgetTester tester,
  ) async {
    PreferenceController.to
      ..isSidePanelExpanded = true
      ..sidePanelHeight = _pickedPanelHeight;
    await pumpTestApp(tester, services, const ViewAliases());

    tester.view.physicalSize = const Size(1100, 420);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SidePanel)).height, lessThan(_pickedPanelHeight));
    expect(tester.getSize(find.byType(AdaptiveListColumnsOrRows)).height, greaterThan(0));
    expect(PreferenceController.to.sidePanelHeight, _pickedPanelHeight);

    tester.view.physicalSize = testWindowSize;
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(SidePanel)).height, _pickedPanelHeight);
  });

  testWidgets('tapping the grabber expands and collapses the side panel', (WidgetTester tester) async {
    PreferenceController.to.isSidePanelExpanded = false;
    await pumpTestApp(tester, services, const ViewAliases());

    await tester.tap(_grabber);
    await tester.pumpAndSettle();
    expect(PreferenceController.to.isSidePanelExpanded, isTrue);

    await tester.tap(_grabber);
    await tester.pumpAndSettle();
    expect(PreferenceController.to.isSidePanelExpanded, isFalse);
    expect(tester.getSize(find.byType(SidePanel)).height, Constants.sidePanelHeightWhenCollapsed);
  });

  testWidgets('dragging the grabber up makes the side panel taller', (WidgetTester tester) async {
    PreferenceController.to
      ..isSidePanelExpanded = true
      ..sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    await pumpTestApp(tester, services, const ViewAliases());

    await tester.drag(_grabber, const Offset(0, _dragUp));
    await tester.pumpAndSettle();

    final double expected = Constants.sidePanelHeightExpandedDefault - _dragUp;
    expect(tester.getSize(find.byType(SidePanel)).height, closeTo(expected, 1));
    expect(PreferenceController.to.sidePanelHeight, closeTo(expected, 1));
  });

  testWidgets('dragging a collapsed side panel taller opens it', (WidgetTester tester) async {
    PreferenceController.to.isSidePanelExpanded = false;
    await pumpTestApp(tester, services, const ViewAliases());

    await tester.drag(_grabber, const Offset(0, _dragUp));
    await tester.pumpAndSettle();

    expect(PreferenceController.to.isSidePanelExpanded, isTrue);
    // A short drag opens it at its smallest expanded height
    expect(
      tester.getSize(find.byType(SidePanel)).height,
      greaterThan(Constants.sidePanelHeightWhenCollapsed - _dragUp),
    );
  });

  testWidgets('the grabber fits a narrow window', (WidgetTester tester) async {
    PreferenceController.to
      ..isSidePanelExpanded = true
      ..sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    await pumpTestApp(tester, services, const ViewAliases());

    tester.view.physicalSize = _narrowWindowSize;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_grabber, findsOneWidget);
    await tester.tap(_grabber);
    await tester.pumpAndSettle();
    expect(PreferenceController.to.isSidePanelExpanded, isFalse);

    tester.view.physicalSize = testWindowSize;
    await tester.pumpAndSettle();
  });

  testWidgets('dragging the grabber most of the way down collapses the side panel', (WidgetTester tester) async {
    PreferenceController.to
      ..isSidePanelExpanded = true
      ..sidePanelHeight = Constants.sidePanelHeightExpandedDefault;
    await pumpTestApp(tester, services, const ViewAliases());

    await tester.drag(_grabber, const Offset(0, _dragDown));
    await tester.pumpAndSettle();

    expect(PreferenceController.to.isSidePanelExpanded, isFalse);
    expect(PreferenceController.to.sidePanelHeight, Constants.sidePanelHeightExpandedDefault);
    expect(tester.getSize(find.byType(SidePanel)).height, Constants.sidePanelHeightWhenCollapsed);
  });

  testWidgets('the grabber darkens under the mouse', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const ViewAliases());
    bool isHighlighted() => tester.widget<Grabber>(find.byType(Grabber)).highlighted;

    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    expect(isHighlighted(), isFalse);

    await mouse.moveTo(tester.getCenter(_grabber));
    await tester.pump();
    expect(isHighlighted(), isTrue);

    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(isHighlighted(), isFalse);
  });
  for (final (double width, bool asColumns) in <(double, bool)>[(1100, true), (500, false)]) {
    testWidgets('a list given $width of room shows ${asColumns ? 'columns' : 'cards'}, whatever the window', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: const ViewAliases()),
        ),
        size: const Size(1600, 800),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.widget<AdaptiveListColumnsOrRows>(find.byType(AdaptiveListColumnsOrRows).first).displayAsColumns,
        asColumns,
      );
    });
  }

  for (final (double width, bool scrolls) in <(double, bool)>[(1300, false), (900, true)]) {
    testWidgets('columns given $width of room ${scrolls ? 'scroll sideways' : 'fill it'}', (
      WidgetTester tester,
    ) async {
      final ListController listController = ListController();
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: AdaptiveListColumnsOrRows(
              list: Data().aliases.iterableList().toList(),
              fieldDefinitions: Alias.fieldsForColumnView.definitions,
              filters: FieldFilters(),
              selectedItemsByUniqueId: ValueNotifier<List<int>>(<int>[]),
              displayAsColumns: true,
              listController: listController,
              widgetBuilders: entityWidgetBuilders,
            ),
          ),
        ),
        size: const Size(1600, 800),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (Widget widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal,
        ),
        scrolls ? findsOneWidget : findsNothing,
      );
    });
  }
}
