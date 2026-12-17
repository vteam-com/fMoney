import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/bank/enable_banking_import_view.dart';
import 'package:money/views/imports/bank/enable_banking_settings_dialog.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/memory_file_test_helper.dart';
import '../helpers/test_fixtures_helper.dart';

/// A throwaway RSA key pair generated for these tests only; it authenticates nothing.
// ignore: fcheck_spelling
const String _testPrivateKeyPem = '''
-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQCt1W2XSACdDX6Z
+IJHjSqrupt2zOZhZlOA9YI3v2lJH7PWM22IV/wUWTYti0S/y6R1t8e18xAdS74u
c9gf842ZkhpJT9moqNtjngN84csGp5HHlBSilpIXQ1OHtpcZFipZUr+b56KiC14V
K87tswPSEcv6hscUg+KTI0m+hS6vjU+OBx7pOvDzBJO8/tfkoelhkdeTw1svkYhT
ZK5kXsHDsqNlmxAgjITSCqHjDwUFxLbFM8vX3PwIAMlZLYiKUpIQiW3WKDd6199u
FomocPruxSwkI95uZShzGOy3hmNDvTQHiy2z2jv3drsIAZOJs2J1TvAbxJ1EaP3B
OB7TG4ADAgMBAAECggEAJW0UIUQRTb8ACOpmMj2EeGC+4/8Ngt7jD5rMJHCDnIjE
0VNVO8ulrEPg1EFt1dVkXSvqRZRFXelW0u2CFK79R5kbK7mTZSqlwXbdzV9XtOET
E+Mf5jmAzp1iOI/pTC9ngr+8HTbr3vOPmANMlAS8x9epERE/f309pOwuDmTiPk1V
Hqt1qNzLwOVxWnl6PJWSKFowtK3gUf5Sha+86AY7JVAG0UheLz0zptfLkDHyT744
FTmYKBhNCQn8f+zbIDAkLGvEp563kYpTqoEm8IuiulqIcPp9shhDZ7XsjjApbeiK
JV111ys7kPKR5p/dE2dx5K4t8+caYsXjZEIssUoIQQKBgQDnf5YqtZLImssFw/vL
nN+vFF4gaf3VL7Xu7vcVdKm2zCZ9BAERAdNltyQogpRjiMNLPx8KmwaEMG5GmuHh
pn7oztDEupHIcpOZoZX178dif3eLbeGoPcnj+PlHIANqtQKNUvRDlZzT7qu2Bx/K
/ssTjum7no1RduAEsTPkMAL/swKBgQDAO2z+I225tpV2mxZ8CoLJKYa4KdVmEeFl
SPRj7SWCW3VurReFRxWr97+2hP3xGysB3jn1pAcbiqm+CWt+AzpPAJ/uGWK0Qw1s
ENnQsBamJrUsrVoA1p3/f0nXz2EotU1RzBLrVydUugycHUMb1T+pgTEDiZIK/2x8
Mtv4Y1PWcQKBgQDfF2hqzkKfSfU/IChmh05VFgbDrAEvUmQ811OL/LqU69ZngdVZ
Q24qxrx0waoo5aJ2wGS0vsMf3uBW8GmgIOiKiMxN2hIlnq05T6wJr0JxXK+i0Yi2
rp0CMmxgK6y/R6Mm+HtnKiZRYt9dcy4jXTntJjt/UIOVrz6hpvd//vjU2wKBgESr
9f/DwEr7wuEf/iRJzPb38ryPlUBlWtPIACZCbYfoDEeBZkmiX0eTtdUKJX2gavi7
3pC2DCP2oTTWQKQ/mvDmFDwGrZAf9AeK7YTzouOwKEDRnLl38fF4E3UZDGhyfDCg
apHQDKjj3eVXPsYOpDN1h4DwAFAVdzfXI2XUdfrBAoGBAJqsIv4xUL0MgEDHeJhp
711nGHWNI/Iprk+WfFh56T+cNbzzpKJ+bHUMHKGfSXQCCU9/C7wKb8W6U8ZXuygc
1JccWbhPOBjh5kO2FQTMSHZs1+aMBN/y81ta9yk+i7gKqXc5Ltp4hIPQmOq3IilR
xg7NdYcE2qM7PyZqy1q0YMvC
-----END PRIVATE KEY-----
''';

