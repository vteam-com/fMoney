import 'dart:ui' show TextAlign;

import 'package:money/data/models/account_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/locale_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/// Currency ratio of a currency whose exchange rate is unknown.
const double _noCurrencyRatio = 0.0;

/// Accounts like Banks
class Account extends DataObject {
  /// Constructor
  Account();

  /// Constructor from a SQLite row
  factory Account.fromJson(MyJson row) {
    return Account()
      ..fieldId.value = row.getInt(SharedDomainStrings.domainString057)
      ..fieldAccountId.value = row.getString(SharedDomainStrings.domainString013)
      ..fieldOfxAccountId.value = row.getString(SharedDomainStrings.domainString095)
      ..fieldName.value = row.getString(SharedDomainStrings.domainString088)
      ..fieldDescription.value = row.getString(SharedDomainStrings.domainString046)
      ..fieldType.value = enumFromIndex(
        AccountType.values,
        row.getInt(SharedDomainStrings.domainString146),
        AccountType.checking,
      )
      ..fieldOpeningBalance.value.setAmount(row.getDouble(SharedDomainStrings.domainString099))
      ..fieldCurrency.value = row.getString(
        SharedDomainStrings.domainString042,
        Constants.defaultCurrency,
      )
      ..fieldOnlineAccount.value = row.getInt(SharedDomainStrings.domainString098)
      ..fieldWebSite.value = row.getString(SharedDomainStrings.domainString152)
      ..fieldReconcileWarning.value = row.getInt(SharedDomainStrings.domainString115)
      ..fieldLastSync.value = row.getDate(SharedDomainStrings.domainString081)
      ..fieldSyncGuid.value = row.getString(SharedDomainStrings.domainString132)
      ..fieldFlags.value = row.getInt(SharedDomainStrings.domainString055)
      ..fieldLastBalance.value = row.getDate(SharedDomainStrings.domainString078)
      ..fieldCategoryIdForPrincipal.value = row.getInt(
        SharedDomainStrings.domainString037,
        -1,
      )
      ..fieldCategoryIdForInterest.value = row.getInt(
        SharedDomainStrings.domainString036,
        -1,
      );
  }

  /// Balance
  double balance = 0.00;

