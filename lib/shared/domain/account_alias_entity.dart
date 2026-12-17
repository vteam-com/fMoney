import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/id_entity_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/*

  0    Id         INT            0                    1
  1    Pattern    nvarchar(255)  1                    0
  2    Flags      INT            1                    0
  3    AccountId  nchar(20)      1                    0

 */
/// Represents account alias.
class AccountAlias extends IdEntity<AccountAlias> {
  /// Constructor
  AccountAlias();

  /// Constructor from a SQLite row
  factory AccountAlias.fromJson(MyJson row) => AccountAlias()..loadFieldsFromJson(row);

  FieldString<AccountAlias> fieldAccountId = FieldString<AccountAlias>(
    labelKey: AppTranslationKeys.fieldAccountId,
    serializeName: SharedDomainStrings.domainString013,
  );

  FieldInt<AccountAlias> fieldFlags = FieldInt<AccountAlias>(
    labelKey: AppTranslationKeys.fieldFlags,
    serializeName: SharedDomainStrings.domainString055,
    defaultValue: 0,
  );

  FieldString<AccountAlias> fieldPattern = FieldString<AccountAlias>(
    labelKey: AppTranslationKeys.fieldPattern,
    serializeName: SharedDomainStrings.domainString104,
  );

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  String getRepresentation() {
    return '${fieldPattern.value} ${fieldAccountId.value}';
  }

  static final FieldDefinitionCache<AccountAlias> _fieldDefinitionCache = FieldDefinitionCache<AccountAlias>(
    instanceFactory: AccountAlias.new,
    blueprints: <FieldBlueprint<AccountAlias>>[
      FieldBlueprint<AccountAlias>(selector: (AccountAlias tmp) => tmp.fieldId),
      FieldBlueprint<AccountAlias>(selector: (AccountAlias tmp) => tmp.fieldPattern),
      FieldBlueprint<AccountAlias>(selector: (AccountAlias tmp) => tmp.fieldFlags),
      FieldBlueprint<AccountAlias>(selector: (AccountAlias tmp) => tmp.fieldAccountId),
    ],
  );

  /// Returns the field definitions for AccountAlias entities.
  static Fields<AccountAlias> get fields => _fieldDefinitionCache.fields;
}
