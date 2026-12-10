// import 'package:money/data/collections/data.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';
import 'package:money/shared/domain/security_operations_interface.dart';

/*
  cid  name         type      notnull  dflt_value  pk
  ---  -----------  --------  -------  ----------  --
  0    Id           bigint    0                    1
  1    Date         datetime  1                    0
  2    Security     INT       1                    0
  3    Numerator    money     1                    0
  4    Denominator  money     1                    0
 */

/// Represents stock split.
class StockSplit extends DataObject {
  /// Private constructor for static fields only
  StockSplit._static({
    required DateTime? date,
    required int security,
    required int numerator,
    required int denominator,
  }) : data = null {
    this.fieldDate.value = date;
    this.fieldSecurity.value = security;
    this.fieldNumerator.value = numerator;
    this.fieldDenominator.value = denominator;
  }

  /// Constructor from a SQLite row
  factory StockSplit.fromJson(MyJson row, SecurityOperations<DataObject> data) {
    return StockSplit(
      date: row.getDate(SharedDomainStrings.domainString044),
      security: row.getInt(SharedDomainStrings.domainString125),
      numerator: row.getInt(SharedDomainStrings.domainString093),
      denominator: row.getInt(SharedDomainStrings.domainString045),
      data: data,
    )..fieldId.value = row.getInt(SharedDomainStrings.domainString057, -1);
  }
  StockSplit({
    required DateTime? date,
    required int security,
    required int numerator,
    required int denominator,
    required this.data,
  }) {
    this.fieldDate.value = date;
    this.fieldSecurity.value = security;
    this.fieldNumerator.value = numerator;
    this.fieldDenominator.value = denominator;
  }

  final SecurityOperations<DataObject>? data;

  FieldDate<StockSplit> fieldDate = FieldDate<StockSplit>(
    labelKey: AppTranslationKeys.fieldDate,
    serializeName: SharedDomainStrings.domainString044,
    getValueForDisplay: (StockSplit instance) => instance.fieldDate.value,
    getValueForSerialization: (StockSplit instance) => dateToSqliteFormat(instance.fieldDate.value),
  );

  FieldInt<StockSplit> fieldDenominator = FieldInt<StockSplit>(
    labelKey: AppTranslationKeys.fieldDenominator,
    serializeName: SharedDomainStrings.domainString045,
    getValueForDisplay: (StockSplit instance) => instance.fieldDenominator.value,
  );

  FieldId<StockSplit> fieldId = FieldId<StockSplit>(
    getValueForDisplay: (StockSplit instance) => instance.uniqueId,
    getValueForSerialization: (StockSplit instance) => instance.uniqueId,
  );

  FieldInt<StockSplit> fieldNumerator = FieldInt<StockSplit>(
    labelKey: AppTranslationKeys.fieldNumerator,
    serializeName: SharedDomainStrings.domainString093,
    getValueForDisplay: (StockSplit instance) => instance.fieldNumerator.value,
  );

  FieldInt<StockSplit> fieldSecurity = FieldInt<StockSplit>(
    labelKey: AppTranslationKeys.fieldSecurity,
    serializeName: SharedDomainStrings.domainString125,
    getValueForDisplay: (StockSplit instance) => instance.fieldSecurity.value,
  );

  // Fields for this instance
  /// Returns field definitions for this instance.
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  /// Returns a short string representation used by generic data views.
  @override
  String getRepresentation() {
    return data?.getSecuritySymbolFromId(fieldSecurity.value) ?? SharedDomainStrings.domainString150;
  }

  /// Returns a debug-friendly string describing this stock split.
  @override
  String toString() {
    return '${fieldDate.value}|${fieldSecurity.value}|${fieldNumerator.value} for ${fieldDenominator.value}';
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<StockSplit> _fieldDefinitionCache = FieldDefinitionCache<StockSplit>(
    instanceFactory: () => StockSplit._static(date: null, security: -1, numerator: 1, denominator: 1),
    blueprints: <FieldBlueprint<StockSplit>>[
      FieldBlueprint<StockSplit>(selector: (StockSplit tmp) => tmp.fieldId),
      FieldBlueprint<StockSplit>(selector: (StockSplit tmp) => tmp.fieldDate),
      FieldBlueprint<StockSplit>(selector: (StockSplit tmp) => tmp.fieldSecurity),
      FieldBlueprint<StockSplit>(selector: (StockSplit tmp) => tmp.fieldNumerator),
      FieldBlueprint<StockSplit>(selector: (StockSplit tmp) => tmp.fieldDenominator),
    ],
  );

  /// Returns the field definitions for StockSplit entities.
  static Fields<StockSplit> get fields => _fieldDefinitionCache.fields;
}
