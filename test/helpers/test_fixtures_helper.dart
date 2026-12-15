import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/alias_type_helper.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// Theme with a distinct color per role, so each role is recognizable in assertions.
const MoneyThemeData testMoneyTheme = MoneyThemeData(
  success: Colors.green,
  warning: Colors.amber,
  error: Colors.red,
  disabled: Colors.grey,
  quantityPositive: Colors.blue,
  quantityNegative: Colors.orange,
  info: Colors.cyan,
);

/// Window size that fits the list views' columns.
const Size testWindowSize = Size(1100, 700);

/// Starts each test from an empty data file.
void resetTestData() {
  DataFileController.instance = DataFileController();
  Data().clearExistingData();
  DataAbstract.instance = Data();
}

/// Creates and appends a USD account named [name].
Account createTestAccount([String name = 'Checking']) {
  final Account account = Account();
  account.fieldName.value = name;
  account.fieldCurrency.value = 'USD';
  return Data().accounts.appendNewMoneyObject(account, fireNotification: false);
}

/// Creates and appends a category named [name] of [type].
Category createTestCategory(String name, [CategoryType type = CategoryType.expense]) {
  return Data().categories.appendNewMoneyObject(
    Category(id: -1, name: name, type: type, data: Data()),
    fireNotification: false,
  );
}

/// Creates and appends a security whose name and symbol are both [symbol].
Security createTestSecurity(String symbol) => Data().securities.appendNewMoneyObject(
  Security(
    id: -1,
    name: symbol,
    symbol: symbol,
    price: 1,
    lastPrice: 1,
    cuspid: '',
    securityType: 0,
    taxable: 0,
    priceDate: null,
  ),
  fireNotification: false,
);

/// Creates and appends a transaction on [account] of [amount] on [date] (May 1st 2024 when null) with [status],
/// for the payee named [payeeName] (none when null), in [category] (none when null), with the bank text
/// [originalPayee]; [isTransfer] links it to another transaction.
Transaction createTestTransaction(
  Account account,
  String? payeeName, {
  Category? category,
  String originalPayee = '',
  bool isTransfer = false,
  double amount = 0,
  DateTime? date,
  TransactionStatus status = TransactionStatus.none,
}) {
  final Transaction transaction = Transaction(date: date ?? DateTime(2024, 5, 1), status: status);
  transaction.fieldAccountId.value = account.uniqueId;
  transaction.fieldPayee.value = payeeName == null
      ? -1
      : Data().payees.getOrCreate(payeeName, fireNotification: false).uniqueId;
  transaction.fieldCategoryId.value = category?.uniqueId ?? -1;
  transaction.fieldOriginalPayee.value = originalPayee;
  transaction.fieldAmount.value.setAmount(amount);
  transaction.fieldTransfer.value = isTransfer ? 1 : -1;
  transaction.fieldTransferSplit.value = -1;
  Data().appendNewTransaction(transaction, fireNotification: false);
  return transaction;
}

/// Appends an alias of [type] mapping [pattern] to [payee].
Alias createTestAlias(String pattern, Payee payee, {AliasType type = AliasType.regex}) =>
    Data().aliases.appendNewMoneyObject(
      Alias(id: -1, pattern: pattern, flags: type.index, payeeId: payee.uniqueId, data: Data()),
      fireNotification: false,
    );

/// Creates and registers the app-scoped controllers the list views need; undo with [disposeTestServices].
AppServices createTestServices() {
  final PreferenceController preferences = PreferenceController();
  final AppServices services = AppServices(
    listControllerMain: ListControllerMain(),
    listControllerSidePanel: ListControllerSidePanel(),
    navigationController: NavigationController(preferences: preferences),
    preferenceController: preferences,
    themeController: ThemeController(),
  );
  AppScope.register(services);
  return services;
}

/// Releases what [createTestServices] made, along with the test data and snack bars.
void disposeTestServices(AppServices services) {
  SnackBarService.clearQueue();
  Data().clearExistingData();
  services.listControllerMain.dispose();
  services.listControllerSidePanel.dispose();
  PreferenceController.instance = null;
  NavigationController.instance = null;
  ThemeController.instance = null;
  DataFileController.instance = null;
}

/// Sizes the test window to [size] logical pixels until the test ends.
void setTestWindowSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps [page] in an app laid out like fMoney's, in a window of [size], which can show dialogs, banners and
/// snack bars.
Future<void> pumpTestApp(WidgetTester tester, AppServices services, Widget page, {Size size = testWindowSize}) async {
  setTestWindowSize(tester, size);
  await tester.pumpWidget(
    AppScope(
      services: services,
      child: MaterialApp(
        navigatorKey: AppRouter.navigatorKey,
        scaffoldMessengerKey: SnackBarService.scaffoldKey,
        theme: services.themeController.themeData,
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Caption of the button [pumpDialogOpener] taps.
const String dialogOpenerCaption = 'open';

/// Pumps an app in [theme], in a window of [size] (the default test view when null), whose button runs [open]
/// with a context under the navigator, then taps it and settles; when [settle] is false (a dialog that animates
/// forever, such as a spinner) it lets one second pass instead.
Future<void> pumpDialogOpener(
  WidgetTester tester,
  void Function(BuildContext context) open, {
  Size? size,
  ThemeData? theme,
  bool settle = true,
}) async {
  if (size != null) {
    setTestWindowSize(tester, size);
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) =>
              TextButton(onPressed: () => open(context), child: const Text(dialogOpenerCaption)),
        ),
      ),
    ),
  );
  await tester.tap(find.text(dialogOpenerCaption));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Drops the queued snack bars and lets the shown one time out, so no timer outlives the test.
Future<void> dismissSnackBars(WidgetTester tester) async {
  SnackBarService.clearQueue();
  await tester.pumpAndSettle(const Duration(seconds: 10));
}

/// Mocks the platform clipboard for this test and returns the list each text the app copies is added to.
List<String> recordClipboard(WidgetTester tester) {
  final List<String> copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copied;
}
