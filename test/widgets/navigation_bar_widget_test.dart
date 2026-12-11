import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/app_sidebar_widget.dart';
import 'package:money/views/shell/navigation_bar_widget.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Finds the bottom tab bar, whatever subclass of [CupertinoTabBar] the navigation bar uses.
final Finder _tabBar = find.byWidgetPredicate((Widget widget) => widget is CupertinoTabBar);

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
    expect(tester.widget<CupertinoTabBar>(_tabBar).currentIndex, 0);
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

  testWidgets('the sidebar sits on the window shell, the tab bar floats on Liquid Glass', (WidgetTester tester) async {
    await pumpNavigationBar(tester, orientation: Axis.vertical, selectedView: ViewId.viewCashFlow, picked: <ViewId>[]);
    expect(find.descendant(of: find.byType(AppSidebar), matching: find.byType(LiquidGlass)), findsNothing);

    await pumpNavigationBar(
      tester,
      orientation: Axis.horizontal,
      selectedView: ViewId.viewCashFlow,
      picked: <ViewId>[],
    );
    expect(find.ancestor(of: _tabBar, matching: find.byType(LiquidGlass)), findsOneWidget);
    // The glass is the bar's background: the bar adds no blur of its own under it.
    expect(find.descendant(of: _tabBar, matching: find.byType(BackdropFilter)), findsNothing);
  });

  testWidgets('the labeled sidebar fits its labels and grows with the text scale', (WidgetTester tester) async {
    final List<MyNavigationItem> items = MyNavigationBar(
      orientation: Axis.vertical,
      selectedView: ViewId.viewCashFlow,
      onSelected: (ViewId _) {},
    ).getAppBarDestinations();

    /// Returns the sidebar's width at [scale], with or without [showLabels].
    Future<double> widthAt(double scale, {required bool showLabels}) async {
      await pumpTestApp(
        tester,
        services,
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Row(
            children: <Widget>[
              AppSidebar(items: items, selectedIndex: 0, showLabels: showLabels, onSelected: (int _) {}),
            ],
          ),
        ),
      );
      return tester.getSize(find.byType(AppSidebar)).width;
    }

    final double small = await widthAt(0.6, showLabels: true);
    final double normal = await widthAt(1, showLabels: true);
    final double large = await widthAt(1.6, showLabels: true);
    expect(small, lessThan(normal));
    expect(normal, lessThan(large));
    expect(await widthAt(1, showLabels: false), lessThan(small));
  });
}
