import 'dart:async';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/formats/csv_import_view.dart';
import 'package:money/views/imports/formats/investment_csv_import_view.dart';
import 'package:money/views/imports/formats/qfx_import_view.dart';
import 'package:money/views/imports/formats/qif_import_view.dart';
import 'package:money/views/imports/formats/xlsx_import_view.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/memory_file_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

/// Path of the in-memory file each test imports.
const String _filePath = '/statements/import_file';

/// Name of the account the imports go to.
const String _accountName = 'Checking';

/// Starts [importFile] on [bytes] served as [_filePath], then settles the dialogs it opens.
Future<void> _startImport(
  WidgetTester tester,
  List<int>? bytes,
  Future<void> Function(BuildContext context, String filePath, Data data) importFile,
) async {
  final BuildContext context = tester.element(find.byType(Scaffold));
  final Map<String, List<int>> files = <String, List<int>>{_filePath: ?bytes};
  unawaited(runWithMemoryFiles<Future<void>>(files, () => importFile(context, _filePath, Data())));
  await tester.pumpAndSettle();
}

/// Taps the dialog button captioned with the localized [key].
Future<void> _tapButton(WidgetTester tester, String key) async {
  await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(key)).last);
  await tester.pumpAndSettle();
}

/// Picks [_accountName] in the account picker, checks the preview announces [count] [fileType]
/// transactions, and confirms the import.
Future<void> _pickAccountAndImport(WidgetTester tester, {required int count, required String fileType}) async {
  expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
  await tester.tap(find.text(_accountName).last);
  await tester.pumpAndSettle();
  _expectPreview(count: count, fileType: fileType);
  await _tapButton(tester, AppTranslationKeys.importWord);
}

/// Checks the import preview announces [count] [fileType] transactions for [_accountName].
void _expectPreview({required int count, required String fileType}) {
  expect(
    find.text(
      AppL10n.tr(
        AppTranslationKeys.transactionsFoundInFileToImport,
        params: <String, String>{'count': '$count', 'fileType': fileType, 'account': _accountName},
      ),
    ),
    findsOneWidget,
  );
}

/// Expects a snack bar showing the localized message of [key] with [params].
void _expectSnackBar(String key, {Map<String, String>? params}) {
  expect(find.text(AppL10n.tr(key, params: params)), findsOneWidget);
}

/// Returns the transactions added to the data, sorted by date.
List<Transaction> _importedTransactions() =>
    Data().transactions.iterableList().toList()
      ..sort((Transaction a, Transaction b) => a.fieldDateTime.value!.compareTo(b.fieldDateTime.value!));

/// Builds an XLSX file holding [sheetXml] as its first sheet, with [sharedStringsXml] when given,
/// or a file without any sheet when [sheetXml] is null.
List<int> _xlsxBytes({String? sheetXml, String? sharedStringsXml}) {
  final Archive archive = Archive();
  if (sharedStringsXml != null) {
    archive.addFile(ArchiveFile.string('xl/sharedStrings.xml', sharedStringsXml));
  }
  archive.addFile(
    ArchiveFile.string(sheetXml == null ? 'xl/workbook.xml' : 'xl/worksheets/sheet1.xml', sheetXml ?? '<workbook/>'),
  );
  return ZipEncoder().encode(archive);
}

