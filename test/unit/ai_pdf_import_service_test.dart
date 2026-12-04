import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/services/bank_statement_pdf_service.dart';
import 'package:money/data/services/ollama_service.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/views/imports/shared/ai_pdf_import_service.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_ollama_server_helper.dart';

/// Path of the statement every test imports; nothing is read from it.
const String _pdfPath = '/statements/october.pdf';

/// Statement text the heuristic parser reads as one USD transaction with account hints.
const String _statementText = '''
Bank Statement
Account Number: 1234-5678
03/02/2025 COFFEE SHOP 4.50
Ending Balance: \$100.00
''';

/// Text that identifies the account hints prompt.
const String _hintsPromptMarker = 'Extract account identifiers';

/// Text that identifies the transaction review prompt.
const String _reviewPromptMarker = 'financial transaction extraction engine';

/// A [BankStatementPdfService] that returns fixed text instead of reading a PDF.
class _FixedTextPdfService extends BankStatementPdfService {
  /// Creates a service whose PDFs all contain [text].
  const _FixedTextPdfService(this.text);

  /// Text returned for every PDF.
  final String text;

  @override
  Future<String> extractTextFromPdfFile(String filePath) async => text;
}

/// Returns a fake Ollama that answers the account hints prompt with [hints] and the review prompt with
/// [review] as the model's `response` text; a null text leaves `response` out of the reply.
FakeOllamaServer _ollamaAnswering({String? hints, String? review}) {
  return FakeOllamaServer((FakeOllamaRequest request) {
    final String prompt = request.json['prompt'] as String;
    final String? response = prompt.contains(_hintsPromptMarker) ? hints : review;
    return FakeOllamaReply.json(<String, dynamic>{'response': ?response});
  });
}

/// Returns the prompt of the request in [server] containing [marker].
String _promptContaining(FakeOllamaServer server, String marker) {
  return server.requests
      .map((FakeOllamaRequest request) => request.json['prompt'] as String)
      .singleWhere((String prompt) => prompt.contains(marker));
}

/// Imports [_pdfPath] whose text is [text] with Ollama answered by [server].
Future<BankStatementParseResult> _import(FakeOllamaServer server, {String text = _statementText}) {
  return server.run(
    () => AiPdfImportService(bankStatementPdfService: _FixedTextPdfService(text)).parsePdfStatement(
      filePath: _pdfPath,
    ),
  );
}

/// Returns `date|description|amount` for each transaction of [result], for compact comparisons.
List<String> _rows(BankStatementParseResult result) => <String>[
  for (final BankStatementTransactionRecord row in result.transactions)
    '${row.date.toIso8601String().substring(0, 10)}|${row.description}|${row.amount}',
];

/// Pumps an app whose scaffold messenger can show the import warnings.
Future<void> _pumpApp(WidgetTester tester) {
  return tester.pumpWidget(
    MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      scaffoldMessengerKey: SnackBarService.scaffoldKey,
      home: const Scaffold(),
    ),
  );
}

