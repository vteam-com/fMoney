import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/transactions_import_list_preview_widget.dart';
import 'package:money/widgets/pickers/picker_panel.dart';

import '../helpers/test_fixtures_helper.dart';

/// Builds a cash entry dated [day] of June 2024 for [name] and [amount], with optional memo, number and fitid.
ImportEntry _entry(
  int day,
  String name,
  double amount, {
  String memo = '',
  String number = '',
  String fitid = '',
}) {
  return ImportEntry(
    type: '',
    date: DateTime(2024, 6, day),
    amount: amount,
    name: name,
    fitid: fitid,
    memo: memo,
    number: number,
  );
}

/// Builds a stock entry on day [day] with [action], [symbol] and [quantity] shares at [price].
ImportEntry _stockEntry(int day, String action, String symbol, double quantity, double price, double amount) {
  return ImportEntry(
    type: '',
    date: DateTime(2024, 6, day),
    amount: amount,
    name: '$symbol Corp',
    fitid: '',
    stockAction: action,
    stockSymbol: symbol,
    stockQuantity: quantity,
    stockPrice: price,
  );
}

/// Builds import data of [fileType] holding [entries] for [account].
ImportData _importData(List<ImportEntry> entries, {Account? account, String fileType = 'QFX'}) {
  final ImportData data = ImportData()
    ..fileType = fileType
    ..account = account;
  data.entries.addAll(entries);
  return data;
}

/// Creates an open account named [name]; test accounts start with every flag set, closed included.
Account _openAccount(String name) => createTestAccount(name)..fieldFlags.value = 0;

