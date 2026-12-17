import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/id_entity_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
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
class TransactionExtra extends IdEntity<TransactionExtra> {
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

  /// Creates a transaction extra whose fields all hold their default value.
  TransactionExtra._blank();

  /// Constructor from a SQLite row
  factory TransactionExtra.fromJson(MyJson row) => TransactionExtra._blank()..loadFieldsFromJson(row);

  // 4
  FieldDate<TransactionExtra> fieldTaxDate = FieldDate<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTaxDate,
    serializeName: SharedDomainStrings.domainString133,
    // Text, like the other ISO dates, so SQL statements quote it; null stays NULL.
  );

  // 2
  FieldInt<TransactionExtra> fieldTaxYear = FieldInt<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTaxYear,
    serializeName: SharedDomainStrings.domainString136,
  );

  // 1
  FieldInt<TransactionExtra> fieldTransaction = FieldInt<TransactionExtra>(
    labelKey: AppTranslationKeys.fieldTransaction,
    serializeName: SharedDomainStrings.domainString141,
    valueWhenMissing: unsetId,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  static final FieldDefinitionCache<TransactionExtra> _fieldDefinitionCache = FieldDefinitionCache<TransactionExtra>(
    instanceFactory: TransactionExtra._blank,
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