/// Returns the warning shown when [skipped] PDF rows were dropped and [imported] kept.
String _skippedRowsMessage({required int imported, required int skipped}) {
  return AppL10n.tr(
    AppTranslationKeys.importRowsParsedAndSkipped,
    params: <String, String>{'fileType': 'PDF', 'imported': '$imported', 'skipped': '$skipped'},
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{'selected_ollama_model': 'gemma3:4b'});
    OllamaService.selectedModel = '';
    OllamaService.statusCheckOverride = () async => OllamaStatus(isInstalled: true, isRunning: true);
  });

  tearDown(() {
    OllamaService.statusCheckOverride = null;
  });

  group('AiPdfImportService.parsePdfStatement without a usable Ollama', () {
    test('returns the heuristic result when Ollama is not installed, without asking it anything', () async {
      OllamaService.statusCheckOverride = () async => OllamaStatus(isInstalled: false, isRunning: false);
      final FakeOllamaServer server = _ollamaAnswering(review: '[]');

      final BankStatementParseResult result = await _import(server);

      expect(server.requests, isEmpty);
      expect(_rows(result), <String>['2025-03-02|COFFEE SHOP|4.50']);
      expect(result.accountHints, containsAll(<String>['12345678', '5678']));
      expect(result.detectedCurrencyCode, 'USD');
      expect(result.isBankStatement, isTrue);
    });

    test('lists the models and falls back when none is selected or installed', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => FakeOllamaReply.json(<String, dynamic>{'models': <Map<String, dynamic>>[]}),
      );

      final BankStatementParseResult result = await _import(server);

      expect(server.requests.single.uri.path, '/api/tags');
      expect(_rows(result), <String>['2025-03-02|COFFEE SHOP|4.50']);
    });

    test('keeps the heuristic result when Ollama fails', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(500, 'out of memory'));

      final BankStatementParseResult result = await _import(server);

      expect(_rows(result), <String>['2025-03-02|COFFEE SHOP|4.50']);
      expect(result.accountHints, unorderedEquals(<String>['12345678', '5678']));
    });

    test('keeps the heuristic result when the model answers nothing or no JSON', () async {
      for (final String? answer in <String?>[null, '   ', 'Sorry, I cannot read this statement.']) {
        final BankStatementParseResult result = await _import(_ollamaAnswering(hints: answer, review: answer));

        expect(_rows(result), <String>['2025-03-02|COFFEE SHOP|4.50'], reason: 'answer: $answer');
        expect(result.accountHints, unorderedEquals(<String>['12345678', '5678']), reason: 'answer: $answer');
      }
    });
  });

  group('AiPdfImportService.parsePdfStatement with Ollama', () {
    test('uses the AI rows from a fenced JSON answer and merges the AI account hints', () async {
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '```json\n["ES12-3456", "12", "ES12-3456", "  Gold Card  "]\n```',
        review: '''
Here are the transactions:
```json
[
  {"date": "2025-02-03", "description": " ENDESA ENERGIA ", "amount": "-32,67", "currency": "eur"},
  {"date": "2025-02-17T00:00:00", "description": "SALARY", "amount": "+2.500,00", "currency": "EUR"}
]
```''',
      );

      final BankStatementParseResult result = await _import(server);

      expect(_rows(result), <String>['2025-02-03|ENDESA ENERGIA|-32,67', '2025-02-17|SALARY|+2.500,00']);
      expect(result.accountHints, unorderedEquals(<String>['ES12-3456', 'Gold Card']));
      expect(result.filePath, _pdfPath);
      expect(result.fileName, 'october.pdf');
      expect(result.rawText, _statementText);
      expect(result.isBankStatement, isTrue);
      expect(result.statementBalance, isNull);
      // The currency the text parser found wins over the one the AI reported.
      expect(result.detectedCurrencyCode, 'USD');
    });

    test('uses the most frequent AI currency when the text names none', () async {
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '[]',
        review: '''
[
  {"date": "2025-02-03", "description": "A", "amount": "1,00", "currency": "gbp"},
  {"date": "2025-02-04", "description": "B", "amount": "2,00", "currency": "EUR"},
  {"date": "2025-02-05", "description": "C", "amount": "3,00", "currency": "eur"},
  {"date": "2025-02-06", "description": "D", "amount": "4,00", "currency": "euro"}
]''',
      );

      final BankStatementParseResult result = await _import(server, text: 'Statement 2025');

      expect(result.transactions, hasLength(4));
      expect(result.detectedCurrencyCode, 'EUR');
      expect(result.accountHints, isEmpty);
    });

    test('reads rows and currency from an object with a transactions list, and hints from accountHints', () async {
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '{"accountHints": ["****9012", 9012, "ab"]}',
        review:
            '{"transactions": [{"date": "2025-02-03", "description": "RENT", "amount": "-900", "currency": "CAD"}]}',
      );

      final BankStatementParseResult result = await _import(server, text: 'Statement 2025');

      expect(_rows(result), <String>['2025-02-03|RENT|-900']);
      expect(result.detectedCurrencyCode, 'CAD');
      expect(result.accountHints, unorderedEquals(<String>['****9012', '9012']));
    });

    test('reads a single row returned as one object', () async {
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '"not a list"',
        review: 'Result: {"date": "2025-02-03", "description": "TOLL", "amount": "-2,10", "currency": "dollars"}',
      );

      final BankStatementParseResult result = await _import(server, text: 'Statement 2025');

      expect(_rows(result), <String>['2025-02-03|TOLL|-2,10']);
      expect(result.detectedCurrencyCode, isNull);
    });

    test('falls back to the text parser, keeping the AI hints, when the AI returns no usable row', () async {
      for (final String review in <String>[
        '[]',
        '{"summary": "nothing"}',
        '{"date": [], "description": [], "amount": []}',
        '[{"date": "yesterday", "description": "X", "amount": "1"}]',
      ]) {
        final BankStatementParseResult result = await _import(_ollamaAnswering(hints: '["IBAN-ES99"]', review: review));

        expect(_rows(result), <String>['2025-03-02|COFFEE SHOP|4.50'], reason: 'review: $review');
        expect(result.accountHints, unorderedEquals(<String>['12345678', '5678', 'IBAN-ES99']), reason: review);
        expect(result.detectedCurrencyCode, 'USD', reason: 'review: $review');
      }
    });
  });

  group('AiPdfImportService prompts', () {
    test('asks for the selected model, splitting packed rows for the review but not for the account hints', () async {
      final FakeOllamaServer server = _ollamaAnswering(hints: '[]', review: '[]');
      const String packedText = 'Account movementsPREVIOUS BALANCE 10,0003-02-25 SHOP 1,0004-02-25 BAR 2,00';

      await _import(server, text: packedText);

      expect(server.requests, hasLength(2));
      for (final FakeOllamaRequest request in server.requests) {
        expect(request.uri.path, '/api/generate');
        expect(request.json['model'], 'gemma3:4b');
      }
      expect(
        _promptContaining(server, _reviewPromptMarker),
        contains(
          'PDF_TEXT_START\nAccount movements\nPREVIOUS BALANCE 10,00\n03-02-25 SHOP 1,00\n04-02-25 BAR 2,00\nPDF_TEXT_END',
        ),
      );
      expect(_promptContaining(server, _hintsPromptMarker), contains('PDF_TEXT_START\n$packedText\nPDF_TEXT_END'));
    });

    test('sends at most 45,000 characters of statement text', () async {
      final FakeOllamaServer server = _ollamaAnswering(hints: '[]', review: '[]');

      await _import(server, text: 'x' * 50000);

      for (final String marker in <String>[_hintsPromptMarker, _reviewPromptMarker]) {
        final String prompt = _promptContaining(server, marker);
        expect(prompt, contains('PDF_TEXT_START\n${'x' * 45000}\nPDF_TEXT_END'));
        expect(prompt, isNot(contains('x' * 45001)));
      }
    });
  });

  group('AiPdfImportService dropped AI rows', () {
    setUp(SnackBarService.clearQueue);

    testWidgets('warns how many AI rows were dropped for an unreadable date, description or amount', (
      WidgetTester tester,
    ) async {
      await _pumpApp(tester);
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '[]',
        review: '''
[
  {"date": "2025-02-03", "description": "KEPT", "amount": "-1,00"},
  {"date": "not a date", "description": "BAD DATE", "amount": "-2,00"},
  {"date": "2025-02-04", "description": "  ", "amount": "-3,00"},
  {"date": "2025-02-05", "description": "NO AMOUNT"},
  "not a row"
]''',
      );

      final BankStatementParseResult result = await _import(server, text: 'Statement 2025');
      await tester.pump();

      expect(_rows(result), <String>['2025-02-03|KEPT|-1,00']);
      expect(find.text(_skippedRowsMessage(imported: 1, skipped: 4)), findsOneWidget);

      SnackBarService.clearQueue();
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('reads rows from parallel arrays up to the shortest one, warning about the extra dates', (
      WidgetTester tester,
    ) async {
      await _pumpApp(tester);
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '{"other": []}',
        review: '''
{"date": ["2025-02-03", "2025-02-04", "2025-02-05"],
 "description": ["GAS", "FOOD"],
 "amount": ["-40,00", "-12,50", "-1,00"],
 "currency": "chf"}''',
      );

      final BankStatementParseResult result = await _import(server, text: 'Statement 2025');
      await tester.pump();

      expect(_rows(result), <String>['2025-02-03|GAS|-40,00', '2025-02-04|FOOD|-12,50']);
      expect(result.detectedCurrencyCode, 'CHF');
      expect(result.accountHints, isEmpty);
      expect(find.text(_skippedRowsMessage(imported: 2, skipped: 1)), findsOneWidget);

      SnackBarService.clearQueue();
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });

    testWidgets('shows no warning when every AI row is kept', (WidgetTester tester) async {
      await _pumpApp(tester);
      final FakeOllamaServer server = _ollamaAnswering(
        hints: '[]',
        review: '[{"date": "2025-02-03", "description": "KEPT", "amount": "-1,00"}]',
      );

      await _import(server, text: 'Statement 2025');
      await tester.pump();

      expect(find.byKey(const Key('key_snackbar')), findsNothing);
    });
  });
}
