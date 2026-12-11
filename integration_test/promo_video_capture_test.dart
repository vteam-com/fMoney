// Captures the screenshots of the promo video. Run it through tool/promo_video.sh, which sets PROMO_OUT;
// without PROMO_OUT the test is skipped, so the regular integration run (tool/test.sh) does not take it.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/main.dart' as app;
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/panels/layout/side_panel_header_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_test.dart' show sidePanelTabs;
import 'test_helpers.dart';

/// Absolute folder that receives the PNG screenshots; empty skips the test.
const String _outputDirectory = String.fromEnvironment('PROMO_OUT');

/// Logical window size of every screenshot (16:9); the renderer expects these PNGs at 2x: 3200x1800.
const double _windowWidth = 1600;
const double _windowHeight = 900;

/// Index of Teal in the theme color list of the Settings screen.
const int _themeTealIndex = 2;

/// Other theme colors shown in the video, by screenshot name, as indexes in the theme color list.
const Map<String, int> _paletteShots = <String, int>{'palette_purple': 0, 'palette_orange': 5, 'palette_pink': 6};

const int _settleMs = 400;
const int _startupMs = 1500;
const int _slowViewMs = 1000;
const int _localeMs = 800;

const int _unsetId = -1;
const int _monthsOfEuroHistory = 12;
const double _euroOpeningDeposit = 2500;
const double _euroSalary = 3850;
const double _euroRent = -1450;
const double _euroGroceriesEarly = -186.40;
const double _euroGroceriesLate = -142.15;
const double _euroCafe = -24.80;
const double _euroGroceriesDrift = 3;
const int _daySalary = 1;
const int _dayRent = 3;
const int _dayGroceriesEarly = 9;
const int _dayCafe = 15;
const int _dayGroceriesLate = 21;

/// Saves the current frame of the app window as `<name>.png` in [_outputDirectory].
Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: _settleMs));
  await tester.pumpAndSettle();
  final RenderView view = tester.binding.renderViews.first;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    // The root layer is in physical pixels already: capture it at a ratio of 1.
    final ui.Image image = await layer.toImage(Offset.zero & view.flutterView.physicalSize);
    final ByteData? bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_outputDirectory/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Adds a EUR checking account with a year of categorized monthly activity to the loaded demo data,
/// so the video shows USD, CAD and EUR banks side by side. Nothing is saved.
void _addEuroBank() {
  final Account account = Account.fromJson(<String, dynamic>{
    'Id': _unsetId,
    'Name': 'Paris Checking',
    'AccountId': 'B0003',
    'Type': AccountType.checking.index,
    'Currency': 'EUR',
  });
  Data().accounts.appendNewMoneyObject(account, fireNotification: false);

  final int payeeSalary = Data().payees.getOrCreate('Studio Lumière').uniqueId;
  final int payeeRent = Data().payees.getOrCreate('Appartement Marais').uniqueId;
  final int payeeGroceries = Data().payees.getOrCreate('Monoprix').uniqueId;
  final int payeeCafe = Data().payees.getOrCreate('Café de Flore').uniqueId;
  final Map<int, int> categoryOfPayee = <int, int>{
    payeeSalary: Data().categories.getOrCreate('Salary', CategoryType.income).uniqueId,
    payeeRent: Data().categories.getOrCreate('Housing:Rent', CategoryType.expense).uniqueId,
    payeeGroceries: Data().categories.getOrCreate('Food:Grocery', CategoryType.expense).uniqueId,
    payeeCafe: Data().categories.getOrCreate('Food:Restaurant', CategoryType.expense).uniqueId,
  };

  void add(DateTime date, int payee, double amount, String memo) {
    Data().transactions.appendNewMoneyObject(
      Transaction.fromJSon(<String, dynamic>{
        'Id': _unsetId,
        'Account': account.fieldId.value,
        'Date': date,
        'Payee': payee,
        'Category': categoryOfPayee[payee],
        'Amount': amount,
        'Memo': memo,
      }, 0),
      fireNotification: false,
    );
  }

  final DateTime now = DateTime.now();
  add(DateTime(now.year - 1, now.month - 1, 1), payeeSalary, _euroOpeningDeposit, 'Opening deposit');
  for (int monthsAgo = _monthsOfEuroHistory; monthsAgo >= 1; monthsAgo--) {
    final DateTime month = DateTime(now.year, now.month - monthsAgo, 1);
    final double drift = monthsAgo * _euroGroceriesDrift;
    add(month.add(const Duration(days: _daySalary)), payeeSalary, _euroSalary, 'Salaire');
    add(month.add(const Duration(days: _dayRent)), payeeRent, _euroRent, 'Loyer');
    add(month.add(const Duration(days: _dayGroceriesEarly)), payeeGroceries, _euroGroceriesEarly - drift, 'Courses');
    add(month.add(const Duration(days: _dayCafe)), payeeCafe, _euroCafe, 'Petit-déjeuner');
    add(month.add(const Duration(days: _dayGroceriesLate)), payeeGroceries, _euroGroceriesLate + drift, 'Courses');
  }
  Data().recalculateBalances();
  Data().updateAll();
}