/// The method channel url_launcher falls back to in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Name of the money account the downloads are imported into.
const String _accountName = 'Checking';

/// The bank account authorized in the saved session.
const EnableBankingAccount _savingsAccount = (uid: 'uid-1', iban: 'PT500001', name: 'Savings', currency: 'EUR');

/// A second authorized bank account.
const EnableBankingAccount _currentAccount = (uid: 'uid-2', iban: 'PT500002', name: 'Current', currency: 'EUR');

/// Index, among the settings dialog text inputs, of each field.
const int _applicationIdField = 0;
const int _redirectUrlField = 1;
const int _countryField = 2;
const int _bankNameField = 3;

/// Complete settings with an authorized session over [accounts].
EnableBankingSettings _completeSettings({
  String sessionId = 'session-1',
  List<EnableBankingAccount> accounts = const <EnableBankingAccount>[_savingsAccount],
}) => EnableBankingSettings(
  applicationId: 'app-123',
  privateKeyPem: _testPrivateKeyPem,
  redirectUrl: 'https://localhost/',
  bankName: 'Activo Bank',
  sessionId: sessionId,
  accounts: List<EnableBankingAccount>.of(accounts),
);

/// A booked transaction as the API returns it, with [overrides] replacing or adding fields.
Map<String, dynamic> _transaction([Map<String, dynamic> overrides = const <String, dynamic>{}]) => <String, dynamic>{
  'entry_reference': 'ref-1',
  'transaction_amount': <String, String>{'currency': 'EUR', 'amount': '12.50'},
  'credit_debit_indicator': 'DBIT',
  'status': 'BOOK',
  'booking_date': '2026-11-15',
  'creditor': <String, String>{'name': 'Pingo Doce'},
  ...overrides,
};

/// A fake Enable Banking API that records each request and answers from [transactions].
class _FakeBankApi {
  /// Creates an API returning [transactions] for any account, with [transactionsStatus],
  /// and a session over [sessionAccounts]; [failTransactionsWithNetworkError] makes the download fail offline.
  _FakeBankApi({
    this.transactions = const <Map<String, dynamic>>[],
    this.transactionsStatus = 200,
    this.sessionAccounts = const <EnableBankingAccount>[_savingsAccount],
    this.failTransactionsWithNetworkError = false,
  });

  /// The transactions served for every account.
  final List<Map<String, dynamic>> transactions;

  /// The HTTP status answered for the transactions download.
  final int transactionsStatus;

  /// The accounts of the session created from an authorization code.
  final List<EnableBankingAccount> sessionAccounts;

  /// True to fail the transactions download as if the network were down.
  final bool failTransactionsWithNetworkError;

  /// Every request received, in order.
  final List<http.Request> requests = <http.Request>[];

  /// The paths of [requests], in order.
  List<String> get paths => requests.map((http.Request request) => request.url.path).toList();

  /// Returns an HTTP client answering like the API.
  http.Client client() => MockClient((http.Request request) async {
    requests.add(request);
    if (request.url.path == '/auth') {
      return http.Response('{"url":"https://bank.example/approve"}', 200);
    }
    if (request.url.path == '/sessions') {
      return http.Response(
        json.encode(<String, dynamic>{
          'session_id': 'session-new',
          'accounts': <Object>[
            for (final EnableBankingAccount account in sessionAccounts)
              <String, dynamic>{
                'uid': account.uid,
                'account_id': <String, String>{'iban': account.iban},
                'name': account.name,
                'currency': account.currency,
              },
          ],
        }),
        200,
      );
    }
    if (failTransactionsWithNetworkError) {
      throw http.ClientException('Connection failed');
    }
    if (transactionsStatus != 200) {
      return http.Response('{"message":"Session expired"}', transactionsStatus);
    }
    return http.Response(json.encode(<String, dynamic>{'transactions': transactions}), 200);
  });
}

