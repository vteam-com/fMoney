import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/currency_entity.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';

/// Represents currencies.
class Currencies extends MoneyObjects<Currency> {
  /// Creates the collection of the Currencies table.
  Currencies()
    : super(tableName: SharedStrings.tableCurrencies, displayNameKey: AppTranslationKeys.collectionCurrencies);

  @override
  Currency instanceFromJson(MyJson json) {
    return Currency.fromJson(json);
  }

  /// Finds a currency by its symbol.
  Currency? getCurrencyFromSymbol(String symbolToMatch) {
    return iterableList().firstWhereOrNull(
      (Currency currency) => currency.fieldSymbol.value == symbolToMatch,
    );
  }

  /// Returns the exchange ratio for a currency symbol; defaults to 1 if not found.
  double getRatioFromSymbol(String symbol) {
    final Currency? currency = getCurrencyFromSymbol(symbol);
    if (currency == null) {
      return 1;
    }
    return currency.fieldRatio.value;
  }
}
