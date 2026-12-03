import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:http/http.dart' as http;
import 'package:money/data/models/enable_banking_settings_model.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/views/imports/bank/enable_banking_api_exception.dart';
import 'package:money/views/imports/shared/data_import_view.dart';
import 'package:money/views/imports/shared/import_row_helper.dart';
import 'package:uuid/uuid.dart';

/// Reads bank accounts and transactions through the Enable Banking PSD2 API,
/// with the user's own application (https://enablebanking.com/docs/api/reference/).
class EnableBankingService {
  static const String _apiBaseUrl = 'https://api.enablebanking.com';

  /// How long the bank access the user approves stays valid.
  static const Duration _consentValidity = Duration(days: 90);

  /// How long each signed request token stays valid; the API accepts at most 24 hours.
  static const Duration _tokenValidity = Duration(hours: 1);

  /// How far back each download reaches; banks usually serve 90 days once the first hour after approval has passed.
  static const Duration _downloadPeriod = Duration(days: 89);

  static const String _statusBooked = 'BOOK';
  static const String _indicatorDebit = 'DBIT';
  static const String _psuTypePersonal = 'personal';
  static const String _fieldCreditor = 'creditor';
  static const String _fieldDebtor = 'debtor';
  static const String _methodGet = 'GET';
  static const String _methodPost = 'POST';
  static const String _bearerPrefix = 'Bearer ';

