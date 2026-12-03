import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One bank account the user authorized in an Enable Banking session.
typedef EnableBankingAccount = ({String uid, String iban, String name, String currency});

/// The user's own Enable Banking application, the bank to read, and the last authorized session.
///
/// Everything is kept in the device preferences, including the application's private key:
/// it is no more exposed there than in the `.pem` file the Enable Banking control panel downloads.
class EnableBankingSettings {
  /// Creates settings; every value defaults to empty, except [country] which defaults to Portugal.
  EnableBankingSettings({
    this.applicationId = '',
    this.privateKeyPem = '',
    this.redirectUrl = '',
    this.country = _defaultCountry,
    this.bankName = '',
    this.sessionId = '',
    List<EnableBankingAccount>? accounts,
  }) : accounts = accounts ?? <EnableBankingAccount>[];

  static const String _defaultCountry = 'PT';
  static const String _prefix = 'enable_banking_';
  static const String _keyApplicationId = '${_prefix}application_id';
  static const String _keyPrivateKeyPem = '${_prefix}private_key_pem';
  static const String _keyRedirectUrl = '${_prefix}redirect_url';
  static const String _keyCountry = '${_prefix}country';
  static const String _keyBankName = '${_prefix}bank_name';
  static const String _keySessionId = '${_prefix}session_id';
  static const String _keyAccounts = '${_prefix}accounts';

  /// Accounts of the session [sessionId], as returned when it was created.
  List<EnableBankingAccount> accounts;

  /// The application ID (a UUID) shown in the Enable Banking control panel.
  String applicationId;

  /// The bank's name exactly as Enable Banking lists it, for example `Activo Bank`.
  String bankName;

  /// The bank's ISO 3166 two-letter country code, for example `PT`.
  String country;

  /// The application's RSA private key, in PEM format.
  String privateKeyPem;

  /// A redirect URL registered for the application; the bank sends the user back to it after approval.
  String redirectUrl;

  /// The authorized session whose accounts can be read, or empty when the bank must be connected first.
  String sessionId;

  /// True when every value needed to connect to the bank is filled in.
  bool get isComplete =>
      applicationId.isNotEmpty &&
      privateKeyPem.isNotEmpty &&
      redirectUrl.isNotEmpty &&
      country.isNotEmpty &&
      bankName.isNotEmpty;

  /// Loads the settings saved by [save], or defaults when none were saved.
  static Future<EnableBankingSettings> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<dynamic> savedAccounts = json.decode(prefs.getString(_keyAccounts) ?? '[]') as List<dynamic>;
    return EnableBankingSettings(
      applicationId: prefs.getString(_keyApplicationId) ?? '',
      privateKeyPem: prefs.getString(_keyPrivateKeyPem) ?? '',
      redirectUrl: prefs.getString(_keyRedirectUrl) ?? '',
      country: prefs.getString(_keyCountry) ?? _defaultCountry,
      bankName: prefs.getString(_keyBankName) ?? '',
      sessionId: prefs.getString(_keySessionId) ?? '',
      accounts: savedAccounts.map((dynamic item) {
        final Map<String, dynamic> account = item as Map<String, dynamic>;
        return (
          uid: account['uid'] as String,
          iban: account['iban'] as String,
          name: account['name'] as String,
          currency: account['currency'] as String,
        );
      }).toList(),
    );
  }

  /// Forgets the authorized session, so the next download connects to the bank again.
  void clearSession() {
    sessionId = '';
    accounts = <EnableBankingAccount>[];
  }

  /// Saves every value to the device preferences.
  Future<void> save() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApplicationId, applicationId);
    await prefs.setString(_keyPrivateKeyPem, privateKeyPem);
    await prefs.setString(_keyRedirectUrl, redirectUrl);
    await prefs.setString(_keyCountry, country);
    await prefs.setString(_keyBankName, bankName);
    await prefs.setString(_keySessionId, sessionId);
    await prefs.setString(
      _keyAccounts,
      json.encode(
        accounts
            .map(
              (EnableBankingAccount account) => <String, String>{
                'uid': account.uid,
                'iban': account.iban,
                'name': account.name,
                'currency': account.currency,
              },
            )
            .toList(),
      ),
    );
  }
}
