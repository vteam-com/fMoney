// ignore: fcheck_layers
// Layers: an investment and its transaction reference each other.
// ignore_for_file: unnecessary_this
// ignore: fcheck_dead_code
import 'dart:ui' show TextAlign;

import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/stock_cumulative_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';

const int _unsetId = -1;
const int _zeroInt = 0;
const int _oneInt = 1;
const double _zeroDouble = 0.0;
const double _oneDouble = 1.0;
const int _positiveMultiplier = 1;
const int _negativeMultiplier = -1;

/// Represents investment.
class Investment extends DataObject {
  Investment({
    required int id, // 1
    required int security, // 1
    required double unitPrice, // 2
    required double units, // 3
    required int investmentType, // 9
    required int tradeType, // 10
    double commission = _zeroDouble, // 4
    double markUpDown = _zeroDouble, // 5
    double taxes = _zeroDouble, // 6
    double fees = _zeroDouble, // 7
    double load = _zeroDouble, // 8
    int taxExempt = _zeroInt, // 11
    double withholding = _zeroDouble, // 12
    this.data,
  }) {
    this.fieldId.value = id;
    this.fieldSecurity.value = security;
    this.fieldUnitPrice.value.setAmount(unitPrice);
    this.fieldUnits.value = units;
    this.fieldCommission.value.setAmount(commission);
    this.fieldMarkUpDown.value.setAmount(markUpDown);
    this.fieldTaxes.value.setAmount(taxes);
    this.fieldFees.value.setAmount(fees);
    this.fieldLoad.value.setAmount(load);
    this.fieldInvestmentType.value = investmentType;
    this.fieldTradeType.value = tradeType;
    this.fieldTaxExempt.value = taxExempt;
    this.fieldWithholding.value.setAmount(withholding);
  }

  /// Constructor from a SQLite row
  factory Investment.fromJson(MyJson row, [TransactionData? data]) {
    return Investment(
      // 1
      id: row.getInt(SharedDomainStrings.domainString057, _unsetId),
      // 1
      security: row.getInt(SharedDomainStrings.domainString125),
      // 2
      unitPrice: row.getDouble(SharedDomainStrings.domainString148),
      // 3
      units: row.getDouble(SharedDomainStrings.domainString149),
      // 4
      commission: row.getDouble(SharedDomainStrings.domainString039),
      // 5
      markUpDown: row.getDouble(SharedDomainStrings.domainString085),
      // 6
      taxes: row.getDouble(SharedDomainStrings.domainString138),
      // 7
      fees: row.getDouble(SharedDomainStrings.domainString053),
      // 8
      load: row.getDouble(SharedDomainStrings.domainString082),
      // 9
      investmentType: row.getInt(SharedDomainStrings.domainString060),
      // 10
      tradeType: row.getInt(SharedDomainStrings.domainString140),
      // 11
      taxExempt: row.getInt(SharedDomainStrings.domainString134),
      // 12
      withholding: row.getDouble(SharedDomainStrings.domainString153),
      data: data,
    );
  }
  final TransactionData? data;