/// Returns the localized import count message for [count] transactions into [account].
String _importedMessage(int count, Account account) => AppL10n.tr(
  AppTranslationKeys.importedTransactionsIntoAccount,
  params: <String, String>{'count': count.toString(), 'account': account.fieldName.value},
);

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps a page whose button shows the import confirmation of [importData].
  Future<void> launch(WidgetTester tester, ImportData importData) async {
    await pumpTestApp(
      tester,
      services,
      Builder(
        builder: (BuildContext context) => ElevatedButton(
          onPressed: () => showAndConfirmTransactionToImport(context, importData, Data()),
          child: const Text('Launch'),
        ),
      ),
    );
    await tester.tap(find.text('Launch'));
    await tester.pumpAndSettle();
  }

  /// Taps the Import button of the confirmation dialog.
  Future<void> confirmImport(WidgetTester tester) async {
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.importWord)).last);
    await tester.pumpAndSettle();
  }

  testWidgets('refuses a file naming more than one source account', (WidgetTester tester) async {
    final ImportData data = _importData(<ImportEntry>[_entry(1, 'Rent', -900)], account: _openAccount('Checking'));
    data.sourceAccounts.addAll(<String>['111', '222']);

    await launch(tester, data);

    expect(
      find.text(
        AppL10n.tr(
          AppTranslationKeys.importFileHasMultipleAccounts,
          params: <String, String>{'fileType': 'QFX', 'count': '2'},
        ),
      ),
      findsOneWidget,
    );
    expect(find.byType(ImportTransactionsListPreview), findsNothing);
    await dismissSnackBars(tester);
  });

  testWidgets('warns when there is no account to import into', (WidgetTester tester) async {
    await launch(tester, _importData(<ImportEntry>[_entry(1, 'Rent', -900)]));

    expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoOpenAccountsAvailableForImport)), findsOneWidget);
    expect(find.byType(PickerPanel), findsNothing);
    await dismissSnackBars(tester);
  });

  testWidgets('investment data with only cash accounts has no account to import into', (WidgetTester tester) async {
    _openAccount('Checking');
    final ImportData data = _importData(<ImportEntry>[_entry(1, 'Rent', -900)])..accountType = AccountType.investment;

    await launch(tester, data);

    expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoOpenAccountsAvailableForImport)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('stock rows only offer investment accounts, then import the picked one', (WidgetTester tester) async {
    _openAccount('Checking');
    final Account brokerage = _openAccount('Brokerage')..fieldType.value = AccountType.investment;

    await launch(
      tester,
      _importData(<ImportEntry>[_stockEntry(3, 'YOU BOUGHT', 'ACME', 10, 12.5, -125)], fileType: 'CSV'),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
    expect(find.text('Checking'), findsNothing);

    await tester.tap(find.text('Brokerage'));
    await tester.pumpAndSettle();

    expect(
      find.text(AppL10n.tr(AppTranslationKeys.importFileType, params: <String, String>{'fileType': 'CSV'})),
      findsOneWidget,
    );
    expect(find.text(AppL10n.tr(AppTranslationKeys.quantity)), findsOneWidget);

    await confirmImport(tester);

    final Transaction transaction = Data().transactions.iterableList().single;
    expect(transaction.fieldAccountId.value, brokerage.uniqueId);
    expect(transaction.fieldCategoryId.value, Data().categories.investmentDebit.fieldId.value);
    final Investment investment = Data().investments.get(transaction.uniqueId)!;
    expect(investment.fieldUnits.value, 10);
    expect(investment.fieldInvestmentType.value, InvestmentType.buy.index);
    expect(find.text(_importedMessage(1, brokerage)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('imports cash entries into the file account with memo, number and fitid', (WidgetTester tester) async {
    final Account checking = _openAccount('Checking');

    await launch(
      tester,
      _importData(<ImportEntry>[
        _entry(1, 'Rent', -900, memo: 'June rent', number: '1001', fitid: 'F1'),
        _entry(2, 'Salary', 2500),
      ], account: checking),
    );

    expect(
      find.text(
        AppL10n.tr(
          AppTranslationKeys.transactionsFoundInFileToImport,
          params: <String, String>{'count': '2', 'fileType': 'QFX', 'account': 'Checking'},
        ),
      ),
      findsOneWidget,
    );

    await confirmImport(tester);

    final List<Transaction> added = Data().transactions.iterableList().toList();
    expect(added.length, 2);
    final Transaction rent = added.firstWhere((Transaction t) => t.payeeName == 'Rent');
    expect(rent.fieldMemo.value, 'June rent');
    expect(rent.fieldNumber.value, '1001');
    expect(rent.fieldFitid.value, 'F1');
    expect(find.text(_importedMessage(2, checking)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('maps sell and dividend actions to the investment categories', (WidgetTester tester) async {
    final Account brokerage = _openAccount('Brokerage')..fieldType.value = AccountType.investment;

    await launch(
      tester,
      _importData(<ImportEntry>[
        _stockEntry(4, 'SOLD', 'ACME', -5, 13, 65),
        _stockEntry(5, 'DIVIDEND RECEIVED', 'ACME', 0, 0, 3),
        _stockEntry(6, '', 'ACME', 2, 14, -28),
        _stockEntry(7, 'TRANSFER', 'ACME', 0, 0, 1),
      ], account: brokerage),
    );
    await confirmImport(tester);

    final List<Transaction> added = Data().transactions.iterableList().toList();
    expect(added.length, 4);

    /// Returns the category id of the transaction added on [day] of June.
    int categoryOn(int day) =>
        added.firstWhere((Transaction t) => t.fieldDateTime.value!.day == day).fieldCategoryId.value;
    expect(categoryOn(4), Data().categories.investmentCredit.fieldId.value);
    expect(categoryOn(5), Data().categories.investmentDividends.fieldId.value);
    expect(categoryOn(6), Data().categories.investmentDebit.fieldId.value);
    // Without an action or a quantity there is no position event, so no investment category either.
    expect(Data().investments.length, 3);
    await dismissSnackBars(tester);
  });

  testWidgets('entries already in the account are not added again', (WidgetTester tester) async {
    final Account checking = _openAccount('Checking');
    final ImportData data = _importData(<ImportEntry>[_entry(1, 'Rent', -900)], account: checking);

    await launch(tester, data);
    await confirmImport(tester);
    expect(Data().transactions.length, 1);
    await dismissSnackBars(tester);

    await tester.tap(find.text('Launch'));
    await tester.pumpAndSettle();
    await confirmImport(tester);

    expect(Data().transactions.length, 1);
    expect(find.text(_importedMessage(0, checking)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('showImportSkippedRowsWarning reports imported and skipped counts', (WidgetTester tester) async {
    await pumpTestApp(tester, services, const SizedBox());
    final ImportData data = _importData(<ImportEntry>[_entry(1, 'Rent', -900)]);
    data.diagnostics.incrementSkipped('badDate');

    showImportSkippedRowsWarning(data);
    await tester.pumpAndSettle();

    expect(
      find.text(
        AppL10n.tr(
          AppTranslationKeys.importRowsParsedAndSkipped,
          params: <String, String>{'fileType': 'QFX', 'imported': '1', 'skipped': '1'},
        ),
      ),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });
}
