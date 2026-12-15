import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/services/bank_statement_pdf_service.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/helpers/account_selection_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/shared/ai_pdf_import_service.dart';
import 'package:money/views/imports/shared/transactions_import_panel.dart';
import 'package:money/views/imports/shared/transactions_text_import_view.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// AI PDF service fake that returns [result], or throws when [error] is set, without reading any file.
class _FakeAiPdfImportService extends AiPdfImportService {
  /// Creates a fake answering [result], or failing with [error].
  const _FakeAiPdfImportService({this.result, this.error});

  /// Statement returned by [parsePdfStatement].
  final BankStatementParseResult? result;

  /// Error thrown by [parsePdfStatement] when not null.
  final Object? error;

  @override
  Future<BankStatementParseResult> parsePdfStatement({required String filePath}) async {
    if (error != null) {
      throw error!;
    }
    return result!;
  }
}

/// AI PDF service fake whose parsing completes only when the test completes [completer].
class _PendingAiPdfImportService extends AiPdfImportService {
  /// Creates a fake waiting on [completer].
  const _PendingAiPdfImportService(this.completer);

  /// Completed by the test to finish parsing.
  final Completer<BankStatementParseResult> completer;

  @override
  Future<BankStatementParseResult> parsePdfStatement({required String filePath}) => completer.future;
}

/// Builds a statement with [transactions], [accountHints] and [currency] for the fake AI service.
BankStatementParseResult _statement({
  List<BankStatementTransactionRecord> transactions = const <BankStatementTransactionRecord>[],
  List<String> accountHints = const <String>[],
  bool isBankStatement = true,
  String? currency,
}) {
  return BankStatementParseResult(
    filePath: '/statements/june.pdf',
    fileName: 'june.pdf',
    rawText: '',
    transactions: transactions,
    accountHints: accountHints,
    isBankStatement: isBankStatement,
    detectedCurrencyCode: currency,
  );
}

/// Two transactions, one with a delimiter and a line break in its description.
final List<BankStatementTransactionRecord> _twoRecords = <BankStatementTransactionRecord>[
  BankStatementTransactionRecord(date: DateTime(2024, 6, 3), description: 'Coffee; Shop\nDowntown', amount: '-4.50'),
  BankStatementTransactionRecord(date: DateTime(2024, 6, 5), description: 'Salary', amount: '1000.00'),
];

/// Pumps a page whose button runs [onPressed] with a context under the app navigator.
Future<void> _pumpLauncher(
  WidgetTester tester,
  AppServices services,
  void Function(BuildContext context) onPressed,
) async {
  await pumpTestApp(
    tester,
    services,
    Builder(
      builder: (BuildContext context) =>
          ElevatedButton(onPressed: () => onPressed(context), child: const Text('Launch')),
    ),
  );
}

/// Creates an open account named [name]; test accounts start with every flag set, closed included.
Account _openAccount(String name) => createTestAccount(name)..fieldFlags.value = 0;

/// Returns the import panel currently shown.
ImportTransactionsPanel _panel(WidgetTester tester) =>
    tester.widget<ImportTransactionsPanel>(find.byType(ImportTransactionsPanel));

