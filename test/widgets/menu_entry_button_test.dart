import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// The channel url_launcher uses when no platform implementation is registered, as in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Web page the Yahoo finance entry opens.
const String _quotePage = 'https://example.invalid/quote/MSFT';

/// Width of a phone screen.
const double _narrowWidth = 360;

void main() {
  late AppServices services;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    services = createTestServices();
    await services.preferenceController.init();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps a menu button offering the investment, stock and web entries of the MSFT holding of Brokerage,
  /// in a window [width] wide.
  Future<void> pumpMenu(WidgetTester tester, {double width = 1100}) async {
    await pumpTestApp(
      tester,
      services,
      Align(
        alignment: Alignment.topLeft,
        child: buildMenuButton(<MenuEntry>[
          MenuEntry.toInvestments(symbol: 'MSFT', accountName: 'Brokerage'),
          MenuEntry.toStocks(symbol: 'MSFT'),
          MenuEntry.toWeb(url: _quotePage),
        ]),
      ),
    );
    if (width != tester.view.physicalSize.width) {
      tester.view.physicalSize = Size(width, tester.view.physicalSize.height);
      await tester.pumpAndSettle();
    }
  }

  /// Opens the menu and picks the entry titled [title].
  Future<void> pick(WidgetTester tester, String title) async {
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  /// The column filters the jump left for [viewId].
  FieldFilters filtersOf(ViewId viewId) => FieldFilters.fromJsonString(
    services.preferenceController.getString(viewId.getViewPreferenceId(settingKeyFiltersColumns)),
  );

  /// Mocks url_launcher, answering [canLaunch] to its check, and returns the list each launched URL is added to.
  List<String> mockUrlLauncher(WidgetTester tester, {required bool canLaunch}) {
    final List<String> launched = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, (MethodCall call) async {
      if (call.method == 'launch') {
        launched.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      }
      return call.method == 'canLaunch' ? canLaunch : true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, null));
    return launched;
  }

  for (final double width in <double>[1100, _narrowWidth]) {
    testWidgets('the investments entry lists the holding in the Investments view at $width wide', (
      WidgetTester tester,
    ) async {
      await pumpMenu(tester, width: width);

      await pick(tester, AppL10n.tr(AppTranslationKeys.navInvestments));

      expect(services.navigationController.currentView, ViewId.viewInvestments);
      final FieldFilters filters = filtersOf(ViewId.viewInvestments);
      expect(filters.isValueSelected(SharedStrings.investmentFieldSymbol, 'MSFT'), isTrue);
      expect(filters.isValueSelected(SharedStrings.investmentFieldAccount, 'Brokerage'), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the stocks entry lists the symbol in the Stocks view', (WidgetTester tester) async {
    await pumpMenu(tester);

    await pick(tester, AppL10n.tr(AppTranslationKeys.navStocks));

    expect(services.navigationController.currentView, ViewId.viewStocks);
    expect(filtersOf(ViewId.viewStocks).isValueSelected(SharedStrings.investmentFieldSymbol, 'MSFT'), isTrue);
  });

  testWidgets('the web entry opens the quote page', (WidgetTester tester) async {
    final List<String> launched = mockUrlLauncher(tester, canLaunch: true);
    await pumpMenu(tester);

    await pick(tester, SharedStrings.labelYahooFinance);

    expect(launched, <String>[_quotePage]);
  });

  testWidgets('the web entry says so when the page cannot be opened', (WidgetTester tester) async {
    final List<String> launched = mockUrlLauncher(tester, canLaunch: false);
    await pumpMenu(tester);

    await pick(tester, SharedStrings.labelYahooFinance);

    expect(launched, isEmpty);
    expect(
      find.text(AppL10n.tr(AppTranslationKeys.couldNotOpenUrl, params: <String, String>{'url': _quotePage})),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });
}
