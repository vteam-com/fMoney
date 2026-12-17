// ignore_for_file: unrelated_type_equality_checks, unnecessary_this
import 'dart:ui' show TextAlign;

import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/id_entity_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/entity_data_operations_interface.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/payee_entity.dart';

const int _zeroInt = 0;
const double _zeroDouble = 0.0;

/*
  SQLite table definition

  0|Transaction|bigint|1||0
  1|Id|INT|1||0
  2|Category|INT|0||0
  3|Payee|INT|0||0
  4|Amount|money|1||0
  5|Transfer|bigint|0||0
  6|Memo|nvarchar(255)|0||0
  7|Flags|INT|0||0
  8|BudgetBalanceDate|datetime|0||0
 */

/// The data access a [TransactionSplit] resolves its payee and category names through.
typedef TransactionSplitData = EntityDataOperations<DataObject, Payee, Category, DataObject, DataObject, DataObject>;

/// Represents transaction split.
class TransactionSplit extends IdEntity<TransactionSplit> {
  /// Private constructor for static fields only
  TransactionSplit._static({
    required int id,
    required int transactionId,
    required int categoryId,
    required int payeeId,
    required double amount,
    required int transferId,
    required String memo,
    required int flags,
    required DateTime? budgetBalanceDate,
  }) {
    this.fieldId.value = id;
    this.fieldTransactionId.value = transactionId;
    this.fieldCategoryId.value = categoryId;
    this.fieldPayeeId.value = payeeId;
    this.fieldAmount.value.setAmount(amount);
    this.fieldTransferId.value = transferId;
    this.fieldMemo.value = memo;
    this.fieldFlags.value = flags;
    this.fieldBudgetBalanceDate.value = budgetBalanceDate;
  }

  /// Creates a split of [data] whose fields all hold their default value.
  TransactionSplit._blank(this.data);

  /// Constructor from a SQLite row
  factory TransactionSplit.fromJson(MyJson row, TransactionSplitData data) =>
      TransactionSplit._blank(data)..loadFieldsFromJson(row);

  /// Constructor
  TransactionSplit({
    // 1
    required int id,
    // 0
    required int transactionId,
    // 2
    required int categoryId,
    // 3
    required int payeeId,
    // 4
    required double amount,
    // 5
    required int transferId,
    // 6
    required String memo,
    // 7
    required int flags,
    // 8
    required DateTime? budgetBalanceDate,
    required this.data,
  }) {
    this.fieldId.value = id;
    this.fieldTransactionId.value = transactionId;
    this.fieldCategoryId.value = categoryId;
    this.fieldPayeeId.value = payeeId;
    this.fieldAmount.value.setAmount(amount);
    this.fieldTransferId.value = transferId;
    this.fieldMemo.value = memo;
    this.fieldFlags.value = flags;
    this.fieldBudgetBalanceDate.value = budgetBalanceDate;
  }

  late TransactionSplitData data;

  // 4
  FieldMoney<TransactionSplit> fieldAmount = FieldMoney<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldAmount,
    serializeName: SharedDomainStrings.domainString017,
    getValueForSerialization: (TransactionSplit instance) => instance.fieldAmount.value.asDouble(),
    setValue: (TransactionSplit instance, dynamic newValue) => instance.fieldAmount.value.setAmount(newValue),
  );

  // 8
  FieldDate<TransactionSplit> fieldBudgetBalanceDate = FieldDate<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldBudgetedDate,
    name: 'Budgeted Date',
    serializeName: SharedDomainStrings.domainString025,
    columnWidth: ColumnWidth.hidden,
  );

  // 2
  FieldInt<TransactionSplit> fieldCategoryId = FieldInt<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldCategory,
    serializeName: SharedDomainStrings.domainString029,
    valueWhenMissing: unsetId,
    type: FieldType.text,
    align: TextAlign.left,
    getValueForDisplay: (TransactionSplit instance) => instance.categoryName,
    getValueForReading: (TransactionSplit instance) => instance.categoryName,
    getValueForSerialization: (TransactionSplit instance) => instance.fieldCategoryId.value,
    setValue: (TransactionSplit instance, dynamic newValue) => instance.fieldCategoryId.value = newValue as int,
  );

  // 7
  FieldInt<TransactionSplit> fieldFlags = FieldInt<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldFlags,
    serializeName: SharedDomainStrings.domainString055,
    columnWidth: ColumnWidth.hidden,
    align: TextAlign.center,
  );

  // 6
  FieldString<TransactionSplit> fieldMemo = FieldString<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldMemo,
    serializeName: SharedDomainStrings.domainString086,
    setValue: (TransactionSplit instance, dynamic newValue) => instance.fieldMemo.value = newValue as String,
  );

  // 3
  FieldInt<TransactionSplit> fieldPayeeId = FieldInt<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldPayee,
    serializeName: SharedDomainStrings.domainString105,
    valueWhenMissing: unsetId,
    type: FieldType.text,
    align: TextAlign.left,
    getValueForDisplay: (TransactionSplit instance) => instance.data.getPayeeName(instance.fieldPayeeId.value),
    getValueForSerialization: (TransactionSplit instance) => instance.fieldPayeeId.value,
  );

  // 0
  FieldInt<TransactionSplit> fieldTransactionId = FieldInt<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldTransaction,
    serializeName: SharedDomainStrings.domainString141,
    valueWhenMissing: unsetId,
    columnWidth: ColumnWidth.hidden,
  );

  // 5
  FieldInt<TransactionSplit> fieldTransferId = FieldInt<TransactionSplit>(
    labelKey: AppTranslationKeys.fieldTransfer,
    serializeName: SharedDomainStrings.domainString144,
    valueWhenMissing: unsetId,
    columnWidth: ColumnWidth.hidden,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  /// Splits are different from the other tables, the primary keys is Transaction+Id
  @override
  String getWhereClause() {
    return '${SharedDomainStrings.domainString160}${fieldTransactionId.value}${SharedDomainStrings.domainString161}$uniqueId';
  }

  /// Returns the category name for this split.
  String get categoryName => data.getCategoryNameFromId(fieldCategoryId.value);

  static final FieldDefinitionCache<TransactionSplit> _fieldDefinitionCache = FieldDefinitionCache<TransactionSplit>(
    instanceFactory: () => TransactionSplit._static(
      id: unsetId,
      transactionId: unsetId,
      categoryId: unsetId,
      payeeId: unsetId,
      amount: _zeroDouble,
      transferId: unsetId,
      memo: '',
      flags: _zeroInt,
      budgetBalanceDate: null,
    ),
    blueprints: <FieldBlueprint<TransactionSplit>>[
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldId),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldTransactionId),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldPayeeId),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldCategoryId),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldMemo),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldAmount),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldTransferId),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldFlags),
      FieldBlueprint<TransactionSplit>(selector: (TransactionSplit tmp) => tmp.fieldBudgetBalanceDate),
    ],
  );

  /// Returns the field definitions for TransactionSplit entities.
  static Fields<TransactionSplit> get fields => _fieldDefinitionCache.fields;
}
