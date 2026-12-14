import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/import_file_dispatcher.dart';

import '../helpers/test_fixtures_helper.dart';

/// Longest real time given to the PDF reader to load and fail on a missing file.
const Duration _pdfTimeout = Duration(seconds: 10);

/// Real time between two checks while waiting for the PDF reader.
const Duration _pollInterval = Duration(milliseconds: 100);

void main() {
  late AppServices services;
  late Directory tempDir;
  late BuildContext launchContext;

  setUp(() async {
    resetTestData();
    services = createTestServices();
    tempDir = await Directory.systemTemp.createTemp('import_dispatcher_widget_test_');
  });

  tearDown(() async {
    disposeTestServices(services);
    await tempDir.delete(recursive: true);
  });

  /// Pumps the app and keeps a context under its navigator in [launchContext].
  Future<void> pumpApp(WidgetTester tester) async {
    createTestAccount('Checking').fieldFlags.value = 0;
    await pumpTestApp(
      tester,
      services,
      Builder(
        builder: (BuildContext context) {
          launchContext = context;
          return const SizedBox();
        },
      ),
    );
  }

  /// Writes [content] to [name] in the temp folder and returns its path.
  Future<String> writeFile(WidgetTester tester, String name, String content) async {
    final String filePath = '${tempDir.path}/$name';
    await tester.runAsync(() => File(filePath).writeAsString(content));
    return filePath;
  }

  /// Starts [action] with real file I/O, lets it read its files for [wait] (or, with [until], polls until that
  /// finder matches or [_pdfTimeout] passes), then settles the UI.
  Future<void> runImport(
    WidgetTester tester,
    Future<void> Function() action, {
    Duration wait = const Duration(milliseconds: 300),
    Finder? until,
  }) async {
    if (until == null) {
      await tester.runAsync(() async {
        unawaited(action());
        await Future<void>.delayed(wait);
      });
      await tester.pumpAndSettle();
      return;
    }
    // Poll in real time until [until] shows, so slow machines get more time and fast ones finish early.
    await tester.runAsync(() async => unawaited(action()));
    final DateTime deadline = DateTime.now().add(_pdfTimeout);
    while (until.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
      await tester.runAsync(() => Future<void>.delayed(_pollInterval));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  /// Returns the message shown when [filePath] cannot be read, for the error raised by a missing file.
  Finder unreadableFileMessage() => find.textContaining(
    AppL10n.tr(AppTranslationKeys.importUnableToReadFile, params: <String, String>{'error': ''}).trim(),
  );

  testWidgets('a QIF file asks which account to import into', (WidgetTester tester) async {
    await pumpApp(tester);
    final String qif = await writeFile(tester, 'bank.QIF', '!Type:Bank\nD06/01/2024\nT-5.00\nPCoffee\n^\n');

    await runImport(tester, () => importFileByPath(launchContext, qif, Data()));

    expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
    expect(find.text('Checking'), findsOneWidget);
  });

  testWidgets('a generic CSV file opens the column mapper', (WidgetTester tester) async {
    await pumpApp(tester);
    final String csv = await writeFile(tester, 'bank.csv', 'Date,Description,Amount\n2024-06-01,Coffee,-5.00\n');

    await runImport(tester, () => importFileByPath(launchContext, csv, Data()));

    expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsOneWidget);
  });

  testWidgets('an investment CSV file goes to the investment importer', (WidgetTester tester) async {
    await pumpApp(tester);
    final String csv = await writeFile(
      tester,
      'positions.csv',
      'Run Date,Account,Account Number,Action,Symbol,Description,Quantity,Price,Amount\n'
          '06/01/2024,Brokerage,X123,YOU BOUGHT,ACME,ACME CORP,10,12.50,-125.00\n',
    );

    await runImport(tester, () => importFileByPath(launchContext, csv, Data()));

    // The only account is a checking account, which cannot hold investments.
    expect(find.text(AppL10n.tr(AppTranslationKeys.chooseColumns)), findsNothing);
    expect(find.text(AppL10n.tr(AppTranslationKeys.aiNoOpenAccountsAvailableForImport)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('a file type it cannot import is reported, not silently ignored', (WidgetTester tester) async {
    await pumpApp(tester);
    final String notes = await writeFile(tester, 'notes.txt', 'hello');

    await runImport(tester, () => importFileByPath(launchContext, notes, Data()));

    expect(
      find.text(
        AppL10n.tr(AppTranslationKeys.unsupportedImportFile, params: <String, String>{'fileName': 'notes.txt'}),
      ),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });

  testWidgets('a missing QFX or OFX file reports that it cannot be read', (WidgetTester tester) async {
    await pumpApp(tester);

    await runImport(tester, () => importFileByPath(launchContext, '${tempDir.path}/missing.ofx', Data()));

    expect(unreadableFileMessage(), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('a missing XLSX file reports an import error', (WidgetTester tester) async {
    await pumpApp(tester);

    await runImport(
      tester,
      () => importFileByPath(launchContext, '${tempDir.path}/missing', Data(), fileExtension: 'XLSX'),
    );

    expect(
      find.textContaining(
        AppL10n.tr(AppTranslationKeys.errorImportingXlsxError, params: <String, String>{'error': ''}).trim(),
      ),
      findsOneWidget,
    );
    await dismissSnackBars(tester);
  });

  testWidgets('dropped files are imported one after the other', (WidgetTester tester) async {
    await pumpApp(tester);
    final String qif = await writeFile(tester, 'bank.qif', '!Type:Bank\nD06/01/2024\nT-5.00\nPCoffee\n^\n');

    await runImport(
      tester,
      () => handleDroppedFiles(launchContext, <String>['${tempDir.path}/missing.qfx', qif], Data()),
    );

    expect(unreadableFileMessage(), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('a dropped PDF goes to the AI import, which reports an unreadable file', (WidgetTester tester) async {
    await pumpApp(tester);

    await runImport(
      tester,
      () => handleDroppedFiles(launchContext, <String>['${tempDir.path}/a.qif', '${tempDir.path}/missing.pdf'], Data()),
      until: find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)), findsOneWidget);
    // The other dropped files are not imported along with a PDF.
    expect(unreadableFileMessage(), findsNothing);
  });

  testWidgets('a PDF path goes to the AI import', (WidgetTester tester) async {
    await pumpApp(tester);

    await runImport(
      tester,
      () => importFileByPath(launchContext, '${tempDir.path}/missing.pdf', Data()),
      until: find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)),
    );

    expect(find.text(AppL10n.tr(AppTranslationKeys.aiUnableToReadPdf)), findsOneWidget);
  });
}