  FieldMoney<Investment> fieldActivityDividend = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldActivityDividend,
    name: 'ActivityDividend',
    getValueForDisplay: (Investment instance) => AmountModel(amount: instance.activityDividend),
  );

  FieldMoney<Investment> fieldActivityAmount = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldActivityAmount,
    name: SharedStrings.investmentFieldActivityAmount,
    getValueForDisplay: (Investment instance) => AmountModel(amount: instance.activityAmount),
  );

  /// 4    Commission      money   0                    0
  FieldMoney<Investment> fieldCommission = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldCommission,
    serializeName: SharedDomainStrings.domainString039,
    getValueForDisplay: (Investment instance) => instance.fieldCommission.value,
    getValueForSerialization: (Investment instance) => instance.fieldCommission.value.asDouble(),
  );

  /// 7    Fees            money   0                    0
  FieldMoney<Investment> fieldFees = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldFees,
    serializeName: SharedDomainStrings.domainString053,
    getValueForDisplay: (Investment instance) => instance.fieldFees.value,
    getValueForSerialization: (Investment instance) => instance.fieldFees.value.asDouble(),
  );

  FieldQuantity<Investment> fieldHoldingShares = FieldQuantity<Investment>(
    labelKey: AppTranslationKeys.fieldHolding,
    name: SharedStrings.investmentFieldHolding,
    footer: FooterType.average,
    getValueForDisplay: (Investment instance) => instance.fieldHoldingShares.value,
  );

  FieldMoney<Investment> fieldHoldingSharesValue = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldHoldingValue,
    name: SharedStrings.investmentFieldHoldingValue,
    footer: FooterType.average,
    getValueForDisplay: (Investment instance) {
      return AmountModel(
        amount: instance.fieldHoldingShares.value * instance.unitPriceAdjusted,
      );
    },
  );

  /// Id
  //// 0    Id              bigint  0                    1
  FieldId<Investment> fieldId = FieldId<Investment>(
    getValueForSerialization: (Investment instance) => instance.uniqueId,
  );

  /// 9    InvestmentType  INT     1                    0
  FieldInt<Investment> fieldInvestmentType = FieldInt<Investment>(
    labelKey: AppTranslationKeys.fieldActivity,
    name: SharedStrings.investmentFieldActivity,
    serializeName: SharedDomainStrings.domainString060,
    align: TextAlign.center,
    columnWidth: ColumnWidth.tiny,
    type: FieldType.text,
    footer: FooterType.count,
    getValueForDisplay: (Investment instance) => instance._investmentTypeAsString,
    getValueForSerialization: (Investment instance) => instance.fieldInvestmentType.value,
    setValue: (Investment instance, dynamic value) {
      instance.stashValueBeforeEditing();
      instance.fieldInvestmentType.value = getInvestmentTypeFromValue(value as int).index;
    },
  );

  /// 8    Load            money   0                    0
  FieldMoney<Investment> fieldLoad = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldLoad,
    serializeName: SharedDomainStrings.domainString082,
    getValueForDisplay: (Investment instance) => instance.fieldLoad.value,
    getValueForSerialization: (Investment instance) => instance.fieldLoad.value.asDouble(),
  );

  /// 5    MarkUpDown      money   0                    0
  FieldMoney<Investment> fieldMarkUpDown = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldMarkUpDown,
    serializeName: SharedDomainStrings.domainString085,
    getValueForDisplay: (Investment instance) => instance.fieldMarkUpDown.value.asDouble(),
  );

  FieldMoney<Investment> fieldNetValueOfEvent = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldNetValue,
    name: 'NetValue',
    footer: FooterType.average,
    getValueForDisplay: (Investment instance) {
      return AmountModel(amount: instance.transactionNetValue);
    },
  );

  /// 1    Security        INT     1                    0
  FieldInt<Investment> fieldSecurity = FieldInt<Investment>(
    labelKey: AppTranslationKeys.fieldSecurity,
    serializeName: SharedDomainStrings.domainString125,
    getValueForDisplay: (Investment instance) => instance.fieldSecurity.value,
  );

  FieldString<Investment> fieldSecuritySymbol = FieldString<Investment>(
    labelKey: AppTranslationKeys.fieldSymbol,
    name: SharedStrings.investmentFieldSymbol,
    columnWidth: ColumnWidth.tiny,
    getValueForDisplay: (Investment instance) => instance.symbol,
    getValueForSerialization: (Investment instance) => instance.fieldSecuritySymbol.value,
    // The symbol shown comes from fieldSecurity, so an edit points the investment at the
    // existing security with that symbol; an unknown symbol leaves the investment unchanged.
    setValue: (Investment instance, dynamic value) {
      final Investment investment = instance;
      final String symbol = value as String;
      final Security? security = investment.data?.getSecurityBySymbol(symbol);
      if (security != null) {
        investment.stashValueBeforeEditing();
        investment.fieldSecurity.value = security.uniqueId;
        investment.fieldSecuritySymbol.value = symbol;
      }
    },
  );

  FieldString<Investment> fieldSplitRatioAsText = FieldString<Investment>(
    labelKey: AppTranslationKeys.fieldSplit,
    name: SharedStrings.investmentFieldSplit,
    align: TextAlign.right,
    columnWidth: ColumnWidth.tiny,
    footer: FooterType.none,
    getValueForDisplay: (Investment instance) =>
        '${SharedDomainStrings.domainString159}${formatDoubleTrimZeros(instance._splitRatio)}',
  );

  /// 11   TaxExempt       bit     0                    0
  FieldInt<Investment> fieldTaxExempt = FieldInt<Investment>(
    labelKey: AppTranslationKeys.fieldTaxable,
    name: SharedDomainStrings.domainString137,
    serializeName: SharedDomainStrings.domainString134,
    columnWidth: ColumnWidth.nano,
    align: TextAlign.center,
    type: FieldType.text,
    getValueForDisplay: (Investment instance) => instance.fieldTaxExempt.value == _oneInt
        ? SharedDomainStrings.domainString090
        : SharedDomainStrings.domainString156,
    getValueForSerialization: (Investment instance) => instance.fieldTaxExempt.value,
  );

  /// 6    Taxes           money   0                    0
  FieldMoney<Investment> fieldTaxes = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldTaxes,
    serializeName: SharedDomainStrings.domainString138,
    getValueForDisplay: (Investment instance) => instance.fieldTaxes.value,
    getValueForSerialization: (Investment instance) => instance.fieldTaxes.value.asDouble(),
  );

  /// 10   TradeType       INT     0                    0
  FieldInt<Investment> fieldTradeType = FieldInt<Investment>(
    labelKey: AppTranslationKeys.fieldTradeType,
    serializeName: SharedDomainStrings.domainString140,
    type: FieldType.text,
    getValueForDisplay: (Investment instance) =>
        InvestmentTradeType.values[instance.fieldTradeType.value].name.toUpperCase(),
    getValueForSerialization: (Investment instance) => instance.fieldTradeType.value,
    setValue: (Investment instance, dynamic value) {
      // instance.stashValueBeforeEditing();
      instance.fieldTradeType.value = value as int;
    },
  );

  FieldString<Investment> fieldTransactionAccountName = FieldString<Investment>(
    labelKey: AppTranslationKeys.fieldAccount,
    name: SharedStrings.investmentFieldAccount,
    columnWidth: ColumnWidth.largest,
    getValueForDisplay: (Investment instance) {
      return instance.transactionInstance?.accountName ?? SharedDomainStrings.domainString005;
    },
  );

  FieldDate<Investment> fieldTransactionDate = FieldDate<Investment>(
    labelKey: AppTranslationKeys.fieldDate,
    name: SharedStrings.investmentFieldDate,
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Investment instance) => instance.date,
    sort: (Investment a, Investment b, bool ascending) => sortByDateAndInvestmentType(a, b, ascending),
  );

  /// 2    UnitPrice       money   1
  FieldMoney<Investment> fieldUnitPrice = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldPrice,
    name: SharedStrings.investmentFieldPrice,
    serializeName: SharedDomainStrings.domainString148,
    footer: FooterType.average,
    getValueForDisplay: (Investment instance) => instance.fieldUnitPrice.value,
    getValueForSerialization: (Investment instance) => instance.fieldUnitPrice.value.asDouble(),
    setValue: (Investment instance, dynamic value) {
      // instance.stashValueBeforeEditing();
      instance.fieldUnitPrice.value.setAmount(value);
    },
  );

  FieldMoney<Investment> fieldUnitPriceAdjusted = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldPriceAdjusted,
    name: SharedStrings.investmentFieldPriceAdjusted,
    footer: FooterType.average,
    getValueForDisplay: (Investment instance) => AmountModel(amount: instance.unitPriceAdjusted),
  );

  /// 3    Units           money   0                    0
  FieldQuantity<Investment> fieldUnits = FieldQuantity<Investment>(
    labelKey: AppTranslationKeys.fieldUnits,
    serializeName: SharedDomainStrings.domainString149,
    getValueForDisplay: (Investment instance) => instance.effectiveUnits,
    getValueForSerialization: (Investment instance) => instance.fieldUnits.value,
    setValue: (Investment instance, dynamic value) {
      // instance.stashValueBeforeEditing();
      instance.fieldUnits.value = smartToDouble(value);
    },
  );

  FieldQuantity<Investment> fieldUnitsAdjusted = FieldQuantity<Investment>(
    labelKey: AppTranslationKeys.fieldUnitsAdjusted,
    name: SharedStrings.investmentFieldUnitsAdjusted,
    getValueForDisplay: (Investment instance) => instance.effectiveUnitsAdjusted,
  );

  /// 12   Withholding     money   0                    0
  FieldMoney<Investment> fieldWithholding = FieldMoney<Investment>(
    labelKey: AppTranslationKeys.fieldWithholding,
    serializeName: SharedDomainStrings.domainString153,
    getValueForDisplay: (Investment instance) => instance.fieldWithholding.value,
    getValueForSerialization: (Investment instance) => instance.fieldWithholding.value.asDouble(),
  );

  double _splitRatio = _oneDouble;

  /// The actual transaction date.
  Transaction? _transactionInstance;

  // Fields for this instance
  /// Returns field definitions for this instance.
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  /// Returns a short string representation used by generic data views.
  @override
  String getRepresentation() {
    return fieldSecurity.value.toString();
  }

  /// Returns a debug-friendly string describing this investment.
  @override
  String toString() {
    return '$uniqueId $date ${fieldInvestmentType.getValueForDisplay(this)} ${fieldSecuritySymbol.getValueForDisplay(this)} $effectiveUnits ${fieldUnitPrice.value} ${fieldHoldingShares.value} $activityAmount';
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<Investment> _fieldDefinitionCache = FieldDefinitionCache<Investment>(
    instanceFactory: () => Investment.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Investment>>[
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldId),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldTransactionDate,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldTransactionAccountName,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldSecurity),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldSecuritySymbol,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldInvestmentType,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldTradeType,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldUnits,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldSplitRatioAsText,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldUnitsAdjusted,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldHoldingShares,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldUnitPrice,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldUnitPriceAdjusted,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldCommission,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldMarkUpDown),
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldTaxes),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldFees,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldLoad,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldTaxExempt),
      FieldBlueprint<Investment>(selector: (Investment instance) => instance.fieldWithholding),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldActivityAmount,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldHoldingSharesValue,
        includeInColumnView: true,
      ),
      FieldBlueprint<Investment>(
        selector: (Investment instance) => instance.fieldNetValueOfEvent,
        includeInEntity: false,
        includeInColumnView: true,
      ),
    ],
  );

  /// Returns the investment activity type.
  InvestmentType get actionType => getInvestmentTypeFromValue(this.fieldInvestmentType.value);

  /// Returns the transaction amount for this investment (0 if missing).
  double get activityAmount {
    // if (investmentType.value != InvestmentType.dividend.index &&
    //     investmentType.value != InvestmentType.add.index &&
    //     investmentType.value != InvestmentType.remove.index) {
    return transactionInstance?.fieldAmount.value.asDouble() ?? _zeroDouble;
    // }
    // return 0.00;
  }

  /// Applies stock split ratio for this security up to this investment date.
  void applySplits() {
    _splitRatio = data?.getSplitRatioForSecurityBeforeDate(fieldSecurity.value, date) ?? _oneDouble;
  }

  /// Returns the cost basis for the shares at the adjusted unit price.
  double get costForShares => this.effectiveUnitsAdjusted * this.unitPriceAdjusted;

  /// Returns the transaction date for this investment (today if missing).
  DateTime get date {
    return transactionInstance?.fieldDateTime.value ?? DateTime.now();
  }

  /// Returns units adjusted for buy/sell sign.
  double get effectiveUnits {
    if (this.fieldUnits.value == _zeroDouble) {
      return _zeroDouble;
    }

    return this.fieldUnits.value * _signBasedOnActivity;
  }

  // Buy is a positive value
  // Sell is negative value
  /// Returns units adjusted for buy/sell sign and stock splits.
  double get effectiveUnitsAdjusted {
    if (this.fieldUnits.value == _zeroDouble) {
      return _zeroDouble;
    }

    return this.fieldUnits.value * this._splitRatio * _signBasedOnActivity;
  }

  /// Returns the field definitions for Investment entities.
  static Fields<Investment> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for Investment column view.
  static Fields<Investment> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns the final cumulative amount for this investment.
  StockCumulative get finalAmount {
    final StockCumulative cumulative = StockCumulative();
    cumulative.quantity = _negativeMultiplier * effectiveUnits * this.fieldUnitPrice.value.asDouble();
    cumulative.amount += this.fieldCommission.value.asDouble();
    return cumulative;
  }

  /// Returns the original (pre-split) cost basis for this investment.
  double get originalCostBasis {
    // looking for the original un-split cost basis at the date of this transaction.
    final double proceeds = this.fieldUnitPrice.value.asDouble() * this.fieldUnits.value;

    final Transaction? transaction = transactionInstance;
    if (transaction != null && transaction.fieldAmount.value.asDouble() != _zeroDouble) {
      // We may have paid more for the stock than "price" in a buy transaction because of brokerage fees and
      // this can be included in the cost basis.  We may have also received less than "price" in a sale
      // transaction, and that can also reduce our capital gain, so we use the transaction amount if we
      // have one.
      return transaction.fieldAmount.value.asDouble().abs();
    }

    // But if the sale proceeds were not recorded for some reason, then we fall back on the proceeds.
    return proceeds;
  }

  /// Sorts investments by date, then by investment type.
  static int sortByDateAndInvestmentType(Investment a, Investment b, bool ascending) {
    int result = sortByDate(a.date, b.date, ascending);

    if (result == _zeroInt) {
      // If on the same date sort so that "Buy" is before "Sell"
      result = sortByValue(
        a.fieldInvestmentType.value,
        b.fieldInvestmentType.value,
        ascending,
      );
    }

    // if (result == _zeroInt) {
    //   // then if needed sort by amount
    //   result = sortByValue(
    //     a.finalAmount.amount.abs(),
    //     b.finalAmount.amount.abs(),
    //     !ascending,
    //   );
    // }
    return result;
  }

  /// Returns the security symbol for this investment.
  String get symbol => data?.getSecuritySymbolFromId(fieldSecurity.value) ?? SharedDomainStrings.domainString150;

  /// Returns the holding value based on current holding shares and adjusted unit price.
  double get transactionHoldingValue => this.fieldHoldingShares.value * this.unitPriceAdjusted;

  /// The transaction this investment belongs to, looked up by the shared ID.
  Transaction? get transactionInstance {
    _transactionInstance ??= data?.getTransaction(this.uniqueId);
    return _transactionInstance;
  }

  /// Sets the transaction this investment belongs to.
  set transactionInstance(Transaction? value) {
    _transactionInstance = value;
  }

  /// Returns holding value plus activity amount.
  double get transactionNetValue => transactionHoldingValue + this.activityAmount;

  /// Returns the dividend amount for dividend investments.
  double get activityDividend {
    if (fieldInvestmentType.value == InvestmentType.dividend.index) {
      final Transaction? transaction = transactionInstance;
      if (transaction != null) {
        return transaction.fieldAmount.value.asDouble();
      }
    }
    return _zeroDouble;
  }

  String get _investmentTypeAsString => getInvestmentTypeTextFromValue(this.fieldInvestmentType.value);

  int get _signBasedOnActivity =>
      <InvestmentType>[
        InvestmentType.buy,
        InvestmentType.add,
      ].contains(getInvestmentTypeFromValue(this.fieldInvestmentType.value))
      ? _positiveMultiplier
      : _negativeMultiplier;

  /// Returns the unit price adjusted for stock splits.
  double get unitPriceAdjusted => this.fieldUnitPrice.value.asDouble() / this._splitRatio;
}
