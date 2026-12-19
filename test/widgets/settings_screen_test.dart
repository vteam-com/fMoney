import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/claude_desktop_setup_service.dart';
import 'package:money/views/screens/settings_screen.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/circle_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// A phone-sized window, where the Claude Desktop details must wrap rather than overflow.
const Size _narrowWindowSize = Size(360, 800);

void main() {
  late AppServices services;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('groups every preference into Appearance and General sections', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());

    for (final String key in <String>[
      AppTranslationKeys.appearance,
      AppTranslationKeys.darkMode,
      AppTranslationKeys.themeColor,
      AppTranslationKeys.zoom,
      AppTranslationKeys.general,
      AppTranslationKeys.language,
      AppTranslationKeys.viewClosedAccounts,
    ]) {
      expect(find.text(AppL10n.tr(key)), findsOneWidget, reason: key);
    }
    expect(find.byKey(Constants.keyZoomIncrease), findsOneWidget);
  });

  testWidgets('names each theme color beside a solid circle of it, and tapping one selects it', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, const SettingsPage());

    final List<String> names = services.themeController.themeColorNames;
    final List<Color> colors = services.themeController.themeColors;
    final Finder selector = find.byType(MySegmentedControl);
    expect(selector, findsOneWidget);
    for (int index = 0; index < names.length; index++) {
      expect(
        find.descendant(of: selector, matching: find.text(names[index])),
        findsOneWidget,
        reason: names[index],
      );
      expect(
        find.descendant(
          of: selector,
          matching: find.byWidgetPredicate((Widget widget) => widget is MyCircle && widget.colorFill == colors[index]),
        ),
        findsOneWidget,
        reason: names[index],
      );
    }

    final int tealIndex = names.indexOf(AppL10n.tr(AppTranslationKeys.themeColorTeal));
    await tester.tap(find.byKey(Key('key_theme_${AppL10n.tr(AppTranslationKeys.themeColorTeal)}')));
    await tester.pumpAndSettle();

    expect(services.themeController.colorSelected, tealIndex);
    expect(tester.widget<MySegmentedControl>(selector).groupValue, tealIndex);
  });

  testWidgets('tapping the closed-accounts row flips the preference', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());
    final bool before = services.preferenceController.includeClosedAccounts;

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.viewClosedAccounts)));
    await tester.pumpAndSettle();

    expect(services.preferenceController.includeClosedAccounts, !before);
  });

  testWidgets('the Rentals view starts hidden, says what it is for, and its row shows it', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());
    expect(services.preferenceController.includeRentalManagement, isFalse);
    expect(find.text(AppL10n.tr(AppTranslationKeys.navRentalsDetails)), findsOneWidget);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.navRentals)));
    await tester.pumpAndSettle();

    expect(services.preferenceController.includeRentalManagement, isTrue);
  });

  testWidgets('Claude Desktop access starts off, says what it shares, and its row turns it on', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, const SettingsPage());
    expect(services.preferenceController.allowClaudeDesktop, isFalse);
    expect(find.text(AppL10n.tr(AppTranslationKeys.claudeDesktop)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.allowClaudeDesktopDetails)), findsOneWidget);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.allowClaudeDesktop)));
    await tester.pumpAndSettle();

    expect(services.preferenceController.allowClaudeDesktop, isTrue);
  });

  testWidgets('lays out without overflow on a narrow window', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage(), size: _narrowWindowSize);

    // the theme colors wrap onto more lines, each still named
    for (final String name in services.themeController.themeColorNames) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    await tester.scrollUntilVisible(find.text(AppL10n.tr(AppTranslationKeys.allowClaudeDesktopDetails)), 100);
    expect(find.text(AppL10n.tr(AppTranslationKeys.allowClaudeDesktopDetails)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Set up Claude Desktop', () {
    late Directory folder;
    late ClaudeDesktopSetupService setup;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('settings_claude_desktop');
      File('${folder.path}/fmoney-mcp').writeAsStringSync('');
      setup = ClaudeDesktopSetupService(
        bridgePath: '${folder.path}/fmoney-mcp',
        configPath: '${folder.path}/claude_desktop_config.json',
      );
    });

    tearDown(() => folder.deleteSync(recursive: true));

    testWidgets('is hidden when this build does not ship the bridge', (WidgetTester tester) async {
      await pumpTestApp(tester, services, const SettingsPage());

      expect(find.text(AppL10n.tr(AppTranslationKeys.setUpClaudeDesktop)), findsNothing);
    });

    testWidgets('Connect adds fMoney to Claude Desktop, turns on access and shows it connected', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(tester, services, SettingsPage(claudeDesktopSetup: setup));
      expect(find.text(AppL10n.tr(AppTranslationKeys.connectClaudeDesktopDetails)), findsOneWidget);

      final Finder connect = find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.connectClaudeDesktop));
      await tester.ensureVisible(connect);
      await tester.pumpAndSettle();
      await tester.tap(connect);
      await tester.pumpAndSettle();

      expect(setup.isConnected, isTrue);
      expect(services.preferenceController.allowClaudeDesktop, isTrue);
      expect(find.text(AppL10n.tr(AppTranslationKeys.claudeDesktopConnected)), findsOneWidget);
      expect(find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.connectClaudeDesktop)), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Connect is an icon button, its caption as tooltip, on a narrow window', (WidgetTester tester) async {
      await pumpTestApp(tester, services, SettingsPage(claudeDesktopSetup: setup), size: _narrowWindowSize);

      expect(find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.connectClaudeDesktop)), findsNothing);
      final Finder connect = find.byTooltip(AppL10n.tr(AppTranslationKeys.connectClaudeDesktop));
      await tester.scrollUntilVisible(connect, 100);
      await tester.pumpAndSettle();
      await tester.tap(connect);
      await tester.pumpAndSettle();

      expect(setup.isConnected, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('caps and centers the content on a wide window', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());

    final Rect card = tester.getRect(find.byType(Card).first);
    expect(testWindowSize.width, greaterThan(drillInPageMaxWidth));
    expect(card.width, lessThanOrEqualTo(drillInPageMaxWidth));
    expect(card.center.dx, moreOrLessEquals(testWindowSize.width / 2));
  });

  testWidgets('lays out without overflow when zoomed in', (WidgetTester tester) async {
    // The integration test zooms in twice on this page; the debug palette's bars once overflowed then.
    services.preferenceController.textScale = 1.5;
    await pumpTestApp(tester, services, const SettingsPage());

    expect(tester.takeException(), isNull);
  });
}
