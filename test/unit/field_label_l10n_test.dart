import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_resolver_helper.dart';
import 'package:money/l10n/app_localizations.dart';
import 'package:money/l10n/app_localizations_en.dart';
import 'package:money/l10n/app_localizations_es.dart';
import 'package:money/l10n/app_localizations_fr.dart';
import 'package:money/l10n/app_localizations_pt.dart';
import 'package:money/shared/domain/account_alias_entity.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/currency_entity.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/online_account_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_extra_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';

/// Returns every field definition of every entity, for its own view and its column view, by entity name.
Map<String, FieldDefinitions> _allEntityFields() => <String, FieldDefinitions>{
  'AccountAlias': AccountAlias.fields.definitions,
  'Account': <AnyField>[...Account.fields.definitions, ...Account.fieldsForColumnView.definitions],
  'Alias': <AnyField>[...Alias.fields.definitions, ...Alias.fieldsForColumnView.definitions],
  'Category': <AnyField>[...Category.fields.definitions, ...Category.fieldsForColumnView.definitions],
  'Currency': Currency.fields.definitions,
  'Event': <AnyField>[...Event.fields.definitions, ...Event.fieldsForColumnView.definitions],
  'Investment': <AnyField>[...Investment.fields.definitions, ...Investment.fieldsForColumnView.definitions],
  'LoanPayment': <AnyField>[...LoanPayment.fields.definitions, ...LoanPayment.fieldsForColumnView.definitions],
  // Online-banking pass-through columns are never shown: hidden in lists and left out of the detail panel.
  'OnlineAccount': OnlineAccount.fields.definitions
      .where(
        (AnyField field) =>
            field.columnWidth != ColumnWidth.hidden ||
            field.useAsDetailPanels(OnlineAccount.fromJson(<String, dynamic>{'Id': 1})),
      )
      .toList(),
  'Payee': <AnyField>[...Payee.fields.definitions, ...Payee.fieldsForColumnView.definitions],
  'RentBuilding': <AnyField>[...RentBuilding.fields.definitions, ...RentBuilding.fieldsForColumnView.definitions],
  'RentUnit': RentUnit.fields.definitions,
  'Security': <AnyField>[...Security.fields.definitions, ...Security.fieldsForColumnView.definitions],
  'StockSplit': StockSplit.fields.definitions,
  'Transaction': <AnyField>[...Transaction.fields.definitions, ...Transaction.fieldsForColumnView.definitions],
  'TransactionExtra': TransactionExtra.fields.definitions,
  'TransactionSplit': TransactionSplit.fields.definitions,
  'Transfer': Transfer.fieldsForColumnView.definitions,
};

void main() {
  test('every entity field shows a label translated in every supported language', () {
    final List<AppLocalizations> languages = <AppLocalizations>[
      AppLocalizationsEn(),
      AppLocalizationsFr(),
      AppLocalizationsEs(),
      AppLocalizationsPt(),
    ];
    final List<String> missing = <String>[];
    _allEntityFields().forEach((String entity, FieldDefinitions fields) {
      for (final AnyField field in fields) {
        // The hidden Id column is never shown, so it needs no label.
        if (field is FieldId) {
          continue;
        }
        final String? key = field.labelKey;
        if (key == null) {
          missing.add('$entity.${field.name}: no labelKey');
          continue;
        }
        for (final AppLocalizations l10n in languages) {
          if (resolveAppL10nKey(l10n, key, <String, String>{}) == key) {
            missing.add('$entity.${field.name}: $key unknown in ${l10n.localeName}');
          }
        }
      }
    });
    expect(missing, isEmpty);
  });

  test('English labels read as words, not as the identifiers the fields are stored under', () {
    final AppLocalizations english = AppLocalizationsEn();
    // A lowercase letter followed by an uppercase one, as in "BalanceNative" or "TaxRefNum".
    final RegExp camelCaseJoin = RegExp('[a-z][A-Z]');
    final List<String> identifierLike = <String>[];
    _allEntityFields().forEach((String entity, FieldDefinitions fields) {
      for (final AnyField field in fields.where((AnyField field) => field.labelKey != null)) {
        final String label = resolveAppL10nKey(english, field.labelKey!, <String, String>{});
        if (camelCaseJoin.hasMatch(label)) {
          identifierLike.add('$entity.${field.name}: "$label"');
        }
      }
    });
    expect(identifierLike, isEmpty);
  });
}
