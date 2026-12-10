import 'dart:ui' show TextAlign;

import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/dividend_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/stock_split_entity.dart';

/*
  cid  name          type          notnull  dflt_value  pk
  ---  ------------  ------------  -------  ----------  --
  0    Id            INT           0                    1
  1    Name          nvarchar(80)  1                    0
  2    Symbol        nchar(20)     1                    0
  3    Price         money         0                    0
  4    LastPrice     money         0                    0
  5    CUSPID        nchar(20)     0                    0
  6    SECURITYTYPE  INT           0                    0
  7    TAXABLE       tinyint       0                    0
  8    PriceDate     datetime      0                    0
 */

/// Represents security.
class Security extends DataObject {
  Security({
    required int id,
    required String name,
    required String symbol,
    required double price,
    required double lastPrice,
    required String cuspid,
    required int securityType,
    required int taxable,
    required DateTime? priceDate,
  }) {
    this.fieldId.value = id;
    this.fieldName.value = name;
    this.fieldSymbol.value = symbol;
    this.fieldPrice.value.setAmount(price);
    this.fieldLastPrice.value.setAmount(lastPrice);
    this.fieldCuspid.value = cuspid;
    this.fieldSecurityType.value = securityType;
    this.taxable.value = taxable;
    this.fieldPriceDate.value = priceDate;
  }

  /// Constructor from a SQLite row
  factory Security.fromJson(MyJson row) {
    return Security(
      // 0
      id: row.getInt(SharedDomainStrings.domainString057, -1),
      // 1
      name: row.getString(SharedDomainStrings.domainString088),
      // 2
      symbol: row.getString(SharedDomainStrings.domainString131),
      // 3
      price: row.getDouble(SharedDomainStrings.domainString108),
      // 4
      lastPrice: row.getDouble(SharedDomainStrings.domainString079),
      // 5
      cuspid: row.getString(SharedDomainStrings.domainString027),
      // 6
      securityType: row.getInt(SharedDomainStrings.domainString120),
      // 7
      taxable: row.getInt(SharedDomainStrings.columnSecurityTaxable),
      // 8
      priceDate: row.getDate(SharedDomainStrings.domainString109),
    );
  }