/// A file picker returning [_pickedFile].
class _FakeFilePicker extends FilePickerPlatform {
  /// The file the next pick returns, or null when the user cancels.
  PlatformFile? _pickedFile;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _pickedFile;
}

/// A picked file known only by its [name] and local [path].
final class _PickedFile extends PlatformFile {
  /// Creates a picked file named [name] at [path].
  _PickedFile({required this.name, required String path}) : uri = Uri.file(path);

  @override
  final String name;

  @override
  final Uri uri;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Taps the dialog button captioned with the localized [key].
Future<void> _tapButton(WidgetTester tester, String key) async {
  await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(key)).last);
  await tester.pumpAndSettle();
}

/// Starts the download with [api] answering, then settles on the settings dialog.
Future<void> _startDownload(WidgetTester tester, _FakeBankApi api) async {
  final BuildContext context = tester.element(find.byType(Scaffold));
  unawaited(http.runWithClient<Future<void>>(() => showImportFromEnableBanking(context, Data()), api.client));
  await tester.pumpAndSettle();
  expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingSettings)), findsOneWidget);
}

/// Expects a snack bar showing the localized message of [key] with [params].
void _expectSnackBar(String key, {Map<String, String>? params}) {
  expect(find.text(AppL10n.tr(key, params: params)), findsOneWidget);
}

/// Picks [_accountName] in the account picker, checks the preview announces [count] transactions, and imports them.
Future<void> _pickAccountAndImport(WidgetTester tester, {required int count}) async {
  expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
  await tester.tap(find.text(_accountName).last);
  await tester.pumpAndSettle();
  expect(
    find.text(
      AppL10n.tr(
        AppTranslationKeys.transactionsFoundInFileToImport,
        params: <String, String>{
          'count': '$count',
          'fileType': SharedStrings.fileTypeEnableBanking,
          'account': _accountName,
        },
      ),
    ),
    findsOneWidget,
  );
  await _tapButton(tester, AppTranslationKeys.importWord);
}

