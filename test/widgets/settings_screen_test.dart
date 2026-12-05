import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/screens/settings_screen.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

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

  testWidgets('tapping a color swatch selects that theme color', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());

    final int tealIndex = services.themeController.themeColorNames.indexOf(
      AppL10n.tr(AppTranslationKeys.themeColorTeal),
    );
    await tester.tap(find.byKey(Key('key_theme_${AppL10n.tr(AppTranslationKeys.themeColorTeal)}')));
    await tester.pumpAndSettle();

    expect(services.themeController.colorSelected, tealIndex);
  });

  testWidgets('tapping the closed-accounts row flips the preference', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SettingsPage());
    final bool before = services.preferenceController.includeClosedAccounts;

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.viewClosedAccounts)));
    await tester.pumpAndSettle();

    expect(services.preferenceController.includeClosedAccounts, !before);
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
