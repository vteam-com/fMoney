// ignore: fcheck_layers
// Layers: the transaction aggregate: its investment, transfer and helpers import it back.
import 'dart:ui' show Color, TextAlign;

import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/mergeable_item_interface.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/entity_data_operations_interface.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/security_entity.dart';
import 'package:money/shared/domain/transaction_delegate_utils.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';

const int _unsetId = -1;
const int _oneInt = 1;
const double _zeroDouble = 0.0;

/// The data access a [Transaction] and the entities bound to it (investment, split, transfer) resolve
/// related accounts, payees, categories, securities, investments and transactions through.
typedef TransactionData = EntityDataOperations<Account, Payee, Category, Security, Investment, Transaction>;

/// Main source of information for this App
/// All transactions are loaded in this class [Transaction] and [Split]
class Transaction extends DataObject implements MergeableItem {
  Transaction({
    TransactionStatus status = TransactionStatus.none,
    int accountId = _unsetId,
    required DateTime? date,
    this._data,
  }) {
    // assert(date != null);
    this.fieldAccountId.value = accountId;
    this.fieldDateTime.value = date;
    this.fieldStatus.value = status;
    this.fieldFlags.value = TransactionFlags.none.index;
  }

  factory Transaction.fromDateDescriptionAmount(
    Account account,
    DateTime date,
    String description,
    double amount,
  ) {
    final Transaction t = Transaction(date: date);
    final Payee? payee = t.data.findOrCreateNewPayee(
      description,
      fireNotification: false,
    );

    t.fieldId.value = _unsetId;
    t.fieldAccountId.value = account.uniqueId;
    t.fieldPayee.value = payee?.uniqueId ?? _unsetId;
    // Like MyMoney.Net, keep the bank's text when an alias renamed it, so aliases can be re-applied later.
    if (t.payeeName != description) {
      t.fieldOriginalPayee.value = description;
    }
    t.applyCategoryFromPayeeHistory();
    t.fieldMemo.value = description;
    t.fieldAmount.value.setAmount(amount);
    return t;
  }

  factory Transaction.fromJSon(MyJson json, double runningBalance, {TransactionData? data}) {
    final Transaction t = Transaction(date: json.getDate(SharedDomainStrings.domainString044), data: data);
    // 0 ID
    t.fieldId.value = json.getInt(SharedDomainStrings.domainString057, _unsetId);
    // 1 Account ID
    t.fieldAccountId.value = json.getInt(SharedDomainStrings.domainString011, _unsetId);
    t.instanceOfAccount = t.data.getAccount(t.fieldAccountId.value);
    // 3 Status
    t.fieldStatus.value = enumFromIndex(
      TransactionStatus.values,
      json.getInt(SharedDomainStrings.domainString128),
      TransactionStatus.none,
    );
    // 4 Payee ID
    t.fieldPayee.value = json.getInt(SharedDomainStrings.domainString105, _unsetId);
    // 5 Original Payee
    t.fieldOriginalPayee.value = json.getString(SharedDomainStrings.domainString100);
    // 6 Category Id
    t.fieldCategoryId.value = json.getInt(SharedDomainStrings.domainString029, _unsetId);
    // 7 Memo
    t.fieldMemo.value = json.getString(SharedDomainStrings.domainString086);
    // 8 Number
    t.fieldNumber.value = json.getString(SharedDomainStrings.domainString092);
    // 9 Reconciled Date
    t.fieldReconciledDate.value = json.getDate(SharedDomainStrings.domainString116);
    // 10 BudgetBalanceDate
    t.fieldBudgetBalanceDate.value = json.getDate(SharedDomainStrings.domainString025);
    // 11 Transfer
    t.fieldTransfer.value = json.getInt(SharedDomainStrings.domainString144, _unsetId);
    // 12 FITID
    t.fieldFitid.value = json.getString(SharedDomainStrings.domainString051);
    // 13 Flags
    t.fieldFlags.value = json.getInt(SharedDomainStrings.domainString055);

    // 14 Amount
    t.fieldAmount.value.setAmount(json.getDouble(SharedDomainStrings.domainString017));
    // 15 Sales Tax
    t.fieldSalesTax.value.setAmount(json.getDouble(SharedDomainStrings.domainString121));
    // 16 Transfer Split
    t.fieldTransferSplit.value = json.getInt(SharedDomainStrings.domainString145, _unsetId);
    // 17 Merge Date
    t.fieldMergeDate.value = json.getDate(SharedDomainStrings.domainString087);

    // not serialized
    t.balance = runningBalance;

    return t;
  }
  @override
  int get categoryId => fieldCategoryId.value;

