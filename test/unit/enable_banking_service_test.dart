import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/views/imports/bank/enable_banking_api_exception.dart';
import 'package:money/views/imports/bank/enable_banking_service.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// The public half of [_testPrivateKeyPem].
// ignore: fcheck_spelling
const String _testPublicKeyPem = '''
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEArdVtl0gAnQ1+mfiCR40q
q7qbdszmYWZTgPWCN79pSR+z1jNtiFf8FFk2LYtEv8ukdbfHtfMQHUu+LnPYH/ON
mZIaSU/ZqKjbY54DfOHLBqeRx5QUopaSF0NTh7aXGRYqWVK/m+eiogteFSvO7bMD
0hHL+obHFIPikyNJvoUur41Pjgce6Trw8wSTvP7X5KHpYZHXk8NbL5GIU2SuZF7B
w7KjZZsQIIyE0gqh4w8FBcS2xTPL19z8CADJWS2IilKSEIlt1ig3etffbhaJqHD6
7sUsJCPebmUocxjst4ZjQ700B4sts9o793a7CAGTibNidU7wG8SdRGj9wTge0xuA
AwIDAQAB
-----END PUBLIC KEY-----
''';

/// Settings for a test application using [_testPrivateKeyPem].
EnableBankingSettings _settings() => EnableBankingSettings(
  applicationId: 'app-123',
  privateKeyPem: _testPrivateKeyPem,
  redirectUrl: 'https://localhost/',
  bankName: 'Activo Bank',
  sessionId: 'session-1',
);

/// A booked transaction as the API returns it, with [overrides] replacing or adding fields.
Map<String, dynamic> _transaction([Map<String, dynamic> overrides = const <String, dynamic>{}]) => <String, dynamic>{
  'entry_reference': 'ref-1',
  'transaction_amount': <String, String>{'currency': 'EUR', 'amount': '12.50'},
  'credit_debit_indicator': 'DBIT',
  'status': 'BOOK',
  'booking_date': '2026-11-15',
  'creditor': <String, String>{'name': 'Pingo Doce'},
  'remittance_information': <String>['COMPRA 1234', 'LISBOA'],
  ...overrides,
};