/// Wraps [rows], each a list of inline-string cells, into worksheet XML.
String _sheetXml(List<List<String>> rows) {
  final StringBuffer xml = StringBuffer('<worksheet><sheetData>');
  for (final List<String> row in rows) {
    xml.write('<row>');
    for (final String cell in row) {
      xml.write('<c t="inlineStr"><is><t>$cell</t></is></c>');
    }
    xml.write('</row>');
  }
  xml.write('</sheetData></worksheet>');
  return xml.toString();
}

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
    // createTestAccount leaves the flags unset, which reads as closed; imports only offer open accounts.
    createTestAccount(_accountName).isOpen = true;
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps an empty app page that the imports can open their dialogs over.
  Future<void> pumpApp(WidgetTester tester) => pumpTestApp(tester, services, const SizedBox());

  group('importCSV', () {
    testWidgets('maps the columns, then imports every row into the picked account', (WidgetTester tester) async {
      await pumpApp(tester);
      final String csv = <String>[
        'Date,Description,Amount',
        for (int day = 1; day <= 6; day++) '2024-03-0$day,Shop $day,-$day.50',
      ].join('\n');

      await _startImport(tester, utf8.encode(csv), importCSV);
      expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsOneWidget);
      await _tapButton(tester, AppTranslationKeys.confirm);
      await _pickAccountAndImport(tester, count: 6, fileType: SharedStrings.fileTypeCsv);

      final List<Transaction> imported = _importedTransactions();
      expect(imported, hasLength(6));
      expect(imported.first.fieldDateTime.value, DateTime(2024, 3, 1));
      expect(imported.first.fieldAmount.value.asDouble(), -1.5);
      await dismissSnackBars(tester);
    });

    testWidgets('warns about an empty file', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('  \n'), importCSV);

      _expectSnackBar(AppTranslationKeys.csvFileEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('reports an unreadable file', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, null, importCSV);

      expect(find.textContaining('Cannot open file'), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsNothing);
      await dismissSnackBars(tester);
    });

    testWidgets('tells the user when they cancel the column mapping', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('Date,Description,Amount\n2024-03-01,Shop,-1'), importCSV);
      await _tapButton(tester, AppTranslationKeys.cancel);

      _expectSnackBar(AppTranslationKeys.csvImportCancelled);
      expect(Data().transactions.length, 0);
      await dismissSnackBars(tester);
    });

    testWidgets('warns when no row can be imported', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('Date,Description,Amount\n2024-03-01,Shop,abc'), importCSV);
      await _tapButton(tester, AppTranslationKeys.confirm);

      _expectSnackBar(AppTranslationKeys.noValidEntriesFoundInCsvToImport);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });
  });

  group('importInvestmentCSV', () {
    /// A broker export header line, with Fidelity-style `($)` suffixes.
    const String header = r'Run Date,Account,Action,Symbol,Description,Quantity,Price ($),Amount ($)';

    testWidgets('imports the trades into a picked investment account', (WidgetTester tester) async {
      final Account brokerage = createTestAccount('Brokerage');
      brokerage
        ..fieldType.value = AccountType.investment
        ..isOpen = true;
      await pumpApp(tester);
      const String csv =
          '$header\n'
          '01/15/2024,Brokerage,YOU BOUGHT,AAPL,APPLE INC,10,150.00,-1500.00\n'
          '01/16/2024,Brokerage,DIVIDEND RECEIVED,AAPL,No Description,,,12.34';

      await _startImport(tester, utf8.encode(csv), importInvestmentCSV);

      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
      expect(find.text(_accountName), findsNothing, reason: 'only investment accounts are offered');
      await tester.tap(find.text('Brokerage').last);
      await tester.pumpAndSettle();
      expect(
        find.text(
          AppL10n.tr(
            AppTranslationKeys.transactionsFoundInFileToImport,
            params: <String, String>{'count': '2', 'fileType': SharedStrings.fileTypeCsv, 'account': 'Brokerage'},
          ),
        ),
        findsOneWidget,
      );
      await _tapButton(tester, AppTranslationKeys.importWord);

      final List<Transaction> imported = _importedTransactions();
      expect(imported, hasLength(2));
      expect(imported.first.fieldAccountId.value, brokerage.uniqueId);
      expect(imported.first.fieldAmount.value.asDouble(), -1500);
      await dismissSnackBars(tester);
    });

    testWidgets('warns about an empty file', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode(''), importInvestmentCSV);

      _expectSnackBar(AppTranslationKeys.csvFileEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('refuses a file that is not a broker export', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('Date,Description,Amount\n2024-01-01,Shop,1'), importInvestmentCSV);

      _expectSnackBar(AppTranslationKeys.noValidEntriesFoundInCsvToImport);
      expect(Data().transactions.length, 0);
      await dismissSnackBars(tester);
    });

    testWidgets('warns when no row of a broker export can be imported', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(
        tester,
        utf8.encode('$header\nnot a date,Brokerage,BUY,AAPL,APPLE,1,1,1'),
        importInvestmentCSV,
      );

      _expectSnackBar(AppTranslationKeys.noValidEntriesFoundInCsvToImport);
      await dismissSnackBars(tester);
    });

    testWidgets('stops quietly on an unreadable file', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, null, importInvestmentCSV);

      expect(find.textContaining('Cannot open file'), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });
  });

  group('importQFX', () {
    /// An OFX statement for account `ACC-1` with two transactions.
    const String qfx =
        '<OFX><BANKACCTFROM><BANKID>1<ACCTID>ACC-1<ACCTTYPE>CHECKING</BANKACCTFROM><BANKTRANLIST>'
        '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20240301<TRNAMT>-20.00<FITID>f1<NAME>Grocer</STMTTRN>'
        '<STMTTRN><TRNTYPE>CREDIT<DTPOSTED>20240302<TRNAMT>100.00<FITID>f2<NAME>Salary</STMTTRN>'
        '</BANKTRANLIST></OFX>';

    testWidgets('imports into the account whose number matches, without asking', (WidgetTester tester) async {
      final Account checking = Data().accounts.getByName(_accountName)!;
      checking.fieldAccountId.value = 'ACC-1';
      checking.fieldType.value = AccountType.checking;
      await pumpApp(tester);
      bool? started;

      await _startImport(
        tester,
        utf8.encode(qfx),
        (BuildContext context, String path, Data data) async => started = await importQFX(context, path, data),
      );

      expect(started, isTrue);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      _expectPreview(count: 2, fileType: SharedStrings.fileTypeQfx);
      await _tapButton(tester, AppTranslationKeys.importWord);

      expect(_importedTransactions().map((Transaction t) => t.fieldAmount.value.asDouble()), <double>[-20, 100]);
      await dismissSnackBars(tester);
    });

    testWidgets('warns, without opening the preview, when the file holds no transaction', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('<OFX><BANKTRANLIST></BANKTRANLIST></OFX>'), importQFX);

      _expectSnackBar(AppTranslationKeys.nothingToImport);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });

    testWidgets('returns false when the file cannot be read', (WidgetTester tester) async {
      await pumpApp(tester);
      bool? started;

      await _startImport(
        tester,
        null,
        (BuildContext context, String path, Data data) async => started = await importQFX(context, path, data),
      );

      expect(started, isFalse);
      expect(find.textContaining('Cannot open file'), findsOneWidget);
      await dismissSnackBars(tester);
    });
  });

  group('importQIF', () {
    testWidgets('imports the transactions into the picked account', (WidgetTester tester) async {
      await pumpApp(tester);
      const String qif = '!Type:Bank\nD03/01/2024\nT-12.00\nPBakery\n^\nD03/02/2024\nT50.00\nPRefund\n^\n';

      await _startImport(tester, utf8.encode(qif), importQIF);
      await _pickAccountAndImport(tester, count: 2, fileType: SharedStrings.fileTypeQif);

      expect(_importedTransactions().map((Transaction t) => t.fieldAmount.value.asDouble()), <double>[-12, 50]);
      await dismissSnackBars(tester);
    });

    testWidgets('warns, without opening the preview, when the file holds no transaction', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, utf8.encode('!Type:Bank\n'), importQIF);

      _expectSnackBar(AppTranslationKeys.nothingToImport);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });

    testWidgets('stops on an unreadable file', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, null, importQIF);

      expect(find.textContaining('Cannot open file'), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });
  });

  group('importXLSX', () {
    /// Shared strings referenced by index from the sheet cells.
    const String sharedStrings =
        // ignore: fcheck_spelling
        '<sst><si><t>Date</t></si><si><t>Description</t></si><si><r><t>Am</t></r><r><t>ount</t></r></si></sst>';

    testWidgets('picks the header row, maps the columns and imports serial dates', (WidgetTester tester) async {
      await pumpApp(tester);
      final StringBuffer sheet = StringBuffer('<worksheet><sheetData>')
        ..write('<row><c r="A1" t="inlineStr"><is><t>Statement</t></is></c></row>')
        ..write('<row><c r="A2" t="s"><v>0</v></c><c r="B2" t="s"><v>1</v></c><c r="C2" t="s"><v>2</v></c>')
        ..write('<c r="D2"><v>2024</v></c></row>');
      for (int i = 0; i < 11; i++) {
        final int row = i + 3;
        sheet.write(
          '<row><c r="A$row"><v>${45306 + i}</v></c><c r="B$row" t="inlineStr"><is><t>Cafe $i</t></is></c>'
          '<c r="C$row"><v>-${i + 1}</v></c></row>',
        );
      }
      sheet.write('</sheetData></worksheet>');

      await _startImport(
        tester,
        _xlsxBytes(sheetXml: sheet.toString(), sharedStringsXml: sharedStrings),
        importXLSX,
      );
      expect(find.text(AppL10n.tr(AppTranslationKeys.selectHeaderRow)), findsOneWidget);
      await _tapButton(tester, AppTranslationKeys.confirm);

      expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsOneWidget);
      expect(
        find.text(AppL10n.tr(AppTranslationKeys.columnIndex, params: <String, String>{'index': '4'})),
        findsWidgets,
        reason: 'a numeric header cell gets a generic column name',
      );
      await _tapButton(tester, AppTranslationKeys.confirm);
      await _pickAccountAndImport(tester, count: 11, fileType: SharedStrings.fileTypeXlsx);

      final List<Transaction> imported = _importedTransactions();
      expect(imported, hasLength(11));
      expect(imported.first.fieldDateTime.value, DateTime(2024, 1, 15));
      expect(imported.first.fieldAmount.value.asDouble(), -1);
      await dismissSnackBars(tester);
    });

    testWidgets('reports a workbook without a sheet', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, _xlsxBytes(), importXLSX);

      _expectSnackBar(AppTranslationKeys.noSheetXmlFoundInXlsxFile);
      await dismissSnackBars(tester);
    });

    testWidgets('warns about a sheet without values', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(
        tester,
        _xlsxBytes(
          sheetXml: _sheetXml(<List<String>>[
            <String>[' '],
          ]),
        ),
        importXLSX,
      );

      _expectSnackBar(AppTranslationKeys.xlsxFileContainsNoValidData);
      await dismissSnackBars(tester);
    });

    testWidgets('tells the user when they cancel the header row choice', (WidgetTester tester) async {
      await pumpApp(tester);
      final List<List<String>> rows = <List<String>>[
        <String>['Date', 'Description', 'Amount'],
        <String>['2024-03-01', 'Shop', '-1'],
      ];

      await _startImport(tester, _xlsxBytes(sheetXml: _sheetXml(rows)), importXLSX);
      await _tapButton(tester, AppTranslationKeys.cancel);

      _expectSnackBar(AppTranslationKeys.xlsxImportCancelled);
      expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsNothing);
      await dismissSnackBars(tester);
    });

    testWidgets('warns when no row follows the header row', (WidgetTester tester) async {
      await pumpApp(tester);
      final List<List<String>> rows = <List<String>>[
        <String>['Date', 'Description', 'Amount'],
      ];

      await _startImport(tester, _xlsxBytes(sheetXml: _sheetXml(rows)), importXLSX);
      await _tapButton(tester, AppTranslationKeys.confirm);

      _expectSnackBar(AppTranslationKeys.xlsxFileContainsNoDataRows);
      await dismissSnackBars(tester);
    });

    testWidgets('tells the user when they cancel the column mapping', (WidgetTester tester) async {
      await pumpApp(tester);
      final List<List<String>> rows = <List<String>>[
        <String>['Date', 'Description', 'Amount'],
        <String>['2024-03-01', 'Shop', '-1'],
      ];

      await _startImport(tester, _xlsxBytes(sheetXml: _sheetXml(rows)), importXLSX);
      await _tapButton(tester, AppTranslationKeys.confirm);
      await _tapButton(tester, AppTranslationKeys.cancel);

      _expectSnackBar(AppTranslationKeys.xlsxImportCancelled);
      expect(Data().transactions.length, 0);
      await dismissSnackBars(tester);
    });

    testWidgets('warns when no row can be imported', (WidgetTester tester) async {
      await pumpApp(tester);
      final List<List<String>> rows = <List<String>>[
        <String>['Date', 'Description', 'Amount'],
        <String>['2024-03-01', 'Shop', 'abc'],
      ];

      await _startImport(tester, _xlsxBytes(sheetXml: _sheetXml(rows)), importXLSX);
      await _tapButton(tester, AppTranslationKeys.confirm);
      await _tapButton(tester, AppTranslationKeys.confirm);

      _expectSnackBar(AppTranslationKeys.noValidEntriesFoundInXlsxToImport);
      await dismissSnackBars(tester);
    });

    testWidgets('reports a file that cannot be read', (WidgetTester tester) async {
      await pumpApp(tester);

      await _startImport(tester, null, importXLSX);

      expect(
        find.textContaining(
          AppL10n.tr(AppTranslationKeys.errorImportingXlsxError, params: <String, String>{'error': ''}),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Cannot open file'), findsOneWidget);
      await dismissSnackBars(tester);
    });
  });
}
