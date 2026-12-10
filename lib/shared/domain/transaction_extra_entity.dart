import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/*
  SQLite table definition
  0    Id           INT       0                    1
  1    Transaction  bigint    1                    0
  2    TaxYear      INT       1                    0
  3    TaxDate      datetime  0                    0
 */

/// Represents transaction extra.
class TransactionExtra extends DataObject {
  /// Constructor
  TransactionExtra({
    // 0
    required int id,
    // 1
    required int transaction,
    // 2
    required int taxYear,
    // 3
    required DateTime? taxDate,
  }) {
    this.fieldId.value = id;
    this.fieldTransaction.value = transaction;
    this.fieldTaxYear.value = taxYear;
    this.fieldTaxDate.value = taxDate;
  }

  factory TransactionExtra.fromJson(MyJson row) {
    final TransactionExtra t = TransactionExtra(
      // id
      id: row.getInt(SharedDomainStrings.domainString057, -1),
      // Transaction Id
      transaction: row.getInt(SharedDomainStrings.domainString141, -1),
      // Tax Year
      taxYear: row.getInt(SharedDomainStrings.domainString136),
      // Tax Date
      taxDate: row.getDate(SharedDomainStrings.domainString133),
    );

    return t;
  }

  /// ID
  /// SQLite  0|Id|bigint|0||1
  FieldId<TransactionExtra> fieldId = FieldId<TransactionExtra>(
    getValueForSerialization: (TransactionExtra instance) => instance.uniqueId,
  );

  // 4
  FieldDate<TransactionExtra> fieldTaxDate = FieldDate<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTaxDate,
    serializeName: SharedDomainStrings.domainString133,
    // Text, like the other ISO dates, so SQL statements quote it; null stays NULL.
    getValueForSerialization: (TransactionExtra instance) => dateToSqliteFormat(instance.fieldTaxDate.value),
  );

  // 2
  FieldInt<TransactionExtra> fieldTaxYear = FieldInt<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTaxYear,
    serializeName: SharedDomainStrings.domainString136,
    getValueForSerialization: (TransactionExtra instance) => instance.fieldTaxYear.value,
  );

  // 1
  FieldInt<TransactionExtra> fieldTransaction = FieldInt<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTransaction,
    serializeName: SharedDomainStrings.domainString141,
    getValueForSerialization: (TransactionExtra instance) => instance.fieldTransaction.value,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<TransactionExtra> _fieldDefinitionCache = FieldDefinitionCache<TransactionExtra>(
    instanceFactory: () => TransactionExtra.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<TransactionExtra>>[
      FieldBlueprint<TransactionExtra>(selector: (TransactionExtra tmp) => tmp.fieldId),
      FieldBlueprint<TransactionExtra>(selector: (TransactionExtra tmp) => tmp.fieldTaxDate),
      FieldBlueprint<TransactionExtra>(selector: (TransactionExtra tmp) => tmp.fieldTaxYear),
      FieldBlueprint<TransactionExtra>(selector: (TransactionExtra tmp) => tmp.fieldTransaction),
    ],
  );

  /// Returns the field definitions for TransactionExtra entities.
  static Fields<TransactionExtra> get fields => _fieldDefinitionCache.fields;
}