  // Account ID
  // 1|AccountId|nchar(20)|0||0
  FieldString<Account> fieldAccountId = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldAccountIdentifier,
    name: 'Account ID',
    serializeName: SharedDomainStrings.domainString013,
    getValueForDisplay: (Account instance) => instance.fieldAccountId.value,
    setValue: (Account instance, dynamic value) => instance.fieldAccountId.value = value as String,
  );

  /// Balance in Native currency
  FieldMoney<Account> fieldBalanceNative = FieldMoney<Account>(
    labelKey: AppTranslationKeys.fieldBalanceNative,
    name: 'BalanceN',
    footer: FooterType.range,
    getValueForDisplay: (Account instance) {
      final Account accountInstance = instance;
      return AmountModel(
        amount: accountInstance.balance,
        iso4217: accountInstance.getAccountCurrencyAsText(),
      );
    },
  );

  /// Balance Normalized use in the List view
  FieldMoney<Account> fieldBalanceNormalized = FieldMoney<Account>(
    labelKey: AppTranslationKeys.fieldBalanceNormalized,
    name: 'Balance(USD)',
    footer: FooterType.range,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Account instance) {
      final Account accountInstance = instance;
      return AmountModel(
        amount: accountInstance.toNormalized(accountInstance.balance),
        iso4217: Constants.defaultCurrency,
      );
    },
  );

  /// categoryIdForInterest
  /// 16|CategoryIdForInterest|INT|0||0
  FieldInt<Account> fieldCategoryIdForInterest = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldCategoryForInterest,
    name: 'Category for Interest',
    serializeName: SharedDomainStrings.domainString036,
    type: FieldType.text,
    defaultValue: 0,
    useAsDetailPanels: (Account instance) => instance.fieldType.value == AccountType.loan,
    getValueForDisplay: (Account instance) => DataObject.getCategoryName(
      instance.fieldCategoryIdForInterest.value,
    ),
    getValueForSerialization: (Account instance) => instance.fieldCategoryIdForInterest.value,
  );

  /// categoryIdForPrincipal
  /// 15 | CategoryIdForPrincipal|INT|0||0
  FieldInt<Account> fieldCategoryIdForPrincipal = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldCategoryForPrincipal,
    name: 'Category for Principal',
    serializeName: SharedDomainStrings.domainString037,
    type: FieldType.text,
    defaultValue: 0,
    useAsDetailPanels: (Account instance) => instance.fieldType.value == AccountType.loan,
    getValueForDisplay: (Account instance) => DataObject.getCategoryName(
      instance.fieldCategoryIdForPrincipal.value,
    ),
    getValueForSerialization: (Account instance) => instance.fieldCategoryIdForPrincipal.value,
  );

  // ------------------------------------------------
  // Properties that are not persisted

  /// Transaction Count
  FieldInt<Account> fieldCount = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldTransactions,
    name: SharedDomainStrings.domainString143,
    columnWidth: ColumnWidth.tiny,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Account instance) => instance.fieldCount.value,
  );

  /// Currency
  /// 7|Currency|nchar(3)|0||0
  FieldString<Account> fieldCurrency = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldCurrency,
    serializeName: SharedDomainStrings.domainString042,
    align: TextAlign.center,
    columnWidth: ColumnWidth.tiny,
    type: FieldType.widget,
    getValueForDisplay: (Account instance) => instance.getAccountCurrencyAsText(),
    getValueForReading: (Account instance) => instance.getAccountCurrencyAsText(),
    // save what was stored: a blank currency means "the default" and must stay blank
    getValueForSerialization: (Account instance) => instance.fieldCurrency.value,
    setValue: (Account instance, dynamic value) => instance.fieldCurrency.value = value as String,
    sort: sortOnString<Account>((Account a) => a.getAccountCurrencyAsText()),
  );

  // Description
  // 4|Description|nvarchar(255)|0||0
  FieldString<Account> fieldDescription = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldDescription,
    serializeName: SharedDomainStrings.domainString046,
    setValue: (Account instance, dynamic value) => instance.fieldDescription.value = value as String,
    getValueForDisplay: (Account instance) => instance.fieldDescription.value,
  );

  /// Flags
  /// 13|Flags|INT|0||0
  FieldInt<Account> fieldFlags = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldFlags,
    serializeName: SharedDomainStrings.domainString055,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Account instance) => instance.fieldFlags.value,
  );

  // Id
  // 0|Id|INT|0||1
  FieldId<Account> fieldId = FieldId<Account>(
    getValueForSerialization: (Account instance) => instance.uniqueId,
  );

  Field<Account, bool> fieldIsAccountOpen = Field<Account, bool>(
    labelKey: AppTranslationKeys.fieldAccountIsOpen,
    name: 'Account is open',
    defaultValue: false,
    useAsDetailPanels: defaultCallbackValueTrue,
    type: FieldType.toggle,
    getValueForDisplay: (Account instance) => !instance.isClosed(),
    setValue: (Account instance, dynamic value) {
      instance.isOpen = value as bool;
      DataObject.onMutationChanged?.call(
        mutation: MutationType.changed,
        moneyObject: instance,
      );
    },
  );

  /// Last Balance date
  /// 14|LastBalance|datetime|0||0
  FieldDate<Account> fieldLastBalance = FieldDate<Account>(
    labelKey: AppTranslationKeys.fieldLastBalance,
    serializeName: SharedDomainStrings.domainString078,
    getValueForDisplay: (Account instance) => dateToIso8601OrDefaultString(
      instance.fieldLastBalance.value,
    ),
    getValueForSerialization: (Account instance) => dateToSqliteFormat(instance.fieldLastBalance.value),
  );

  /// LastSync Date & Time
  /// 11|LastSync|datetime|0||0
  FieldDate<Account> fieldLastSync = FieldDate<Account>(
    labelKey: AppTranslationKeys.fieldLastSync,
    serializeName: SharedDomainStrings.domainString081,
    getValueForDisplay: (Account instance) => instance.fieldLastSync.value,
    getValueForSerialization: (Account instance) => dateToSqliteFormat(instance.fieldLastSync.value),
  );

  // Name
  // 3|Name|nvarchar(80)|1||0
  FieldString<Account> fieldName = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    columnWidth: ColumnWidth.large,
    type: FieldType.widget,
    getValueForDisplay: (Account instance) => instance.fieldName.value,
    getValueForSerialization: (Account instance) => instance.fieldName.value,
    setValue: (Account instance, dynamic value) => instance.fieldName.value = value as String,
    sort: sortOnString<Account>((Account a) => a.fieldName.value),
  );

  // OFX Account Id
  // 2|OfxAccountId|nvarchar(50)|0||0
  FieldString<Account> fieldOfxAccountId = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldOfxAccountId,
    serializeName: SharedDomainStrings.domainString095,
    getValueForDisplay: (Account instance) => instance.fieldOfxAccountId.value,
    setValue: (Account instance, dynamic value) => instance.fieldOfxAccountId.value = value as String,
  );

  /// OnlineAccount
  /// 8|OnlineAccount|INT|0||0
  FieldInt<Account> fieldOnlineAccount = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldOnlineAccount,
    serializeName: SharedDomainStrings.domainString098,
    getValueForSerialization: (Account instance) => instance.fieldOnlineAccount.value,
  );

  // 6 Open Balance
  // 6|OpeningBalance|money|0||0
  FieldMoney<Account> fieldOpeningBalance = FieldMoney<Account>(
    labelKey: AppTranslationKeys.fieldOpeningBalance,
    name: 'Opening Balance',
    serializeName: SharedDomainStrings.domainString099,
    getValueForDisplay: (Account instance) => instance.fieldOpeningBalance.value,
    getValueForSerialization: (Account instance) => instance.fieldOpeningBalance.value.asDouble(),
  );

  /// ReconcileWarning
  /// 10|ReconcileWarning|INT|0||0
  FieldInt<Account> fieldReconcileWarning = FieldInt<Account>(
    labelKey: AppTranslationKeys.fieldReconcileWarning,
    serializeName: SharedDomainStrings.domainString115,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForSerialization: (Account instance) => instance.fieldReconcileWarning.value,
  );

  FieldMoney<Account> fieldStockHoldingEstimation = FieldMoney<Account>(
    labelKey: AppTranslationKeys.fieldStockValue,
    name: 'StockValue',
    getValueForDisplay: (Account instance) => instance.fieldStockHoldingEstimation.value,
  );

  /// SyncGuid
  /// 12|SyncGuid|uniqueidentifier|0||0
  FieldString<Account> fieldSyncGuid = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldSyncGuid,
    serializeName: SharedDomainStrings.domainString132,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForSerialization: (Account instance) =>
        // this field can not be blank, it needs to be a valid GUID or Null
        instance.fieldSyncGuid.value.isEmpty ? null : instance.fieldSyncGuid.value,
  );

  // Type of account
  // 5|Type|INT|1||0
  Field<Account, AccountType> fieldType = Field<Account, AccountType>(
    labelKey: AppTranslationKeys.fieldType,
    type: FieldType.text,
    align: TextAlign.center,
    columnWidth: ColumnWidth.small,
    serializeName: SharedDomainStrings.domainString146,
    defaultValue: AccountType.checking,
    getValueForDisplay: (Account instance) => getTypeAsText(instance.fieldType.value),
    getValueForSerialization: (Account instance) => instance.fieldType.value.index,
    setValue: (Account instance, dynamic value) {
      instance.fieldType.value = AccountType.values[value as int];
    },
  );

  FieldDate<Account> fieldUpdatedOn = FieldDate<Account>(
    labelKey: AppTranslationKeys.fieldUpdated,
    name: 'Updated',
    columnWidth: ColumnWidth.tiny,
    getValueForDisplay: (Account instance) {
      if (instance.fieldLastSync.value == null) {
        return instance.fieldUpdatedOn.value;
      }
      return newestDate(
        instance.fieldLastSync.value,
        instance.fieldUpdatedOn.value,
      );
    },
  );

  /// WebSite
  /// 9|WebSite|nvarchar(512)|0||0
  FieldString<Account> fieldWebSite = FieldString<Account>(
    labelKey: AppTranslationKeys.fieldWebSite,
    serializeName: SharedDomainStrings.domainString152,
    getValueForDisplay: (Account instance) => instance.fieldWebSite.value,
  );

  Map</*year */ int, /*balance*/ double> maxBalancePerYears = <int, double>{};
  Map</*year */ int, /*balance*/ double> minBalancePerYears = <int, double>{};
  // cache the currency ratio
  double? ratio;

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  String getRepresentation() {
    return fieldName.value;
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<Account> _fieldDefinitionCache = FieldDefinitionCache<Account>(
    instanceFactory: () => Account.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Account>>[
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldId),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldName, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldAccountId, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldOfxAccountId),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldDescription, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldType, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldOpeningBalance),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldOnlineAccount),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldWebSite),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldReconcileWarning),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldLastSync),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldSyncGuid),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldUpdatedOn, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldFlags),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldLastBalance),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldCategoryIdForPrincipal),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldCategoryIdForInterest),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldCount, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldStockHoldingEstimation),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldBalanceNative, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldCurrency, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldBalanceNormalized, includeInColumnView: true),
      FieldBlueprint<Account>(selector: (Account tmp) => tmp.fieldIsAccountOpen),
    ],
  );

  /// Returns field definitions for Account entities.
  static Fields<Account> get fields => _fieldDefinitionCache.fields;

  /// Returns field definitions for Account column view.
  static Fields<Account> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns the account currency as a display string.
  String getAccountCurrencyAsText() {
    return getCurrencyAsString(fieldCurrency.value);
  }

  /// Returns the currency ratio for the account's currency.
  double getCurrencyRatio() {
    return DataObject.getCurrencyRatio(fieldCurrency.value);
  }

  /// Returns the account name; empty string if null.
  static String getName(Account? instance) {
    return instance == null ? '' : instance.fieldName.value;
  }

  /// True if the account is an asset account.
  bool get isAssetAccount {
    return fieldType.value == AccountType.asset;
  }

  /// Returns true if [bitIndex] is set in [value].
  bool isBitOn(int value, int bitIndex) {
    return (value & bitIndex) == bitIndex;
  }

  /// True if the account is closed.
  bool isClosed() {
    return isBitOn(fieldFlags.value, AccountFlags.closed.index);
  }

  /// True if the account is a fake/internal account.
  bool isFakeAccount() {
    return fieldType.value == AccountType.notUsed_7 || fieldType.value == AccountType.categoryFund;
  }

  /// True if the account is an investment account.
  bool isInvestmentAccount() => isInvestmentAccountType(fieldType.value);

  /// True if the account is open.
  bool get isOpen {
    return !isClosed();
  }

  /// Sets the open/closed state of the account.
  set isOpen(bool value) {
    if (value) {
      fieldFlags.value &= ~AccountFlags.closed.index; // Remove the bit at the specified position
    } else {
      fieldFlags.value |= AccountFlags.closed.index; // Set the bit at the specified position
    }
  }

  /// Returns true if the account type matches any of the given [types].
  bool matchType(List<AccountType> types) {
    if (types.isEmpty) {
      // All accounts except the fake ones
      return !isFakeAccount();
    }
    return types.contains(fieldType.value);
  }

  /// Converts [nativeValue], in this account's currency, to the default currency;
  /// returns [nativeValue] unchanged when the currency has no ratio (0).
  double toNormalized(double nativeValue) {
    final double ratio = getCurrencyRatio();
    return ratio == _noCurrencyRatio ? nativeValue : nativeValue * ratio;
  }
}