  final FieldMoney<Security> fieldHoldingValue = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldHoldingsValue,
    name: 'HoldingsValue',
    getValueForDisplay: (Security instance) => AmountModel(amount: instance.holdingValue),
  );

  List<Dividend> dividends = <Dividend>[];
  FieldMoney<Security> fieldActivityDividend = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldDividend,
    name: 'Dividend',
    getValueForDisplay: (Security instance) => instance.fieldActivityDividend.value,
  );

  FieldMoney<Security> fieldActivityProfit = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldActivityProfit,
    name: 'ActivityProfit',
    getValueForDisplay: (Security instance) => instance.fieldActivityProfit.value,
  );

  // 5
  FieldString<Security> fieldCuspid = FieldString<Security>(
    labelKey: AppTranslationKeys.fieldCuspid,
    serializeName: SharedDomainStrings.domainString027,
    getValueForDisplay: (Security instance) => instance.fieldCuspid.value,
  );

  FieldQuantity<Security> fieldHoldingShares = FieldQuantity<Security>(
    labelKey: AppTranslationKeys.fieldHolding,
    name: 'Holding',
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Security instance) => instance.fieldHoldingShares.value,
  );

  // 0
  FieldId<Security> fieldId = FieldId<Security>(
    getValueForSerialization: (Security instance) => instance.uniqueId,
  );

  // 4
  FieldMoney<Security> fieldLastPrice = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldLastPrice,
    name: 'Last Price',
    serializeName: SharedDomainStrings.domainString079,
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Security instance) => instance.fieldLastPrice.value,
    getValueForSerialization: (Security instance) => instance.fieldLastPrice.value.asDouble(),
    setValue: (Security instance, dynamic value) {
      instance.fieldLastPrice.value.setAmount(value);
    },
  );

  // 1
  FieldString<Security> fieldName = FieldString<Security>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    columnWidth: ColumnWidth.largest,
    getValueForDisplay: (Security instance) => instance.fieldName.value,
    setValue: (Security instance, dynamic value) {
      instance.fieldName.value = value as String;
    },
  );

  // Not persisted fields

  FieldInt<Security> fieldNumberOfTrades = FieldInt<Security>(
    labelKey: AppTranslationKeys.fieldTrades,
    name: 'Trades',
    columnWidth: ColumnWidth.nano,
    getValueForDisplay: (Security instance) => instance.fieldNumberOfTrades.value,
  );

  // 3
  FieldMoney<Security> fieldPrice = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldPrice,
    columnWidth: ColumnWidth.small,
    serializeName: SharedDomainStrings.domainString108,
    getValueForDisplay: (Security instance) => instance.fieldPrice.value,
    getValueForSerialization: (Security instance) => instance.fieldPrice.value.asDouble(),
    setValue: (Security instance, dynamic value) => instance.fieldPrice.value.setAmount(value),
  );

  // 8
  FieldDate<Security> fieldPriceDate = FieldDate<Security>(
    labelKey: AppTranslationKeys.fieldLatestPrice,
    name: 'LatestPrice',
    serializeName: SharedDomainStrings.domainString109,
    getValueForDisplay: (Security instance) => instance.fieldPriceDate.value,
    getValueForSerialization: (Security instance) => dateToSqliteFormat(instance.fieldPriceDate.value),
    setValue: (Security instance, dynamic value) {
      instance.fieldPriceDate.value = attemptToGetDateFromDynamic(
        value,
      );
    },
  );

  /// Returns total profit including activity profit, dividends, and holding value.
  double get profit =>
      this.fieldActivityProfit.value.asDouble() + this.fieldActivityDividend.value.asDouble() + this.holdingValue;
  FieldMoney<Security> fieldProfit = FieldMoney<Security>(
    labelKey: AppTranslationKeys.fieldProfit,
    name: 'Profit',
    getValueForDisplay: (Security instance) => AmountModel(amount: instance.profit),
  );

  /* 
    enum SecurityType {
      none,
      bond, // Bonds
      mutualFund,
      equity, // stocks
      moneyMarket, // cash
      etf, // electronically traded fund
      reit, // Real estate investment trust
      futures, // Futures (a type of commodity investment)
      private, // Investment in a private company.
    } 
  */
  // 6
  FieldInt<Security> fieldSecurityType = FieldInt<Security>(
    labelKey: AppTranslationKeys.fieldType,
    name: SharedDomainStrings.domainString146,
    serializeName: SharedDomainStrings.domainString120,
    columnWidth: ColumnWidth.tiny,
    type: FieldType.text,
    align: TextAlign.center,
    getValueForDisplay: (Security instance) => getSecurityTypeFromInt(
      instance.fieldSecurityType.value,
    ),
    getValueForSerialization: (Security instance) => instance.fieldSecurityType.value,
    setValue: (Security instance, dynamic value) {
      instance.fieldSecurityType.value = value as int;
    },
  );

  // 2
  FieldString<Security> fieldSymbol = FieldString<Security>(
    labelKey: AppTranslationKeys.fieldSymbol,
    serializeName: SharedDomainStrings.domainString131,
    getValueForDisplay: (Security instance) => instance.fieldSymbol.value,
    setValue: (Security instance, dynamic value) {
      instance.fieldSymbol.value = value as String;
    },
  );

  Field<Security, DateRange> fieldTransactionDateRange = Field<Security, DateRange>(
    labelKey: AppTranslationKeys.fieldDates,
    name: 'Dates',
    defaultValue: DateRange(),
    type: FieldType.dateRange,
    footer: FooterType.range,
    getValue: (Security instance) => instance.fieldTransactionDateRange.value,
    getValueForDisplay: (Security instance) => instance.fieldTransactionDateRange.value.toStringYears(),
  );

  List<StockSplit> splitsHistory = <StockSplit>[];
  // 7
  FieldInt<Security> taxable = FieldInt<Security>(
    labelKey: AppTranslationKeys.fieldTaxableUpper,
    serializeName: SharedDomainStrings.columnSecurityTaxable,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Security instance) => instance.taxable.value,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<Security> _fieldDefinitionCache = FieldDefinitionCache<Security>(
    instanceFactory: () => Security.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Security>>[
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldId),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldName, includeInColumnView: true),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldSymbol, includeInColumnView: true),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldTransactionDateRange,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldPrice, includeInColumnView: true),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldLastPrice, includeInColumnView: true),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldCuspid),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.taxable),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldPriceDate),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldSecurityType,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldNumberOfTrades,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldHoldingShares,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldHoldingValue,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldActivityProfit,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(
        selector: (Security tmp) => tmp.fieldActivityDividend,
        includeInColumnView: true,
      ),
      FieldBlueprint<Security>(selector: (Security tmp) => tmp.fieldProfit, includeInColumnView: true),
    ],
  );

  /// Returns the field definitions for Security entities.
  static Fields<Security> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for Security column view.
  static Fields<Security> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns a display string for the security type index.
  static String getSecurityTypeFromInt(int index) {
    if (isIndexInRange(SecurityType.values, index)) {
      return SecurityType.values[index].name;
    }
    return '';
  }

  /// Returns the holding value based on shares and latest price.
  double get holdingValue => this.fieldHoldingShares.value * this.fieldPrice.value.asDouble();
}
