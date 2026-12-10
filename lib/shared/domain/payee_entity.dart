import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

const int _singleCategoryCount = 1;
const int _doubleCategoryCount = 2;

/*
  SQLite table definition

  0|Id|INT|0||1
  1|Name|nvarchar(255)|1||0
 */
/// Represents payee.
class Payee extends DataObject {
  Payee();

  factory Payee.fromJson(MyJson _ /* json */) {
    return Payee();
  }

  Set<String> categories = <String>{};
  FieldString<Payee> fieldCategoriesAsText = FieldString<Payee>(
    labelKey: AppTranslationKeys.fieldCategories,
    name: SharedDomainStrings.domainString028,
    getValueForDisplay: (Payee instance) => instance.getCategoriesAsString(),
  );

  FieldInt<Payee> fieldCount = FieldInt<Payee>(
    labelKey: AppTranslationKeys.fieldTransactions,
    name: SharedDomainStrings.domainString143,
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Payee instance) => instance.fieldCount.value,
  );

  // 0 - ID
  FieldId<Payee> fieldId = FieldId<Payee>(
    getValueForSerialization: (Payee instance) => instance.uniqueId,
  );

  // 1
  FieldString<Payee> fieldName = FieldString<Payee>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    getValueForDisplay: (Payee instance) => instance.fieldName.value,
    setValue: (Payee instance, dynamic value) => instance.fieldName.value = value as String,
  );

  FieldMoney<Payee> fieldSum = FieldMoney<Payee>(
    labelKey: AppTranslationKeys.fieldSum,
    name: 'Sum',
    getValueForDisplay: (Payee instance) => instance.fieldSum.value,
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

  static final FieldDefinitionCache<Payee> _fieldDefinitionCache = FieldDefinitionCache<Payee>(
    instanceFactory: () => Payee.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Payee>>[
      FieldBlueprint<Payee>(selector: (Payee tmp) => tmp.fieldId),
      FieldBlueprint<Payee>(selector: (Payee tmp) => tmp.fieldName, includeInColumnView: true),
      FieldBlueprint<Payee>(
        selector: (Payee tmp) => tmp.fieldCategoriesAsText,
        includeInColumnView: true,
      ),
      FieldBlueprint<Payee>(selector: (Payee tmp) => tmp.fieldCount, includeInColumnView: true),
      FieldBlueprint<Payee>(selector: (Payee tmp) => tmp.fieldSum, includeInColumnView: true),
    ],
  );

  /// Returns the field definitions for Payee entities.
  static Fields<Payee> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for Payee column view.
  static Fields<Payee> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns a string representation of the categories associated with the payee.
  /// If there are no categories, an empty string is returned.
  /// If there is one category, that category is returned.
  /// If there are two categories, they are joined with a semicolon and space.
  /// If there are more than two categories, the number of categories is returned as a string.
  String getCategoriesAsString() {
    if (categories.isEmpty) {
      return '';
    }

    if (categories.length == _singleCategoryCount) {
      return categories.first;
    }
    if (categories.length == _doubleCategoryCount) {
      return categories.join('; ');
    }
    return AppL10n.tr(
      AppTranslationKeys.categoriesCount,
      params: <String, String>{'count': getIntAsText(categories.length)},
    );
  }

  /// Returns the name of the [Payee] object, or an empty string if the [Payee] is null.
  static String getName(Payee? payee) {
    return payee == null ? '' : payee.fieldName.value;
  }
}
