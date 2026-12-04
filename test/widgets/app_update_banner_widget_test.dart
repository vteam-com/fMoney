import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/github_release_model.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/components/app_update_banner_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// The channel url_launcher uses when no platform implementation is registered, as in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Web page of the fake release.
const String _releasePage = 'https://example.invalid/release';

/// A release far newer than this build, with an archive for every desktop platform.
final GitHubRelease _newRelease = GitHubRelease(
  tagName: 'v999.0.0',
  pageUrl: _releasePage,
  assetUrls: <String, String>{
    for (final String key in <String>[
      SharedStrings.platformKeyMacos,
      SharedStrings.platformKeyWindows,
      SharedStrings.platformKeyLinux,
    ])
      key: 'https://example.invalid/$key.zip',
  },
);

/// Records the URLs the app asks the platform to open.
List<String> _recordLaunchedUrls(WidgetTester tester) {
  final List<String> launched = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, (MethodCall call) async {
    if (call.method == 'launch') {
      launched.add((call.arguments as Map<Object?, Object?>)['url']! as String);
    }
    return true;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, null));
  return launched;
}

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('"Later" hides the update banner without opening anything', (WidgetTester tester) async {
    final List<String> launched = _recordLaunchedUrls(tester);
    await pumpTestApp(tester, services, const SizedBox());

    showUpdateCheckResult(_newRelease, fromMenu: false);
    await tester.pumpAndSettle();
    expect(find.byType(MaterialBanner), findsOneWidget);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.later)));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialBanner), findsNothing);
    expect(launched, isEmpty);
  });

  testWidgets('a build that cannot install itself explains why and opens the release page', (
    WidgetTester tester,
  ) async {
    final List<String> launched = _recordLaunchedUrls(tester);
    await pumpTestApp(tester, services, const SizedBox());

    showUpdateCheckResult(_newRelease, fromMenu: false);
    await tester.pumpAndSettle();
    expect(find.text(AppL10n.tr(AppTranslationKeys.updateCannotInstallHere)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.installAndRestart)), findsNothing);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.download)));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialBanner), findsNothing);
    expect(launched, <String>[_releasePage]);
  });

  testWidgets('nothing shows when the app has no messenger yet', (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());

    showUpdateCheckResult(_newRelease, fromMenu: true);
    showUpdateCheckResult(null, fromMenu: true);
    await tester.pump();

    expect(find.byType(MaterialBanner), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('"Check for updates" says so when GitHub cannot be reached', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SizedBox());

    // widget tests answer every HTTP request with an error status
    await tester.runAsync(() => checkForAppUpdate(fromMenu: true));
    await tester.pump();

    expect(find.text(AppL10n.tr(AppTranslationKeys.updateCheckFailed)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('the launch check does nothing in a development build', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SizedBox());

    await checkForAppUpdate();
    await tester.pump();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MaterialBanner), findsNothing);
  });
}
