import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/navigation_bar_widget.dart';
import 'package:money/views/shell/navigation_glass_widget.dart';
import 'package:money/views/shell/navigation_item_model.dart';
import 'package:money/widgets/pure/glass_knob_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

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

    final int? index = tester.widget<NavigationGlass>(find.byType(NavigationGlass)).selectedIndex;
    expect(bar.getAppBarDestinations()[index!].viewId, ViewId.viewStocks);
  });

  testWidgets('a view without a destination selects nothing on the rail or the bar', (WidgetTester tester) async {
    final MyNavigationBar rail = await pumpNavigationBar(
      tester,
      orientation: Axis.vertical,
      selectedView: ViewId.viewPolicy,
      picked: <ViewId>[],
    );
    expect(rail.getSelectedIndex(rail.getAppBarDestinations()), isNull);
    expect(tester.widget<NavigationGlass>(find.byType(NavigationGlass)).selectedIndex, isNull);

    await pumpNavigationBar(tester, orientation: Axis.horizontal, selectedView: ViewId.viewRentals, picked: <ViewId>[]);
    expect(tester.widget<NavigationGlass>(find.byType(NavigationGlass)).selectedIndex, isNull);
    expect(find.byType(GlassKnob), findsNothing);
  });

  testWidgets('enabling rentals adds its destination before the Assistant', (WidgetTester tester) async {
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
    // the Assistant is on every platform, web included: only its Chat segment needs the local AI
    expect(views.last, ViewId.viewAI);
    expect(
      tester.widget<NavigationGlass>(find.byType(NavigationGlass)).selectedIndex,
      views.indexOf(ViewId.viewRentals),
    );
  });

  testWidgets('the sidebar, labeled or not, and the tab bar all sit on Liquid Glass and pick on an accent capsule', (
    WidgetTester tester,
  ) async {
    final List<MyNavigationItem> items = MyNavigationBar(
      orientation: Axis.vertical,
      selectedView: ViewId.viewCashFlow,
      onSelected: (ViewId _) {},
    ).getAppBarDestinations();
    final List<(Axis, bool)> layouts = <(Axis, bool)>[
      (Axis.vertical, true),
      (Axis.vertical, false),
      (Axis.horizontal, false),
    ];
    for (final (Axis axis, bool showLabels) in layouts) {
      await pumpTestApp(
        tester,
        services,
        NavigationGlass(axis: axis, items: items, selectedIndex: 2, showLabels: showLabels, onSelected: (int _) {}),
      );
      expect(find.descendant(of: find.byType(NavigationGlass), matching: find.byType(LiquidGlass)), findsOneWidget);
      // The glass sits on a plain background: it adds no blur under itself.
      expect(find.descendant(of: find.byType(NavigationGlass), matching: find.byType(BackdropFilter)), findsNothing);
      // Only the picked row sits on the accent capsule.
      expect(find.byType(GlassKnob), findsOneWidget);
      expect(find.descendant(of: find.byKey(items[2].key), matching: find.byType(GlassKnob)), findsOneWidget);
      expect(find.text(items.first.label), showLabels ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('the tab bar fits every icon on a narrow phone', (WidgetTester tester) async {
    services.preferenceController.includeRentalManagement = true;
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: 320,
          child: MyNavigationBar(orientation: Axis.horizontal, selectedView: ViewId.viewAI, onSelected: (ViewId _) {}),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(NavigationGlass)).width, 320);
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
              NavigationGlass(
                axis: Axis.vertical,
                items: items,
                selectedIndex: 0,
                showLabels: showLabels,
                onSelected: (int _) {},
              ),
            ],
          ),
        ),
      );
      return tester.getSize(find.byType(NavigationGlass)).width;
    }

    final double small = await widthAt(0.6, showLabels: true);
    final double normal = await widthAt(1, showLabels: true);
    final double large = await widthAt(1.6, showLabels: true);
    expect(small, lessThan(normal));
    expect(normal, lessThan(large));
    expect(await widthAt(1, showLabels: false), lessThan(small));
  });

  testWidgets('the sidebar rows share its height, compact when short and roomier when tall, from the top', (
    WidgetTester tester,
  ) async {
    final List<MyNavigationItem> items = MyNavigationBar(
      orientation: Axis.vertical,
      selectedView: ViewId.viewCashFlow,
      onSelected: (ViewId _) {},
    ).getAppBarDestinations();

    /// Returns the first row's top and height in a sidebar [height] pixels tall.
    Future<Rect> firstRowAt(double height) async {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: height,
            child: NavigationGlass(
              axis: Axis.vertical,
              items: items,
              selectedIndex: 0,
              showLabels: true,
              onSelected: (int _) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      return tester.getRect(find.byKey(items.first.key));
    }

    final Rect short = await firstRowAt(200);
    final Rect tall = await firstRowAt(2000);
    expect(short.height, 28);
    expect(tall.height, 40);
    // Both stay anchored at the top, below the padding, rather than centered.
    expect(short.top, tall.top);
  });
}