  @override
  set categoryId(int value) => fieldCategoryId.value = value;

  @override
  int get payeeId => fieldPayee.value;

  /// Moves this transaction to payee [value], first keeping the current payee as its original bank
  /// text when none is stored, so merging payees never loses that text.
  @override
  set payeeId(int value) {
    stashOriginalPayee();
    fieldPayee.value = value;
  }

  /// Balance native
  double balance = _zeroDouble;

  /// Color used to visually link paired credit-card statement-close and payment rows.
  /// Null means no pairing (no right-edge stripe).
  Color? pairHighlightColor;

  /// True when this row is the first row of a statement gradient region.
  bool pairHighlightTopCap = false;

  /// True when this row is the payment row ending a statement gradient region.
  bool pairHighlightBottomCap = false;

  @override
  Color getRightAdornmentColor() => pairHighlightColor ?? super.getRightAdornmentColor();

  @override
  bool getShowRightAdornmentTopCap() => pairHighlightTopCap;

  @override
  bool getShowRightAdornmentBottomCap() => pairHighlightBottomCap;

  /// Account Id
  /// SQLite  1|Account|INT|1||0
  FieldInt<Transaction> fieldAccountId = FieldInt<Transaction>(
    labelKey: AppTranslationKeys.fieldAccount,
    type: FieldType.text,
    serializeName: SharedDomainStrings.domainString011,
    align: TextAlign.left,
    footer: FooterType.count,
    defaultValue: _unsetId,
    getValueForDisplay: (Transaction instance) => instance.data.getAccountName(
      instance.fieldAccountId.value,
    ),
    getValueForSerialization: (Transaction instance) => instance.fieldAccountId.value,
    // setValue: (MoneyObject instance, dynamic newValue) => instance.fieldAccountId.value = newValue,
  );

  /// Amount
  /// 14|Amount|money|1||0
  FieldMoney<Transaction> fieldAmount = FieldMoney<Transaction>(
    labelKey: AppTranslationKeys.fieldAmount,
    name: columnIdAmount,
    serializeName: SharedDomainStrings.domainString017,
    getValueForDisplay: (Transaction instance) => AmountModel(
      amount: instance.fieldAmount.value.asDouble(),
      iso4217: instance.currency,
    ),
    getValueForSerialization: (Transaction instance) => instance.fieldAmount.value.asDouble(),
    setValue: (Transaction instance, dynamic newValue) => instance.fieldAmount.value.setAmount(newValue),
    sort: sortOnValue<Transaction>((Transaction t) => t.fieldAmount.value.asDouble()),
  );

  //------------------------------------------------------------------------
  // Not serialized
  // derived property used for display

  /// Amount Normalized to USD
  FieldMoney<Transaction> fieldAmountAsTextNormalized = FieldMoney<Transaction>(
    labelKey: AppTranslationKeys.fieldAmountNormalized,
    name: columnIdAmountNormalized,
    columnWidth: ColumnWidth.small,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => AmountModel(
      amount: instance.getNormalizedAmount(
        instance.fieldAmount.value.asDouble(),
      ),
      iso4217: Constants.defaultCurrency,
    ),
    sort: sortOnValue<Transaction>((Transaction t) => t.fieldAmount.value.asDouble()),
  );

  /// Balance native
  FieldMoney<Transaction> fieldBalanceNative = FieldMoney<Transaction>(
    labelKey: AppTranslationKeys.fieldBalance,
    name: columnIdBalance,
    columnWidth: ColumnWidth.small,
    footer: FooterType.range,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => AmountModel(
      amount: instance.balance,
      iso4217: instance.currency,
    ),
  );

