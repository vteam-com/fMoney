import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/*
  SQLite table definition

  0|Id|INT|0||1
  1|Building|INT|1||0
  2|Name|nvarchar(255)|1||0
  3|Renter|nvarchar(255)|0||0
  4|Note|nvarchar(255)|0||0
 */
/// Represents rent unit.
class RentUnit extends DataObject {
  RentUnit();

  factory RentUnit.fromJson(MyJson row) {
    return RentUnit()
      ..fieldId.value = row.getInt(SharedDomainStrings.domainString057, -1)
      ..fieldName.value = row.getString(SharedDomainStrings.domainString088)
      ..fieldBuilding.value = row.getInt(SharedDomainStrings.domainString026, -1)
      ..fieldRenter.value = row.getString(SharedDomainStrings.domainString119)
      ..fieldNote.value = row.getString(SharedDomainStrings.domainString091);
  }

  double balance = 0.00;
  // not persisted field
  int count = 0;

  /// Building Id
  /// 1|Building|INT|1||0
  FieldInt<RentUnit> fieldBuilding = FieldInt<RentUnit>(
    serializeName: SharedDomainStrings.domainString026,
    getValueForSerialization: (RentUnit instance) => instance.fieldBuilding.value,
  );

  /// Id
  /// 0|Id|INT|0||1
  FieldId<RentUnit> fieldId = FieldId<RentUnit>(
    getValueForSerialization: (RentUnit instance) => instance.uniqueId,
  );

  /// 2
  /// 2|Name|nvarchar(255)|1||0
  FieldString<RentUnit> fieldName = FieldString<RentUnit>(
    serializeName: SharedDomainStrings.domainString088,
    getValueForSerialization: (RentUnit instance) => instance.fieldName.value,
  );

  /// 4
  /// 4|Note|nvarchar(255)|0||0
  FieldString<RentUnit> fieldNote = FieldString<RentUnit>(
    serializeName: SharedDomainStrings.domainString091,
    getValueForSerialization: (RentUnit instance) => instance.fieldNote.value,
  );

  /// 3
  /// 3|Renter|nvarchar(255)|0||0
  FieldString<RentUnit> fieldRenter = FieldString<RentUnit>(
    serializeName: SharedDomainStrings.domainString119,
    getValueForSerialization: (RentUnit instance) => instance.fieldRenter.value,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<RentUnit> _fieldDefinitionCache = FieldDefinitionCache<RentUnit>(
    instanceFactory: () => RentUnit.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<RentUnit>>[
      FieldBlueprint<RentUnit>(selector: (RentUnit tmp) => tmp.fieldId),
      FieldBlueprint<RentUnit>(selector: (RentUnit tmp) => tmp.fieldBuilding),
      FieldBlueprint<RentUnit>(selector: (RentUnit tmp) => tmp.fieldName),
      FieldBlueprint<RentUnit>(selector: (RentUnit tmp) => tmp.fieldRenter),
      FieldBlueprint<RentUnit>(selector: (RentUnit tmp) => tmp.fieldNote),
    ],
  );

  /// Returns the field definitions for RentUnit entities.
  static Fields<RentUnit> get fields => _fieldDefinitionCache.fields;
}
