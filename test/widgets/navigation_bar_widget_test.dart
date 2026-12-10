import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/app_sidebar_widget.dart';
import 'package:money/views/shell/navigation_bar_widget.dart';
import 'package:money/views/shell/navigation_item_model.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps a navigation bar laid out along [orientation] showing [selectedView]; picks land in [picked].
  Future<MyNavigationBar> pumpNavigationBar(
    WidgetTester tester, {
    required Axis orientation,
    required ViewId selectedView,
    required List<ViewId> picked,
  }) async {
    final MyNavigationBar bar = MyNavigationBar(
      orientation: orientation,
      selectedView: selectedView,
      onSelected: picked.add,
    );
    await pumpTestApp(tester, services, orientation == Axis.vertical ? Row(children: <Widget>[bar]) : bar);
    return bar;
  }

  for (final Axis orientation in Axis.values) {
    testWidgets('with rentals disabled, every $orientation destination opens its own view', (
      WidgetTester tester,
    ) async {
      expect(services.preferenceController.includeRentalManagement, isFalse);
      final List<ViewId> picked = <ViewId>[];
      final MyNavigationBar bar = await pumpNavigationBar(
        tester,
        orientation: orientation,
        selectedView: ViewId.viewCashFlow,
        picked: picked,
      );
      final List<MyNavigationItem> items = bar.getAppBarDestinations();
      expect(items.map((MyNavigationItem item) => item.viewId), isNot(contains(ViewId.viewRentals)));

      for (final MyNavigationItem item in items) {
        // the sidebar hides its labels at this width, so tap its icon through the tooltip that explains it
        await tester.tap(orientation == Axis.vertical ? find.byTooltip(item.tooltip) : find.byKey(item.key));
        await tester.pump();
      }

      expect(picked, items.map((MyNavigationItem item) => item.viewId).toList());
    });
  }

  testWidgets('the rail highlights the current view by its position among the shown destinations', (
    WidgetTester tester,
  ) async {
    final MyNavigationBar bar = await pumpNavigationBar(
      tester,
      orientation: Axis.vertical,
      selectedView: ViewId.viewStocks,
      picked: <ViewId>[],
    );

    final int? index = tester.widget<AppSidebar>(find.byType(AppSidebar)).selectedIndex;
    expect(bar.getAppBarDestinations()[index!].viewId, ViewId.viewStocks);
  });

  testWidgets('a view without a destination selects nothing on the rail and the first item on the bar', (
    WidgetTester tester,
  ) async {
    final MyNavigationBar rail = await pumpNavigationBar(
      tester,
      orientation: Axis.vertical,
      selectedView: ViewId.viewPolicy,
      picked: <ViewId>[],
    );
    expect(rail.getSelectedIndex(rail.getAppBarDestinations()), isNull);
    expect(tester.widget<AppSidebar>(find.byType(AppSidebar)).selectedIndex, isNull);

    await pumpNavigationBar(tester, orientation: Axis.horizontal, selectedView: ViewId.viewRentals, picked: <ViewId>[]);
    expect(tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar)).currentIndex, 0);
  });

  testWidgets('enabling rentals adds its destination before the AI assistant', (WidgetTester tester) async {
    services.preferenceController.includeRentalManagement = true;
    final List<ViewId> picked = <ViewId>[];
    final MyNavigationBar bar = await pumpNavigationBar(
      tester,
      orientation: Axis.vertical,
      selectedView: ViewId.viewRentals,
      picked: picked,
    );

    final List<ViewId> views = bar.getAppBarDestinations().map((MyNavigationItem item) => item.viewId).toList();
    expect(views.indexOf(ViewId.viewRentals), views.indexOf(ViewId.viewStocks) + 1);
    expect(tester.widget<AppSidebar>(find.byType(AppSidebar)).selectedIndex, views.indexOf(ViewId.viewRentals));
  });

  testWidgets('the sidebar and the toolbar share the window shell color', (WidgetTester tester) async {
    await pumpNavigationBar(tester, orientation: Axis.vertical, selectedView: ViewId.viewCashFlow, picked: <ViewId>[]);

    final BuildContext context = tester.element(find.byType(AppSidebar));
    final Container sidebar = tester.widget<Container>(
      find.descendant(of: find.byType(AppSidebar), matching: find.byType(Container)).first,
    );
    final Color? shell = Theme.of(context).appBarTheme.backgroundColor;
    expect(shell, isNotNull);
    expect((sidebar.decoration! as BoxDecoration).color, shell);
  });
}