  /// Balance Normalized to USD
  FieldMoney<Transaction> fieldBalanceNormalized = FieldMoney<Transaction>(
    labelKey: AppTranslationKeys.fieldBalanceNormalized,
    name: columnIdBalanceNormalized,
    columnWidth: ColumnWidth.small,
    footer: FooterType.range,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => AmountModel(
      amount: instance.getNormalizedAmount(
        instance.balance,
      ),
      iso4217: Constants.defaultCurrency,
    ),
    sort: sortOnValue<Transaction>((Transaction t) => t.balance),
  );

  /// Budget Balance Date
  /// 10|BudgetBalanceDate|datetime|0||0
  FieldDate<Transaction> fieldBudgetBalanceDate = FieldDate<Transaction>(
    labelKey: AppTranslationKeys.fieldBudgetBalanceDate,
    serializeName: SharedDomainStrings.domainString025,
    getValueForDisplay: (Transaction instance) => dateToIso8601OrDefaultString(
      instance.fieldBudgetBalanceDate.value,
    ),
    getValueForSerialization: (Transaction instance) => dateToSqliteFormat(instance.fieldBudgetBalanceDate.value),
  );

  /// Category Id
  /// SQLite 6|Category|INT|0||0
  FieldInt<Transaction> fieldCategoryId = FieldInt<Transaction>(
    labelKey: AppTranslationKeys.fieldCategory,
    type: FieldType.widget,
    columnWidth: ColumnWidth.large,
    align: TextAlign.left,
    footer: FooterType.count,
    serializeName: SharedDomainStrings.domainString029,
    defaultValue: _unsetId,
    getValueForDisplay: (Transaction instance) => instance.categoryName,
    getValueForReading: (Transaction instance) => instance.categoryName,
    getJumpBarText: (Transaction instance) => instance.categoryName,
    getValueForSerialization: (Transaction instance) => instance.fieldCategoryId.value,
    sort: sortOnString<Transaction>((Transaction t) => t.categoryName),
    setValue: (Transaction instance, dynamic newValue) => instance.fieldCategoryId.value = newValue as int,
  );