void main() {
  testWidgets('Promo video capture', skip: _outputDirectory.isEmpty, (WidgetTester tester) async {
    keepFramesWhileHidden(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SnackBarService.enableTestingMode();
    Directory(_outputDirectory).createSync(recursive: true);

    await app.main();
    await tester.pumpAndSettle();
    ThemeController.to.setThemeColor(_themeTealIndex);
    MyWindowManager.setAppWindowSize(_windowWidth, _windowHeight);
    await pump(tester, _startupMs);
    await _shot(tester, 'welcome');

    await tapOnText(tester, 'Use Demo Data');
    _addEuroBank();
    await tester.pumpAndSettle();

    await tapOnKeyString(tester, 'key_menu_accounts');
    await _shot(tester, 'accounts');

    await tapOnTextFromParentType(tester, ListView, 'Paris Checking');
    await sidePanelTabs(tester, expectDetails: false, expectChart: false);
    await _shot(tester, 'account_eur');

    await tapOnKeyString(tester, 'key_menu_cash flow');
    await _shot(tester, 'cash_flow');
    await tapOnText(tester, 'Trend');
    await _shot(tester, 'trend');
    await tapOnText(tester, 'Budget');
    await _shot(tester, 'budget');

    await tapOnKeyString(tester, 'key_menu_events');
    await tapOnTextFromParentType(tester, SidePanelHeader, 'Chart');
    await _shot(tester, 'events');

    await tapOnKeyString(tester, 'key_menu_ai assistant');
    await pump(tester, _slowViewMs);
    await _shot(tester, 'ai_assistant');

    await tapOnKeyString(tester, 'key_menu_transactions');
    await _shot(tester, 'transactions');

    await tapOnKeyString(tester, 'key_menu_categories');
    await _shot(tester, 'categories');

    await tapOnKeyString(tester, 'key_menu_investments');
    await _shot(tester, 'investments');

    await tapOnKey(tester, Constants.keyAppBarAddButton);
    await _shot(tester, 'import');
    await tapBackButton(tester);

    await tapOnKey(tester, Constants.keySettingsButton);
    await tapOnKeyString(tester, 'key_settings');
    await _shot(tester, 'settings_theme');
    await tapOnText(tester, 'English');
    await _shot(tester, 'language_menu');
    await tapOnText(tester, 'English', lastOneFound: true);
    await tapBackButton(tester);

    await tapOnKeyString(tester, 'key_menu_accounts');
    for (final String localeCode in <String>['fr', 'es', 'pt']) {
      PreferenceController.to.localeCode = localeCode;
      await pump(tester, _localeMs);
      await _shot(tester, 'locale_$localeCode');
    }
    PreferenceController.to.localeCode = 'en';
    await tester.pumpAndSettle();

    await tapOnKeyString(tester, 'key_menu_cash flow');
    await tapOnText(tester, 'Trend');
    for (final MapEntry<String, int> palette in _paletteShots.entries) {
      ThemeController.to.setThemeColor(palette.value);
      await _shot(tester, palette.key);
    }
    ThemeController.to.setThemeColor(_themeTealIndex);
    await tapOnKeyString(tester, 'key_toggle_mode');
    await _shot(tester, 'dark_cash_flow');
  });
}