  /// Builds the RS256 token that authenticates a request made with [settings]' application.
  static String buildToken(EnableBankingSettings settings, {DateTime? now}) {
    final int issuedAt = (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;
    final JWT token = JWT(
      <String, dynamic>{
        'iss': 'enablebanking.com',
        'aud': 'api.enablebanking.com',
        'iat': issuedAt,
        'exp': issuedAt + _tokenValidity.inSeconds,
      },
      header: <String, dynamic>{'kid': settings.applicationId},
    );
    return token.sign(RSAPrivateKey(settings.privateKeyPem), algorithm: JWTAlgorithm.RS256, noIssueAt: true);
  }

  /// Asks Enable Banking to start the bank's approval, and returns the bank page the user must open.
  static Future<Uri> startAuthorization(EnableBankingSettings settings) async {
    final Map<String, dynamic> response = await _send(
      settings,
      _methodPost,
      '/auth',
      body: <String, dynamic>{
        'access': <String, String>{
          'valid_until': DateTime.now().toUtc().add(_consentValidity).toIso8601String(),
        },
        'aspsp': <String, String>{'name': settings.bankName, 'country': settings.country},
        'state': const Uuid().v4(),
        'redirect_url': settings.redirectUrl,
        'psu_type': _psuTypePersonal,
      },
    );
    return Uri.parse(response['url'] as String);
  }

  /// Returns the authorization code in [redirectedUrl], the address the bank sent the user back to,
  /// or an empty string when it has none.
  static String extractAuthorizationCode(String redirectedUrl) =>
      Uri.tryParse(redirectedUrl.trim())?.queryParameters['code'] ?? '';

  /// Exchanges the authorization [code] for a session, and stores its ID and accounts in [settings].
  static Future<void> createSession(EnableBankingSettings settings, String code) async {
    final Map<String, dynamic> response = await _send(
      settings,
      _methodPost,
      '/sessions',
      body: <String, String>{'code': code},
    );
    settings.sessionId = response['session_id'] as String;
    settings.accounts = (response['accounts'] as List<dynamic>).map((dynamic item) {
      final Map<String, dynamic> account = item as Map<String, dynamic>;
      final Map<String, dynamic>? accountId = account['account_id'] as Map<String, dynamic>?;
      return (
        uid: account['uid'] as String,
        iban: accountId?['iban'] as String? ?? '',
        name: account['name'] as String? ?? '',
        currency: account['currency'] as String? ?? '',
      );
    }).toList();
  }

  /// Downloads the recent transactions of [account], following every page of results.
  static Future<List<Map<String, dynamic>>> fetchTransactions(
    EnableBankingSettings settings,
    EnableBankingAccount account,
  ) async {
    final String dateFrom = dateToString(DateTime.now().subtract(_downloadPeriod));
    final List<Map<String, dynamic>> transactions = <Map<String, dynamic>>[];
    String? continuationKey;
    do {
      final Map<String, dynamic> page = await _send(
        settings,
        _methodGet,
        '/accounts/${account.uid}/transactions',
        query: <String, String>{
          'date_from': dateFrom,
          'continuation_key': ?continuationKey,
        },
      );
      transactions.addAll((page['transactions'] as List<dynamic>).cast<Map<String, dynamic>>());
      continuationKey = page['continuation_key'] as String?;
    } while (continuationKey != null && continuationKey.isNotEmpty);
    return transactions;
  }

  /// Converts downloaded [transactions] into import entries, leaving out those the bank has not booked yet:
  /// they change until booked, and the next download brings them.
  static ImportData toImportData(List<Map<String, dynamic>> transactions) {
    final ImportData importData = ImportData()..fileType = SharedStrings.fileTypeEnableBanking;
    for (final Map<String, dynamic> transaction in transactions) {
      if (transaction['status'] != _statusBooked) {
        continue;
      }
      importData.diagnostics.processedRows++;
      final String dateText =
          (transaction['booking_date'] ?? transaction['value_date'] ?? transaction['transaction_date']) as String? ??
          '';
      final DateTime? date = DateTime.tryParse(dateText);
      final Map<String, dynamic>? money = transaction['transaction_amount'] as Map<String, dynamic>?;
      final double? amount = double.tryParse(money?['amount'] as String? ?? '');
      if (date == null) {
        importData.diagnostics.incrementSkipped(importSkipReasonInvalidDate);
        continue;
      }
      if (amount == null) {
        importData.diagnostics.incrementSkipped(importSkipReasonInvalidAmount);
        continue;
      }

      final bool isDebit = transaction['credit_debit_indicator'] == _indicatorDebit;
      final Map<String, dynamic>? counterparty =
          transaction[isDebit ? _fieldCreditor : _fieldDebtor] as Map<String, dynamic>?;
      final String counterpartyName = (counterparty?['name'] as String? ?? '').trim();
      final String remittance = (transaction['remittance_information'] as List<dynamic>? ?? <dynamic>[])
          .join(' ')
          .trim();

      importData.entries.add(
        ImportEntry(
          type: isDebit ? SharedStrings.ofxTypeDebit : SharedStrings.ofxTypeCredit,
          date: date,
          amount: isDebit ? -amount.abs() : amount.abs(),
          name: counterpartyName.isNotEmpty ? counterpartyName : remittance,
          memo: counterpartyName.isNotEmpty ? remittance : '',
          fitid: transaction['entry_reference'] as String? ?? '',
        ),
      );
    }
    return importData;
  }

  /// Sends a request signed for [settings]' application and returns the decoded JSON answer;
  /// throws an [EnableBankingApiException] carrying the API's message when it answers with an error.
  static Future<Map<String, dynamic>> _send(
    EnableBankingSettings settings,
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final http.Request request = http.Request(method, Uri.parse('$_apiBaseUrl$path').replace(queryParameters: query))
      ..headers['Authorization'] = '$_bearerPrefix${buildToken(settings)}'
      ..headers['Content-Type'] = 'application/json';
    if (body != null) {
      request.body = json.encode(body);
    }

    final http.Client client = http.Client();
    try {
      final http.Response response = await http.Response.fromStream(
        await client.send(request).timeout(Constants.httpRequestTimeout),
      );
      if (response.statusCode != Constants.httpStatusOk) {
        throw EnableBankingApiException('${response.statusCode} ${response.body}', request.url);
      }
      return json.decode(response.body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }
}