  FieldString<Transaction> fieldCurrency = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldCurrency,
    type: FieldType.widget,
    name: SharedDomainStrings.domainString042,
    align: TextAlign.center,
    columnWidth: ColumnWidth.tiny,
    footer: FooterType.count,
    getValueForReading: (Transaction instance) => instance.currency,
    getValueForDisplay: (Transaction instance) => instance.currency,
  );

  /// Date
  /// SQLite 2|Date|datetime|1||0
  FieldDate<Transaction> fieldDateTime = FieldDate<Transaction>(
    labelKey: AppTranslationKeys.fieldDate,
    serializeName: SharedDomainStrings.domainString044,
    getValueForDisplay: (Transaction instance) => instance.fieldDateTime.value,
    getValueForSerialization: (Transaction instance) => dateToSqliteFormat(instance.fieldDateTime.value),
    setValue: (Transaction instance, dynamic newValue) =>
        instance.fieldDateTime.value = attemptToGetDateFromText(newValue as String),
    sort: (Transaction a, Transaction b, bool ascending) => sortByDateTime(a, b, ascending),
  );

  /// FITID
  /// 12|FITID|nchar(40)|0||0
  FieldString<Transaction> fieldFitid = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldFitid,
    serializeName: SharedDomainStrings.domainString051,
    getValueForDisplay: (Transaction instance) => instance.fieldFitid.value,
  );

  /// Flags
  /// 13|Flags|INT|1||0
  FieldInt<Transaction> fieldFlags = FieldInt<Transaction>(
    labelKey: AppTranslationKeys.fieldFlags,
    serializeName: SharedDomainStrings.domainString055,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => instance.fieldFlags.value,
  );

  /// ID
  /// SQLite  0|Id|bigint|0||1
  FieldId<Transaction> fieldId = FieldId<Transaction>(
    getValueForSerialization: (Transaction instance) => instance.uniqueId,
  );

  /// Memo
  /// 7|Memo|nvarchar(255)|0||0
  FieldString<Transaction> fieldMemo = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldMemo,
    serializeName: SharedDomainStrings.domainString086,
    getValueForDisplay: (Transaction instance) => instance.fieldMemo.value,
    setValue: (Transaction instance, dynamic newValue) => instance.fieldMemo.value = newValue as String,
  );

  /// MergeDate
  /// 17|MergeDate|datetime|0||0
  FieldDate<Transaction> fieldMergeDate = FieldDate<Transaction>(
    labelKey: AppTranslationKeys.fieldMergeDate,
    name: 'Merge Date',
    serializeName: SharedDomainStrings.domainString087,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForSerialization: (Transaction instance) => dateToSqliteFormat(instance.fieldMergeDate.value),
  );

  /// Number
  /// 8|Number|nchar(10)|0||0
  FieldString<Transaction> fieldNumber = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldRef,
    name: 'Ref',
    serializeName: SharedDomainStrings.domainString092,
    columnWidth: ColumnWidth.nano,
    getValueForDisplay: (Transaction instance) => instance.fieldNumber.value,
  );

  /// OriginalPayee
  /// before auto-aliasing, helps with future merging.
  /// SQLite 5|OriginalPayee|nvarchar(255)|0||0
  FieldString<Transaction> fieldOriginalPayee = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldOriginalPayee,
    name: 'Original Payee',
    serializeName: SharedDomainStrings.domainString100,
    getValueForDisplay: (Transaction instance) => instance.fieldOriginalPayee.value,
  );

  FieldString<Transaction> fieldPaidOn = FieldString<Transaction>(
    labelKey: AppTranslationKeys.fieldPaidOn,
    type: FieldType.text,
    name: columnIdPaidOn,
    align: TextAlign.right,
    columnWidth: ColumnWidth.tiny,
    footer: FooterType.none,
    getValueForDisplay: (Transaction instance) {
      return instance.fieldPaidOn.value;
    },
  );

  /// Payee Id (displayed as Text name of the Payee)
  /// SQLite 4|Payee|INT|0||0
  FieldInt<Transaction> fieldPayee = FieldInt<Transaction>(
    labelKey: AppTranslationKeys.fieldPayeeOrTransfer,
    name: columnIdPayee,
    serializeName: SharedDomainStrings.domainString105,
    defaultValue: _unsetId,
    type: FieldType.widget,
    footer: FooterType.count,
    align: TextAlign.left,
    columnWidth: ColumnWidth.largest,
    sort: sortOnString<Transaction>((Transaction t) => t.payeeName),
    getValueForDisplay: (Transaction instance) => instance.getPayeeOrTransferCaption(),
    getValueForReading: (Transaction instance) => instance.getPayeeOrTransferCaption(),
    // Matches [sort]: transfers have no payee name, so they file under no letter.
    getJumpBarText: (Transaction instance) => instance.payeeName,
    getValueForSerialization: (Transaction instance) => instance.fieldPayee.value,
    setValue: (Transaction instance, dynamic newValue) {
      final Transaction transaction = instance;
      transaction.stashOriginalPayee();
      if (newValue == _unsetId) {
        // -1 means no payee, this is a Transfer?
        // TODO - implement was solution given that the call back here only has one value use for the Payee ID
      } else {
        // Payee: a transfer becomes a plain transaction, so its counterpart must stop pointing here
        transaction.data.unlinkTransfer(transaction);
        transaction.fieldPayee.value = newValue as int; // Payee Id
      }
    },
  );

  Account? editingTransferAccount;

  /// App-wide data access used by transactions built without one; set together with `DataAbstract.instance`.
  static late TransactionData sharedData;

  /// Data access injected at construction; null means use the app-wide [sharedData].
  final TransactionData? _data;

  /// Data access used to resolve related accounts, categories, payees and transfers.
  TransactionData get data => _data ?? sharedData;

  /// Reconciled Date
  /// 9|ReconciledDate|datetime|0||0
  FieldDate<Transaction> fieldReconciledDate = FieldDate<Transaction>(
    labelKey: AppTranslationKeys.fieldReconciledDate,
    serializeName: SharedDomainStrings.domainString116,
    getValueForDisplay: (Transaction instance) => dateToIso8601OrDefaultString(
      instance.fieldReconciledDate.value,
    ),
    getValueForSerialization: (Transaction instance) => dateToSqliteFormat(instance.fieldReconciledDate.value),
  );

  /// Sales Tax
  /// 15|SalesTax|money|0||0
  FieldMoney<Transaction> fieldSalesTax = FieldMoney<Transaction>(
    labelKey: AppTranslationKeys.fieldSalesTax,
    name: 'Sales Tax',
    serializeName: SharedDomainStrings.domainString121,
    getValueForDisplay: (Transaction instance) => instance.fieldSalesTax.value,
    getValueForSerialization: (Transaction instance) => instance.fieldSalesTax.value.asDouble(),
    sort: sortOnValue<Transaction>((Transaction t) => t.fieldSalesTax.value.asDouble()),
  );

  /// Status N | E | C | R
  /// SQLite 3|Status|INT|0||0
  Field<Transaction, TransactionStatus> fieldStatus = Field<Transaction, TransactionStatus>(
    labelKey: AppTranslationKeys.fieldStatus,
    type: FieldType.widget,
    align: TextAlign.center,
    columnWidth: ColumnWidth.tiny,
    defaultValue: TransactionStatus.none,
    useAsDetailPanels: defaultCallbackValueFalse,
    name: columnIdStatus,
    serializeName: SharedDomainStrings.domainString128,
    getValueForDisplay: (Transaction instance) => transactionStatusToLetter(instance.fieldStatus.value),
    getValueForSerialization: (Transaction instance) => instance.fieldStatus.value.index,
    setValue: (Transaction instance, dynamic newValue) => instance.fieldStatus.value = newValue as TransactionStatus,
    sort: (Transaction a, Transaction b, bool ascending) => sortByString(
      transactionStatusToLetter(a.fieldStatus.value),
      transactionStatusToLetter(b.fieldStatus.value),
      ascending,
    ),
  );

  /// Transfer
  /// 11|Transfer|bigint|0||0
  Field<Transaction, int> fieldTransfer = Field<Transaction, int>(
    labelKey: AppTranslationKeys.fieldTransfer,
    serializeName: SharedDomainStrings.domainString144,
    defaultValue: _unsetId,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => instance.fieldTransfer.value,
  );

  /// Transfer Split
  /// 16|TransferSplit|INT|0||0
  FieldInt<Transaction> fieldTransferSplit = FieldInt<Transaction>(
    labelKey: AppTranslationKeys.fieldTransferSplit,
    serializeName: SharedDomainStrings.domainString145,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForDisplay: (Transaction instance) => instance.fieldTransferSplit.value,
  );

  /// cache instances of related MoneyObjects
  Investment? instanceOfInvestment;

  int possibleMatchingCategoryId = _unsetId;
  List<TransactionSplit> splits = <TransactionSplit>[];

  /// Instances of related MoneyObjects
  Account? _instanceOfAccount;

  // Instance of Transfer
  Transfer? cachedTransfer;

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  String getRepresentation() {
    return accountName;
  }

  @override
  DataObject rollup(List<DataObject> moneyObjectInstances) {
    if (moneyObjectInstances.isEmpty) {
      return Transaction(date: DateTime.now());
    }
    if (moneyObjectInstances.length == _oneInt) {
      return moneyObjectInstances.first;
    }

    MyJson commonJson = moneyObjectInstances.first.getPersistableJSon();

    for (DataObject t in moneyObjectInstances.skip(_oneInt)) {
      commonJson = compareAndGenerateCommonJson(
        commonJson,
        t.getPersistableJSon(),
      );
    }
    return Transaction.fromJSon(commonJson, _zeroDouble);
  }

  @override
  String toString() {
    return '$dateTimeAsString | $accountName | $oneLinePayeeAndDescription | $amountAsString';
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<Transaction> _fieldDefinitionCache = FieldDefinitionCache<Transaction>(
    instanceFactory: () => Transaction(date: DateTime.now()),
    blueprints: <FieldBlueprint<Transaction>>[
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldId),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldDateTime,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldAccountId,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldNumber,
        includeInEntity: false,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldPayee,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldOriginalPayee),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldCategoryId,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldMemo, includeInColumnView: true),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldNumber),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldReconciledDate),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldBudgetBalanceDate),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldTransfer),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldStatus, includeInColumnView: true),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldFitid),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldFlags),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldCurrency, includeInColumnView: true),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldSalesTax),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldTransferSplit),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldMergeDate),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldAmount, includeInColumnView: true),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldAmountAsTextNormalized,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldBalanceNative),
      FieldBlueprint<Transaction>(
        selector: (Transaction tmp) => tmp.fieldBalanceNormalized,
        includeInColumnView: true,
      ),
      FieldBlueprint<Transaction>(selector: (Transaction tmp) => tmp.fieldPaidOn),
    ],
  );

  /// Returns the display account name for this transaction.
  String get accountName => instanceOfAccount?.fieldName.value ?? SharedDomainStrings.domainString006;

  /// Returns the transaction amount formatted using account currency rules.
  String get amountAsString => fieldAmount.value.toString();

  /// Returns the resolved category object for this transaction, if any.
  Category? get category => data.getCategory(this.fieldCategoryId.value);

  /// Returns the resolved category name for this transaction.
  String get categoryName => data.getCategoryNameFromId(this.fieldCategoryId.value);

  /// Changes the category for the given transaction and notifies listeners.
  static void changeCategory(Transaction t, int categoryId) {
    // record the change
    t.stashValueBeforeEditing();

    // Make change
    t.fieldCategoryId.value = categoryId;
    t.possibleMatchingCategoryId = _unsetId;

    // inform of changes
    t.data.notifyMutationChanged(
      mutation: MutationType.changed,
      moneyObject: t,
      recalculateBalances: true,
    );
  }

  /// Returns a new, unsaved copy of this transaction's account, date, payee, category, amount and memo.
  ///
  /// The transfer link is not copied: a duplicate of a transfer is a plain transaction.
  Transaction createDuplicate() {
    final Transaction duplicate = Transaction(
      date: fieldDateTime.value,
      accountId: fieldAccountId.value,
      data: _data,
    );
    duplicate.fieldPayee.value = isTransfer ? _unsetId : fieldPayee.value;
    duplicate.fieldCategoryId.value = fieldCategoryId.value;
    duplicate.fieldAmount.value.setAmount(fieldAmount.value.asDouble());
    duplicate.fieldMemo.value = fieldMemo.value;
    return duplicate;
  }

  /// Returns a detached snapshot of the values the edit dialogs can change, for [restoreEditableValuesFrom].
  Transaction snapshotEditableValues() {
    return Transaction(date: null, accountId: fieldAccountId.value, data: _data)..restoreEditableValuesFrom(this);
  }

  /// Copies the values the edit dialogs can change (date, payee, transfer link, category, memo,
  /// amount, status, original payee) from [snapshot], used to roll back an abandoned edit.
  void restoreEditableValuesFrom(Transaction snapshot) {
    fieldDateTime.value = snapshot.fieldDateTime.value;
    fieldPayee.value = snapshot.fieldPayee.value;
    fieldOriginalPayee.value = snapshot.fieldOriginalPayee.value;
    fieldTransfer.value = snapshot.fieldTransfer.value;
    cachedTransfer = snapshot.cachedTransfer;
    editingTransferAccount = snapshot.editingTransferAccount;
    fieldCategoryId.value = snapshot.fieldCategoryId.value;
    possibleMatchingCategoryId = snapshot.possibleMatchingCategoryId;
    fieldMemo.value = snapshot.fieldMemo.value;
    fieldAmount.value.setAmount(snapshot.fieldAmount.value.asDouble());
    fieldStatus.value = snapshot.fieldStatus.value;
  }

  /// Validates transfer linkage and appends broken links to [dangling].
  void checkTransfers(Set<Transaction> dangling) {
    transactionCheckTransfers(this, dangling);
  }

  /// Returns the transaction currency code derived from the linked account.
  String get currency {
    final String accountCurrency = instanceOfAccount?.fieldCurrency.value ?? '';
    return accountCurrency.isEmpty ? Constants.defaultCurrency : accountCurrency;
  }

  /// Returns the transaction date as a compact display string.
  String get dateTimeAsString => dateToString(fieldDateTime.value);

  /// Returns cached field definitions for entity/detail views.
  static Fields<Transaction> get fields => _fieldDefinitionCache.fields;

  /// Returns cached field definitions for table/column views.
  static Fields<Transaction> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns [nativeValue] converted into normalized/default currency.
  double getNormalizedAmount(double nativeValue) {
    return transactionGetNormalizedAmount(this, nativeValue);
  }

  /// Returns investment metadata for this transaction, creating a default one when missing.
  Investment getOrCreateInvestment() {
    return transactionGetOrCreateInvestment(this);
  }

  /// Returns payee or transfer caption text for UI display.
  String getPayeeOrTransferCaption({bool showAccount = false}) {
    return transactionGetPayeeOrTransferCaption(this, showAccount: showAccount);
  }

  /// Returns cached account instance associated with this transaction.
  Account? get instanceOfAccount {
    /// cache instances of related MoneyObjects
    return _instanceOfAccount ??= data.getAccount(this.fieldAccountId.value);
  }

  /// Sets cached account instance associated with this transaction.
  set instanceOfAccount(Account? value) {
    _instanceOfAccount = value;
  }

  /// Returns cached transfer linkage, resolving it lazily when needed.
  Transfer? get instanceOfTransfer {
    return transactionResolveInstanceOfTransfer(this);
  }

  /// Sets cached transfer linkage for this transaction.
  set instanceOfTransfer(Transfer? value) {
    cachedTransfer = value;
  }

  /// Returns true when the linked account type is asset.
  bool get isAssetAccount => data.isAccountAsset(fieldAccountId.value);

  /// Returns true when category type makes this transaction budget-eligible.
  bool get isCandidateForBudget => this.fieldCategoryId.value != _unsetId && (this.isExpense || this.isIncome);

  /// Returns true when this transaction category is an expense.
  bool get isExpense => data.isCategoryExpense(fieldCategoryId.value);

  /// Returns true when this transaction category is an income.
  bool get isIncome => data.isCategoryIncome(fieldCategoryId.value);

  /// Returns true if this transaction or any split matches a category in [categoriesToMatch].
  bool isMatchingAnyOfTheseCategories(List<int> categoriesToMatch) {
    return transactionIsMatchingAnyOfTheseCategories(this, categoriesToMatch);
  }

  /// Returns true when this transaction has one or more splits.
  bool get isSplit => this.splits.isNotEmpty;

  /// Returns true when this transaction is linked to a transfer.
  bool get isTransfer => fieldTransfer.value != _unsetId;

  /// Returns true when this transaction is paid to or from payee [payeeId].
  ///
  /// Transfers never are: older files store the Transfer category id in their payee column.
  bool isForPayee(int payeeId) => !isTransfer && fieldPayee.value == payeeId;

  /// Returns one-line description combining payee/transfer and category.
  String get oneLinePayeeAndDescription {
    return transactionOneLinePayeeAndDescription(this);
  }

  /// Returns the resolved payee name for this transaction.
  String get payeeName => data.getPayeeName(fieldPayee.value);

  /// Returns related account for transfer transactions.
  Account? get relatedAccount => instanceOfTransfer?.relatedTransaction?.instanceOfAccount;

  /// Sorts by date first, then unique id as deterministic tie-breaker.
  static int sortByDateTime(
    Transaction a,
    Transaction b,
    bool ascending,
  ) {
    return transactionSortByDateTime(a, b, ascending);
  }

  /// Stores current payee/transfer caption into original-payee when empty.
  void stashOriginalPayee() {
    transactionStashOriginalPayee(this);
  }

  /// Gives this uncategorized transaction its payee's category when every categorized transaction
  /// of that payee uses the same one; returns true when it did.
  bool applyCategoryFromPayeeHistory() {
    if (fieldCategoryId.value != _unsetId) {
      return false;
    }
    final int? categoryId = data.getInheritedCategoryIdForPayee(fieldPayee.value);
    if (categoryId == null) {
      return false;
    }
    fieldCategoryId.value = categoryId;
    return true;
  }
}

/// Links two transactions as a transfer pair: each side gets its own [Transfer] whose source is itself
/// and whose related transaction is the other side.
void linkTransfer(Transaction transactionSource, Transaction transactionRelated) {
  transactionLinkTransferPair(transactionSource, transactionRelated);
}