void main() {
  late AppServices services;
  late _FakeFilePicker filePicker;
  final List<String> launchedUrls = <String>[];

  setUp(() {
    resetTestData();
    services = createTestServices();
    // createTestAccount leaves the flags unset, which reads as closed; imports only offer open accounts.
    createTestAccount(_accountName).isOpen = true;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    filePicker = _FakeFilePicker();
    FilePickerPlatform.instance = filePicker;
    launchedUrls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _urlLauncherChannel,
      (MethodCall call) async {
        launchedUrls.add((call.arguments as Map<Object?, Object?>)['url']! as String);
        return true;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      _urlLauncherChannel,
      null,
    );
    disposeTestServices(services);
  });

  /// Pumps an empty app page that the dialogs open over.
  Future<void> pumpApp(WidgetTester tester) => pumpTestApp(tester, services, const SizedBox());

  group('showEnableBankingSettingsDialog', () {
    /// Opens the dialog over [settings] and returns the future of its answer.
    Future<bool> openDialog(WidgetTester tester, EnableBankingSettings settings) =>
        showEnableBankingSettingsDialog(tester.element(find.byType(Scaffold)), settings);

    /// Returns the text input at [index] in the dialog.
    Finder field(int index) => find.byType(CupertinoTextField).at(index);

    testWidgets('suggests a redirect URL and saves the trimmed values on continue', (WidgetTester tester) async {
      await pumpApp(tester);
      final EnableBankingSettings settings = EnableBankingSettings(privateKeyPem: 'KEY');

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      expect(find.text('https://localhost/'), findsOneWidget);
      expect(find.text('PT'), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingPrivateKeyLoaded)), findsOneWidget);
      await tester.enterText(field(_applicationIdField), ' app-9 ');
      await tester.enterText(field(_countryField), ' es ');
      await tester.enterText(field(_bankNameField), ' Banco X ');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(await answer, isTrue);
      final EnableBankingSettings saved = await EnableBankingSettings.load();
      expect(saved.applicationId, 'app-9');
      expect(saved.country, 'ES');
      expect(saved.bankName, 'Banco X');
      expect(saved.redirectUrl, 'https://localhost/');
      expect(saved.privateKeyPem, 'KEY');
      expect(saved.isComplete, isTrue);
    });

    testWidgets('cancel leaves the settings unsaved', (WidgetTester tester) async {
      await pumpApp(tester);
      final EnableBankingSettings settings = _completeSettings();

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      await tester.enterText(field(_bankNameField), 'Other Bank');
      await _tapButton(tester, AppTranslationKeys.cancel);

      expect(await answer, isFalse);
      expect(settings.bankName, 'Activo Bank');
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    });

    testWidgets('fits a narrow window and still saves on continue', (WidgetTester tester) async {
      await pumpTestApp(tester, services, const SizedBox(), size: const Size(360, 700));
      final EnableBankingSettings settings = _completeSettings();

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(field(_countryField), 'fr');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(await answer, isTrue);
      expect((await EnableBankingSettings.load()).country, 'FR');
    });

    testWidgets('keeps the session when the connection is unchanged', (WidgetTester tester) async {
      await pumpApp(tester);
      final EnableBankingSettings settings = _completeSettings();

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      await tester.enterText(field(_redirectUrlField), 'https://example.org/back');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(await answer, isTrue);
      expect(settings.sessionId, 'session-1');
      expect(settings.accounts, <EnableBankingAccount>[_savingsAccount]);
      expect((await EnableBankingSettings.load()).redirectUrl, 'https://example.org/back');
    });

    testWidgets('forgets the session when the bank changes', (WidgetTester tester) async {
      await pumpApp(tester);
      final EnableBankingSettings settings = _completeSettings();

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      await tester.enterText(field(_bankNameField), 'Other Bank');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(await answer, isTrue);
      final EnableBankingSettings saved = await EnableBankingSettings.load();
      expect(saved.bankName, 'Other Bank');
      expect(saved.sessionId, '');
      expect(saved.accounts, isEmpty);
    });

    testWidgets('loads the private key and takes the application ID from its file name', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      const String applicationId = '0123abcd-4567-89ab-cdef-0123456789ab';
      const String keyPath = '/keys/$applicationId.pem';
      filePicker._pickedFile = _PickedFile(name: '$applicationId.pem', path: keyPath);
      final EnableBankingSettings settings = EnableBankingSettings();

      final Future<bool> answer = openDialog(tester, settings);

      await tester.pumpAndSettle();
      expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingChoosePrivateKey)), findsOneWidget);
      await runWithMemoryFiles<Future<void>>(
        <String, List<int>>{keyPath: utf8.encode('PEM-CONTENT')},
        () => tester.tap(find.text(AppL10n.tr(AppTranslationKeys.enableBankingChoosePrivateKey))),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingPrivateKeyLoaded)), findsOneWidget);
      expect(find.text(applicationId), findsOneWidget);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      expect(await answer, isTrue);
      expect(settings.privateKeyPem, 'PEM-CONTENT');
      expect(settings.applicationId, applicationId);
    });

    testWidgets('keeps a typed application ID and ignores a cancelled or unreadable key file', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      final EnableBankingSettings settings = EnableBankingSettings(applicationId: 'typed-id');
      final Future<bool> answer = openDialog(tester, settings);
      await tester.pumpAndSettle();
      final Finder chooseKey = find.text(AppL10n.tr(AppTranslationKeys.enableBankingChoosePrivateKey));

      await tester.tap(chooseKey);
      await tester.pumpAndSettle();
      expect(chooseKey, findsOneWidget, reason: 'cancelling the picker changes nothing');

      filePicker._pickedFile = _PickedFile(name: 'missing.pem', path: '/keys/missing.pem');
      await runWithMemoryFiles<Future<void>>(<String, List<int>>{}, () => tester.tap(chooseKey));
      await tester.pumpAndSettle();
      expect(chooseKey, findsOneWidget, reason: 'an unreadable file loads no key');
      expect(find.textContaining('Cannot open file'), findsOneWidget);

      filePicker._pickedFile = _PickedFile(
        name: '0123abcd-4567-89ab-cdef-0123456789ab.pem',
        path: '/keys/key.pem',
      );
      await runWithMemoryFiles<Future<void>>(<String, List<int>>{
        '/keys/key.pem': utf8.encode('PEM'),
      }, () => tester.tap(chooseKey));
      await tester.pumpAndSettle();
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(await answer, isTrue);
      expect(settings.applicationId, 'typed-id');
      expect(settings.privateKeyPem, 'PEM');
      await dismissSnackBars(tester);
    });

    testWidgets('opens the links of the help text', (WidgetTester tester) async {
      await pumpApp(tester);
      final Future<bool> answer = openDialog(tester, EnableBankingSettings());
      await tester.pumpAndSettle();

      final MarkdownBody help = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
      help.onTapLink!('enablebanking.com', 'https://enablebanking.com/sign-in/', '');
      help.onTapLink!('no link', null, '');
      await tester.pumpAndSettle();

      expect(launchedUrls, <String>['https://enablebanking.com/sign-in/']);
      await _tapButton(tester, AppTranslationKeys.cancel);
      expect(await answer, isFalse);
    });
  });

  group('showImportFromEnableBanking', () {
    testWidgets('downloads the booked transactions and imports them into the picked account', (
      WidgetTester tester,
    ) async {
      await _completeSettings().save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(
        transactions: <Map<String, dynamic>>[
          _transaction(),
          _transaction(<String, dynamic>{
            'entry_reference': 'ref-2',
            'credit_debit_indicator': 'CRDT',
            'debtor': <String, String>{'name': 'Employer'},
            'booking_date': '2026-11-16',
          }),
          _transaction(<String, dynamic>{'entry_reference': 'ref-3', 'booking_date': null}),
          _transaction(<String, dynamic>{'status': 'PDNG'}),
        ],
      );

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(api.paths, <String>['/accounts/uid-1/transactions']);
      _expectSnackBar(
        AppTranslationKeys.importRowsParsedAndSkipped,
        params: <String, String>{
          'fileType': SharedStrings.fileTypeEnableBanking,
          'imported': '2',
          'skipped': '1',
        },
      );
      await _pickAccountAndImport(tester, count: 2);

      final List<Transaction> imported = Data().transactions.iterableList().toList()
        ..sort((Transaction a, Transaction b) => a.fieldDateTime.value!.compareTo(b.fieldDateTime.value!));
      expect(imported.map((Transaction t) => t.fieldAmount.value.asDouble()), <double>[-12.5, 12.5]);
      await dismissSnackBars(tester);
    });

    testWidgets('does nothing when the settings are cancelled', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi();

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.cancel);

      expect(api.requests, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('asks for the missing settings before connecting', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi();

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      _expectSnackBar(AppTranslationKeys.enableBankingSettingsIncomplete);
      expect(api.requests, isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('connects the bank first, then downloads from the new session', (WidgetTester tester) async {
      await _completeSettings(sessionId: '', accounts: const <EnableBankingAccount>[]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(transactions: <Map<String, dynamic>>[_transaction()]);

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(launchedUrls, <String>['https://bank.example/approve']);
      expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingPasteAddress)), findsOneWidget);
      await tester.enterText(find.byType(CupertinoTextField).last, 'https://localhost/?state=s&code=auth-code');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(api.paths, <String>['/auth', '/sessions', '/accounts/uid-1/transactions']);
      expect(json.decode(api.requests[1].body), <String, String>{'code': 'auth-code'});
      final EnableBankingSettings saved = await EnableBankingSettings.load();
      expect(saved.sessionId, 'session-new');
      expect(saved.accounts, <EnableBankingAccount>[_savingsAccount]);
      await _pickAccountAndImport(tester, count: 1);
      expect(Data().transactions.length, 1);
      await dismissSnackBars(tester);
    });

    testWidgets('stops when the user cancels pasting the approval address', (WidgetTester tester) async {
      await _completeSettings(sessionId: '', accounts: const <EnableBankingAccount>[]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi();

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      await _tapButton(tester, AppTranslationKeys.cancel);

      expect(api.paths, <String>['/auth']);
      expect((await EnableBankingSettings.load()).sessionId, '');
    });

    testWidgets('warns when the pasted address has no authorization code', (WidgetTester tester) async {
      await _completeSettings(sessionId: '', accounts: const <EnableBankingAccount>[]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi();

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      await tester.enterText(find.byType(CupertinoTextField).last, 'https://localhost/?error=access_denied');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      _expectSnackBar(AppTranslationKeys.enableBankingNoAuthorizationCode);
      expect(api.paths, <String>['/auth']);
      await dismissSnackBars(tester);
    });

    testWidgets('warns when the session gives access to no account', (WidgetTester tester) async {
      await _completeSettings(sessionId: '', accounts: const <EnableBankingAccount>[]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(sessionAccounts: const <EnableBankingAccount>[]);

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      await tester.enterText(find.byType(CupertinoTextField).last, 'https://localhost/?code=auth-code');
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      _expectSnackBar(AppTranslationKeys.enableBankingNoAccounts);
      expect(api.paths, <String>['/auth', '/sessions']);
      await dismissSnackBars(tester);
    });

    testWidgets('downloads the bank account the user picks among several', (WidgetTester tester) async {
      await _completeSettings(accounts: const <EnableBankingAccount>[_savingsAccount, _currentAccount]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(transactions: <Map<String, dynamic>>[_transaction()]);

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      expect(find.text(AppL10n.tr(AppTranslationKeys.enableBankingPickAccount)), findsOneWidget);
      await tester.tap(find.text('Current PT500002'));
      await tester.pumpAndSettle();

      expect(api.paths, <String>['/accounts/uid-2/transactions']);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsOneWidget);
    });

    testWidgets('downloads nothing when no bank account is picked', (WidgetTester tester) async {
      await _completeSettings(accounts: const <EnableBankingAccount>[_savingsAccount, _currentAccount]).save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi();

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);
      await _tapButton(tester, AppTranslationKeys.close);

      expect(api.requests, isEmpty);
    });

    testWidgets('tells the user when the bank has no booked transaction', (WidgetTester tester) async {
      await _completeSettings().save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(
        transactions: <Map<String, dynamic>>[
          _transaction(<String, dynamic>{'status': 'PDNG'}),
        ],
      );

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      _expectSnackBar(AppTranslationKeys.enableBankingNoTransactions);
      expect(find.text(AppL10n.tr(AppTranslationKeys.pickAccountToImportTo)), findsNothing);
      await dismissSnackBars(tester);
    });

    testWidgets('forgets the session when the API refuses the download', (WidgetTester tester) async {
      await _completeSettings().save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(transactionsStatus: 401);

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(find.textContaining('Session expired'), findsOneWidget);
      final EnableBankingSettings saved = await EnableBankingSettings.load();
      expect(saved.sessionId, '');
      expect(saved.accounts, isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('keeps the session when the network fails', (WidgetTester tester) async {
      await _completeSettings().save();
      await pumpApp(tester);
      final _FakeBankApi api = _FakeBankApi(failTransactionsWithNetworkError: true);

      await _startDownload(tester, api);
      await _tapButton(tester, AppTranslationKeys.continueLabel);

      expect(find.textContaining('Connection failed'), findsOneWidget);
      expect((await EnableBankingSettings.load()).sessionId, 'session-1');
      await dismissSnackBars(tester);
    });
  });
}