void main() {
  late AppServices services;
  late Account checking;

  setUp(() async {
    resetTestData();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    services = createTestServices();
    // Loaded preferences remember the account matched from a statement.
    await services.preferenceController.init();
    checking = _openAccount('Checking');
  });

  tearDown(() => disposeTestServices(services));

  group('showImportTransactionsFromPdfUsingAi', () {
    /// Launches the PDF import of [path] with [service] and settles.
    Future<void> launchPdf(WidgetTester tester, AiPdfImportService service, {String path = '/s/june.pdf'}) async {
      await _pumpLauncher(
        tester,
        services,
        (BuildContext context) => showImportTransactionsFromPdfUsingAi(
          context: context,
          pdfFilePath: path,
          data: Data(),
          aiPdfImportService: service,
        ),
      );
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();
    }

    testWidgets('an empty path opens nothing', (WidgetTester tester) async {
      await launchPdf(tester, const _FakeAiPdfImportService(error: 'not called'), path: '');

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(SimpleDialog), findsNothing);
    });

    testWidgets('a parsing failure tells the user the PDF cannot be read', (WidgetTester tester) async {
      await launchPdf(tester, const _FakeAiPdfImportService(error: 'Ollama down'));

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.aiReadingPdfStatement)), findsNothing);
      expect(find.byType(ImportTransactionsPanel), findsNothing);
    });

    testWidgets('a document that is not a bank statement is rejected', (WidgetTester tester) async {
      await launchPdf(
        tester,
        _FakeAiPdfImportService(result: _statement(transactions: _twoRecords, isBankStatement: false)),
      );

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiPdfNotBankStatement)), findsOneWidget);
      expect(find.byType(ImportTransactionsPanel), findsNothing);
    });

    testWidgets('a statement without transactions is rejected', (WidgetTester tester) async {
      await launchPdf(tester, _FakeAiPdfImportService(result: _statement()));

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiPdfNotBankStatement)), findsOneWidget);
    });

    testWidgets('shows the loading dialog while the statement is read', (WidgetTester tester) async {
      final Completer<BankStatementParseResult> completer = Completer<BankStatementParseResult>();
      await _pumpLauncher(
        tester,
        services,
        (BuildContext context) => showImportTransactionsFromPdfUsingAi(
          context: context,
          pdfFilePath: '/s/june.pdf',
          data: Data(),
          aiPdfImportService: _PendingAiPdfImportService(completer),
        ),
      );
      await tester.tap(find.text('Launch'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining(AppL10n.tr(AppTranslationKeys.aiReadingPdfStatement)), findsOneWidget);
      expect(find.textContaining(AppL10n.tr(AppTranslationKeys.checkingOllamaStatus)), findsOneWidget);

      completer.complete(_statement());
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.tr(AppTranslationKeys.aiReadingPdfStatement)), findsNothing);
      expect(find.text(AppL10n.tr(AppTranslationKeys.aiPdfNotBankStatement)), findsOneWidget);
    });

    testWidgets('matches the account by its number and pre-fills the import text', (WidgetTester tester) async {
      _openAccount('Savings').fieldAccountId.value = '000-111-2222';
      final Account visa = _openAccount('Visa');
      visa.fieldAccountId.value = 'VISA-5555-1234';

      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['', 'xxxx1234'], currency: ' usd '),
        ),
      );

      final ImportTransactionsPanel panel = _panel(tester);
      expect(panel.account, same(visa));
      expect(panel.inputText, '2024-06-03; Coffee  Shop Downtown; -4.50\n2024-06-05; Salary; 1000.00');
      expect(panel.preferredCurrencyCode, 'USD');
      expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoMatchingAccountFound)), findsNothing);
    });

    testWidgets('matches the account by its name and keeps the detected currency', (WidgetTester tester) async {
      final Account euro = _openAccount('Euro Savings');
      euro.fieldCurrency.value = 'EUR';
      final Account brokerage = _openAccount('Brokerage');
      brokerage.fieldOfxAccountId.value = 'OFX-7777-9999';

      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['euro'], currency: 'eur'),
        ),
      );

      expect(_panel(tester).account, same(euro));
      expect(_panel(tester).preferredCurrencyCode, 'EUR');
    });

    testWidgets('matches the account by its exact account id', (WidgetTester tester) async {
      _openAccount('Other 2222');
      final Account savings = _openAccount('Savings');
      savings.fieldAccountId.value = '000-111-2222';

      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['000 111 2222']),
        ),
      );

      expect(_panel(tester).account, same(savings));
    });

    testWidgets('without an app navigator the failure is only logged', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () => showImportTransactionsFromPdfUsingAi(
                context: context,
                pdfFilePath: '/s/june.pdf',
                data: Data(),
                aiPdfImportService: const _FakeAiPdfImportService(error: 'Ollama down'),
              ),
              child: const Text('Launch'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)), findsNothing);
      expect(find.text(AppL10n.tr(AppTranslationKeys.aiReadingPdfStatement)), findsNothing);
    });

    testWidgets('matches an exact OFX id and the last four digits of an OFX id', (WidgetTester tester) async {
      final Account brokerage = _openAccount('Brokerage');
      brokerage.fieldOfxAccountId.value = 'OFX-7777-9999';

      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['ofx77779999']),
        ),
      );
      expect(_panel(tester).account, same(brokerage));
    });

    testWidgets('warns about an unknown account number before importing into the current account', (
      WidgetTester tester,
    ) async {
      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['  ', 'Acct 9876543'], currency: ' '),
        ),
      );

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoMatchingAccountFound)), findsOneWidget);
      expect(find.text('Acct 9876543'), findsOneWidget);
      expect(find.byType(ImportTransactionsPanel), findsNothing);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.continueLabel)));
      await tester.pumpAndSettle();

      expect(_panel(tester).account, same(checking));
      // A blank detected currency falls back to the account currency.
      expect(_panel(tester).preferredCurrencyCode, 'USD');
    });

    testWidgets('opens the import without a warning when no hint looks like an account number', (
      WidgetTester tester,
    ) async {
      await launchPdf(
        tester,
        _FakeAiPdfImportService(
          result: _statement(transactions: _twoRecords, accountHints: <String>['abc']),
        ),
      );

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoMatchingAccountFound)), findsNothing);
      expect(_panel(tester).account, same(checking));
    });
  });

  group('showImportTransactionsFromTextInput', () {
    /// Opens the text import dialog with [text] and settles.
    Future<void> openTextImport(WidgetTester tester, [String? text]) async {
      await _pumpLauncher(
        tester,
        services,
        (BuildContext context) => showImportTransactionsFromTextInput(context, Data(), text),
      );
      await tester.tap(find.text('Launch'));
      await tester.pumpAndSettle();
    }

    testWidgets('Import with no text says there is nothing to import', (WidgetTester tester) async {
      await openTextImport(tester);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.importWord)));
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.tr(AppTranslationKeys.nothingToImport)), findsOneWidget);
      expect(Data().transactions.length, 0);
    });

    testWidgets('Import adds each parsed row to the selected account', (WidgetTester tester) async {
      await openTextImport(tester, '2024-06-03; Coffee Shop; -4.50\n2024-06-05; Salary; 1000.00');

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.importWord)));
      await tester.pumpAndSettle();

      final List<Transaction> added = Data().transactions.iterableList().toList();
      expect(added.length, 2);
      expect(added.every((Transaction t) => t.fieldAccountId.value == checking.uniqueId), isTrue);
      expect(added.map((Transaction t) => t.fieldAmount.value.asDouble()).toList(), <double>[-4.5, 1000.0]);
      expect(added.first.payeeName, 'Coffee Shop');
      expect(find.byType(ImportTransactionsPanel), findsNothing);
      expect(
        find.text(
          AppL10n.tr(AppTranslationKeys.transactionsAddedCount, params: <String, String>{'count': '2'}),
        ),
        findsOneWidget,
      );
      await dismissSnackBars(tester);
    });

    testWidgets('Import uses the account picked in the dialog', (WidgetTester tester) async {
      final Account savings = _openAccount('Savings');
      await openTextImport(tester, '2024-06-03; Coffee Shop; -4.50');

      await tester.enterText(
        find.descendant(of: find.byKey(Constants.keyAccountPicker), matching: find.byType(CupertinoTextField)),
        'Savings',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.importWord)));
      await tester.pumpAndSettle();

      expect(Data().transactions.iterableList().single.fieldAccountId.value, savings.uniqueId);
      // The picked account becomes the most recently used one.
      expect(getMostRecentlySelectedAccount(), same(savings));
      await dismissSnackBars(tester);
    });
  });

  group('addNewTransactions', () {
    testWidgets('warns with the message when there is nothing to add', (WidgetTester tester) async {
      await pumpTestApp(tester, services, const SizedBox());

      addNewTransactions(<Transaction>[], 'Nothing new', Data());
      await tester.pumpAndSettle();

      expect(find.text('Nothing new'), findsOneWidget);
      expect(Data().transactions.length, 0);
      await dismissSnackBars(tester);
    });

    testWidgets('appends the transactions and confirms', (WidgetTester tester) async {
      await pumpTestApp(tester, services, const SizedBox());

      final Transaction rent = Transaction.fromDateDescriptionAmount(checking, DateTime(2024, 6, 1), 'Rent', -900);
      int? idWhenAppended;

      addNewTransactions(
        <Transaction>[rent],
        'One added',
        Data(),
        onAppended: () => idWhenAppended = rent.uniqueId,
      );
      await tester.pumpAndSettle();

      expect(Data().transactions.length, 1);
      // The callback runs once the transaction is appended, so it already has its id.
      expect(idWhenAppended, isNot(-1));
      expect(Data().transactions.get(idWhenAppended!), same(rent));
      expect(find.text('One added'), findsOneWidget);
      expect(SnackBarService.scaffoldKey.currentState, isNotNull);
      await dismissSnackBars(tester);
    });
  });
}
