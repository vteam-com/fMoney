import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/*
  cid  name         type          notnull  default  pk
  ---  -----------  ------------  -------  -------  --
  0    Id           INT           0                 1 
  1    Symbol       nchar(20)     1                 0 
  2    Name         nvarchar(80)  1                 0 
  3    Ratio        money         0                 0 
  4    LastRatio    money         0                 0 
  5    CultureCode  nvarchar(80)  0                 0 
 */
/// Represents currency.
class Currency extends DataObject {
  Currency({
    required int id, // 0
    required String symbol, // 1
    required String name, // 2
    required double ratio, // 3
    required String cultureCode, // 4
    required double lastRatio, // 5
  }) {
    this.fieldId.value = id;
    this.fieldName.value = name;
    this.fieldSymbol.value = symbol;
    this.fieldRatio.value = ratio;
    this.fieldCultureCode.value = cultureCode;
    this.fieldLastRatio.value = lastRatio;
  }

  /// Constructor from a SQLite row
  factory Currency.fromJson(MyJson row) {
    return Currency(
      // 0
      id: row.getInt(SharedDomainStrings.domainString057, -1),
      // 1
      symbol: row.getString(SharedDomainStrings.domainString131),
      // 2
      name: row.getString(SharedDomainStrings.domainString088),
      // 3
      ratio: row.getDouble(SharedDomainStrings.domainString113),
      // 4
      lastRatio: row.getDouble(SharedDomainStrings.domainString080),
      // 5
      cultureCode: row.getString(SharedDomainStrings.domainString040),
    );
  }

  /// 5
  /// 5    CultureCode  nvarchar(80)
  FieldString<Currency> fieldCultureCode = FieldString<Currency>(
    labelKey: AppTranslationKeys.fieldCultureCode,
    name: 'Culture Code',
    serializeName: SharedDomainStrings.domainString040,
    getValueForDisplay: (Currency instance) => instance.fieldCultureCode.value,
  );

  // 0
  FieldId<Currency> fieldId = FieldId<Currency>(
    getValueForSerialization: (Currency instance) => instance.uniqueId,
  );

  // 4
  FieldDouble<Currency> fieldLastRatio = FieldDouble<Currency>(
    labelKey: AppTranslationKeys.fieldLastRatio,
    serializeName: SharedDomainStrings.domainString080,
    getValueForDisplay: (Currency instance) => instance.fieldLastRatio.value,
  );

  /// 2
  /// 2    name       nchar(20)
  FieldString<Currency> fieldName = FieldString<Currency>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    getValueForDisplay: (Currency instance) => instance.fieldName.value,
  );

  /// 3    Ratio        money
  FieldDouble<Currency> fieldRatio = FieldDouble<Currency>(
    labelKey: AppTranslationKeys.fieldRatio,
    serializeName: SharedDomainStrings.domainString113,
    getValueForDisplay: (Currency instance) => instance.fieldRatio.value,
  );

  /// 1    Symbol       nchar(20)
  FieldString<Currency> fieldSymbol = FieldString<Currency>(
    labelKey: AppTranslationKeys.fieldSymbol,
    serializeName: SharedDomainStrings.domainString131,
    getValueForDisplay: (Currency instance) => instance.fieldSymbol.value,
  );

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

  static final FieldDefinitionCache<Currency> _fieldDefinitionCache = FieldDefinitionCache<Currency>(
    instanceFactory: () => Currency.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Currency>>[
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldId),
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldSymbol),
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldName),
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldRatio),
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldLastRatio),
      FieldBlueprint<Currency>(selector: (Currency tmp) => tmp.fieldCultureCode),
    ],
  );

  /// Returns the field definitions for Currency entities.
  static Fields<Currency> get fields => _fieldDefinitionCache.fields;
}
