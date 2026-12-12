import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/shared/presentation/helpers/mru_dropdown_widget.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/app_bar_widget.dart';
import 'package:money/views/shell/app_title_widget.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:window_manager/window_manager.dart';

import '../helpers/test_fixtures_helper.dart';

/// The key of the home toolbar's file menu button, its leading control where there is no native menu bar.
const Key _fileMenuKey = Key('key_menu_button');

/// Space the title keeps from the window buttons on macOS (SizeForPadding.huge).
const double _titleGapAfterWindowButtons = 20;

/// Space the title keeps from the edge where there are no window buttons (SizeForPadding.normal).
const double _titleGap = 8;

/// Width of the window buttons the bars leave room for on macOS (MyWindowManager's inset).
const double _windowButtonsWidth = 78;

/// Height of the home toolbar where the window keeps its own title bar.
const double _otherPlatformsHeight = 64;

/// Width of a title slot with room for the net worth and the file path on one line.
const double _wideTitleWidth = 800;

/// Width of a title slot too narrow for one line: the file path goes below the net worth.
const double _narrowTitleWidth = 600;

/// Pumps the app title in a slot [width] wide, as the toolbar lays it out.
Future<void> _pumpTitle(WidgetTester tester, AppServices services, double width) async {
  await pumpTestApp(
    tester,
    services,
    Center(
      child: SizedBox(width: width, child: AppTitle()),
    ),
  );
}

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() {
    MyWindowManager.isFullScreen.value = false;
    disposeTestServices(services);
  });

  testWidgets(
    'on macOS the home toolbar shares the title bar with the window buttons, beside them',
    (WidgetTester tester) async {
      await pumpTestApp(tester, services, const Scaffold(appBar: MyAppBar(), body: SizedBox()));

      expect(tester.getSize(find.byType(AppBar)).height, MyWindowManager.macOSToolbarHeight);
      // The native menu bar holds the File commands: no file menu button, the title starts the bar
      expect(find.byKey(_fileMenuKey), findsNothing);
      expect(tester.getTopLeft(find.byType(AppTitle)).dx, _windowButtonsWidth + _titleGapAfterWindowButtons);
      expect(find.byType(DragToMoveArea), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Its controls still take taps: the drag area is only behind them
      final bool wasDark = services.themeController.isDarkTheme;
      await tester.tap(find.byKey(const Key('key_toggle_mode')));
      await tester.pumpAndSettle();
      expect(services.themeController.isDarkTheme, !wasDark);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'in full screen, where macOS hides the window buttons, the toolbar starts at the edge',
    (WidgetTester tester) async {
      await pumpTestApp(tester, services, const Scaffold(appBar: MyAppBar(), body: SizedBox()));

      MyWindowManager.isFullScreen.value = true;
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.byType(AppTitle)).dx, _titleGap);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('elsewhere the window keeps its own title bar: the toolbar is below it', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const Scaffold(appBar: MyAppBar(), body: SizedBox()));

    expect(tester.getSize(find.byType(AppBar)).height, _otherPlatformsHeight);
    expect(tester.getTopLeft(find.byKey(_fileMenuKey)).dx, lessThan(_windowButtonsWidth));
    expect(find.byType(DragToMoveArea), findsNothing);
  });

  testWidgets(
    'on macOS a drill-in page bar puts its back button after the window buttons',
    (WidgetTester tester) async {
      await pumpTestApp(tester, services, const SizedBox());
      AppRouter.navigator!.push(
        CupertinoPageRoute<void>(
          builder: (BuildContext context) => myDrillInScaffold(context, title: 'Page', body: const SizedBox()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page'), findsOneWidget);
      expect(tester.getSize(find.byType(AppBar)).height, MyWindowManager.macOSToolbarHeight);
      expect(tester.getTopLeft(find.byIcon(CupertinoIcons.back)).dx, greaterThanOrEqualTo(_windowButtonsWidth));

      await tester.tap(find.byIcon(CupertinoIcons.back));
      await tester.pumpAndSettle();
      expect(find.text('Page'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('a wide title puts the file path on the same line as the net worth, centered in the rest', (
    WidgetTester tester,
  ) async {
    await _pumpTitle(tester, services, _wideTitleWidth);

    final Rect title = tester.getRect(find.byType(AppTitle));
    final Rect path = tester.getRect(find.byType(MruDropdown));
    final Rect netWorth = tester.getRect(find.text('fMoney'));
    expect(path.center.dy, moreOrLessEquals(netWorth.center.dy, epsilon: 1));
    expect(path.left, greaterThan(netWorth.right));
    // Centered in the space right of the net worth
    expect(title.right - path.right, moreOrLessEquals(path.left - netWorth.right, epsilon: 40));
  });

  testWidgets('a narrower title puts the file path below the net worth', (WidgetTester tester) async {
    await _pumpTitle(tester, services, _narrowTitleWidth);

    expect(
      tester.getTopLeft(find.byType(MruDropdown)).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('fMoney')).dy),
    );
  });
}