void main() {
  group('EnableBankingService.buildToken', () {
    test('signs the claims Enable Banking expects with the application key', () {
      final DateTime now = DateTime.utc(2026, 12, 3, 10);
      final String token = EnableBankingService.buildToken(_settings(), now: now);

      final JWT jwt = JWT.verify(token, RSAPublicKey(_testPublicKeyPem), checkExpiresIn: false);
      final Map<String, dynamic> payload = jwt.payload as Map<String, dynamic>;
      final int issuedAt = now.millisecondsSinceEpoch ~/ 1000;
      expect(jwt.header, containsPair('kid', 'app-123'));
      expect(jwt.header, containsPair('alg', 'RS256'));
      expect(payload, <String, dynamic>{
        'iss': 'enablebanking.com',
        'aud': 'api.enablebanking.com',
        'iat': issuedAt,
        'exp': issuedAt + 3600,
      });
    });
  });

  group('EnableBankingService.extractAuthorizationCode', () {
    test('reads the code from the address the bank redirected to', () {
      expect(
        EnableBankingService.extractAuthorizationCode(' https://localhost/?state=abc&code=xyz-789 '),
        'xyz-789',
      );
    });

    test('returns an empty string when the address has no code', () {
      expect(EnableBankingService.extractAuthorizationCode('https://localhost/?error=access_denied'), '');
      expect(EnableBankingService.extractAuthorizationCode('not an address'), '');
    });
  });

  group('EnableBankingService.toImportData', () {
    test('maps a debit to a negative amount named after the creditor', () {
      final ImportData data = EnableBankingService.toImportData(<Map<String, dynamic>>[_transaction()]);

      expect(data.entries, hasLength(1));
      final ImportEntry entry = data.entries.single;
      expect(entry.amount, -12.5);
      expect(entry.date, DateTime(2026, 11, 15));
      expect(entry.name, 'Pingo Doce');
      expect(entry.memo, 'COMPRA 1234 LISBOA');
      expect(entry.fitid, 'ref-1');
      expect(data.fileType, 'Enable Banking');
    });

    test('maps a credit to a positive amount named after the debtor', () {
      final ImportData data = EnableBankingService.toImportData(<Map<String, dynamic>>[
        _transaction(<String, dynamic>{
          'credit_debit_indicator': 'CRDT',
          'debtor': <String, String>{'name': 'Employer Lda'},
          'creditor': null,
        }),
      ]);

      expect(data.entries.single.amount, 12.5);
      expect(data.entries.single.name, 'Employer Lda');
    });

    test('falls back to the remittance text when there is no counterparty name', () {
      final ImportData data = EnableBankingService.toImportData(<Map<String, dynamic>>[
        _transaction(<String, dynamic>{'creditor': null}),
      ]);

      expect(data.entries.single.name, 'COMPRA 1234 LISBOA');
      expect(data.entries.single.memo, '');
    });

    test('leaves out pending transactions and counts unreadable ones as skipped', () {
      final ImportData data = EnableBankingService.toImportData(<Map<String, dynamic>>[
        _transaction(<String, dynamic>{'status': 'PDNG'}),
        _transaction(<String, dynamic>{'booking_date': null, 'value_date': null}),
        _transaction(<String, dynamic>{
          'transaction_amount': <String, String>{'currency': 'EUR', 'amount': 'n/a'},
        }),
        _transaction(),
      ]);

      expect(data.entries, hasLength(1));
      expect(data.diagnostics.processedRows, 3);
      expect(data.diagnostics.skippedByReason, <String, int>{'invalidDate': 1, 'invalidAmount': 1});
    });
  });

  group('EnableBankingService requests', () {
    test('createSession stores the session and its accounts', () async {
      final EnableBankingSettings settings = _settings()..clearSession();
      late http.Request sent;
      await http.runWithClient(
        () => EnableBankingService.createSession(settings, 'code-1'),
        () => MockClient((http.Request request) async {
          sent = request;
          return http.Response(
            json.encode(<String, dynamic>{
              'session_id': 'session-9',
              'accounts': <Object>[
                <String, dynamic>{
                  'uid': 'uid-1',
                  'account_id': <String, String>{'iban': 'PT50000000000000000000001'},
                  'name': 'Conta Ordenado',
                  'currency': 'EUR',
                },
              ],
            }),
            200,
          );
        }),
      );

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.enablebanking.com/sessions');
      expect(sent.headers['Authorization'], startsWith('Bearer '));
      expect(json.decode(sent.body), <String, String>{'code': 'code-1'});
      expect(settings.sessionId, 'session-9');
      expect(settings.accounts, <EnableBankingAccount>[
        (uid: 'uid-1', iban: 'PT50000000000000000000001', name: 'Conta Ordenado', currency: 'EUR'),
      ]);
    });

    test('fetchTransactions follows every page, including empty ones', () async {
      final List<String?> continuationKeys = <String?>[];
      final List<Map<String, dynamic>> pages = <Map<String, dynamic>>[
        <String, dynamic>{
          'transactions': <Object>[_transaction()],
          'continuation_key': 'k1',
        },
        <String, dynamic>{'transactions': <Object>[], 'continuation_key': 'k2'},
        <String, dynamic>{
          'transactions': <Object>[
            _transaction(<String, dynamic>{'entry_reference': 'ref-2'}),
          ],
          'continuation_key': null,
        },
      ];
      final List<Map<String, dynamic>> transactions = await http.runWithClient(
        () => EnableBankingService.fetchTransactions(
          _settings(),
          (uid: 'uid-1', iban: '', name: '', currency: 'EUR'),
        ),
        () => MockClient((http.Request request) async {
          expect(request.url.path, '/accounts/uid-1/transactions');
          expect(request.url.queryParameters['date_from'], isNotEmpty);
          continuationKeys.add(request.url.queryParameters['continuation_key']);
          return http.Response(json.encode(pages[continuationKeys.length - 1]), 200);
        }),
      );

      expect(continuationKeys, <String?>[null, 'k1', 'k2']);
      expect(transactions.map((Map<String, dynamic> t) => t['entry_reference']), <String>['ref-1', 'ref-2']);
    });

    test('startAuthorization asks for the configured bank and returns its approval page', () async {
      late http.Request sent;
      final Uri bankPage = await http.runWithClient(
        () => EnableBankingService.startAuthorization(_settings()),
        () => MockClient((http.Request request) async {
          sent = request;
          return http.Response('{"url":"https://bank.example/approve?id=1"}', 200);
        }),
      );

      expect(bankPage, Uri.parse('https://bank.example/approve?id=1'));
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.enablebanking.com/auth');
      final Map<String, dynamic> body = json.decode(sent.body) as Map<String, dynamic>;
      expect(body['aspsp'], <String, String>{'name': 'Activo Bank', 'country': 'PT'});
      expect(body['redirect_url'], 'https://localhost/');
      expect(body['psu_type'], 'personal');
    });

    test('an error answer throws an EnableBankingApiException carrying the API message', () async {
      await expectLater(
        http.runWithClient(
          () => EnableBankingService.startAuthorization(_settings()),
          () => MockClient((http.Request request) async => http.Response('{"message":"Unknown ASPSP"}', 422)),
        ),
        throwsA(
          isA<EnableBankingApiException>().having(
            (http.ClientException error) => error.message,
            'message',
            contains('Unknown ASPSP'),
          ),
        ),
      );
    });

    test('a network failure is not an EnableBankingApiException, so the session is kept', () async {
      await expectLater(
        http.runWithClient(
          () => EnableBankingService.startAuthorization(_settings()),
          () => MockClient((http.Request request) async => throw http.ClientException('Connection failed')),
        ),
        throwsA(
          isA<http.ClientException>().having(
            (http.ClientException error) => error is EnableBankingApiException,
            'is API error',
            isFalse,
          ),
        ),
      );
    });
  });

  group('EnableBankingSettings', () {
    test('saves and loads every value, including the session accounts', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final EnableBankingSettings saved = _settings()
        ..accounts = <EnableBankingAccount>[(uid: 'u', iban: 'PT50', name: 'Conta', currency: 'EUR')];
      await saved.save();

      final EnableBankingSettings loaded = await EnableBankingSettings.load();
      expect(loaded.applicationId, 'app-123');
      expect(loaded.privateKeyPem, _testPrivateKeyPem);
      expect(loaded.redirectUrl, 'https://localhost/');
      expect(loaded.country, 'PT');
      expect(loaded.bankName, 'Activo Bank');
      expect(loaded.sessionId, 'session-1');
      expect(loaded.accounts, saved.accounts);
      expect(loaded.isComplete, isTrue);
    });

    test('clearSession forgets the session and its accounts', () {
      final EnableBankingSettings settings = _settings()
        ..accounts = <EnableBankingAccount>[(uid: 'u', iban: '', name: '', currency: '')];
      settings.clearSession();

      expect(settings.sessionId, '');
      expect(settings.accounts, isEmpty);
    });
  });
}
