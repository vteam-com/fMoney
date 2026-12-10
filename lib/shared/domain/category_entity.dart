// Imports
import 'dart:ui' show Color, TextAlign;

import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart' show getColorFromString;
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/models/pairs_model.dart';
import 'package:money/shared/domain/entity_data_operations_interface.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

const int _unsetId = -1;
const int _zeroInt = 0;
const int _levelStep = 1;
const double _zeroDouble = 0.0;
const Color _transparent = Color(0x00000000);

/// The data access a [Category] and the entities that only need category lookups resolve through:
/// typed for categories, every other entity left as [DataObject].
typedef CategoryData = EntityDataOperations<DataObject, DataObject, Category, DataObject, DataObject, DataObject>;

/// Represents category.
class Category extends DataObject {
  factory Category.fromJson(MyJson row, [CategoryData? data]) {
    return Category(
      id: row.getInt(SharedDomainStrings.domainString057, _unsetId),
      parentId: row.getInt(SharedDomainStrings.domainString102, _unsetId),
      name: row.getString(SharedDomainStrings.domainString088),
      description: row.getString(SharedDomainStrings.domainString046),
      color: row.getString(SharedDomainStrings.domainString038).trim(),
      type: CategoryTypeExtension.fromInt(row.getInt(SharedDomainStrings.domainString146)),
      budget: row.getDouble(SharedDomainStrings.domainString024),
      budgetBalance: row.getDouble(SharedDomainStrings.domainString019),
      frequency: row.getInt(SharedDomainStrings.domainString056),
      taxRefNum: row.getInt(SharedDomainStrings.domainString135),
      data: data,
    );
  }
  Category({
    required int id,
    required String name,
    required CategoryType type,
    int parentId = _unsetId,
    String description = '',
    String color = '',
    double budget = _zeroDouble,
    double budgetBalance = _zeroDouble,
    int frequency = _zeroInt,
    int taxRefNum = _zeroInt,
    this.data,
  }) {
    this.fieldId.value = id;
    this.fieldParentId.value = parentId;
    this.fieldName.value = name;
    this.fieldDescription.value = description;
    this.fieldColor.value = color;
    this.fieldType.value = type;
    this.fieldBudget.value.setAmount(budget);
    this.fieldBudgetBalance.value.setAmount(budgetBalance);
    this.fieldFrequency.value = frequency;
    this.fieldTaxRefNum.value = taxRefNum;
  }

  final CategoryData? data;

  /// Budget
  /// 6|Budget|money|0||0
  FieldMoney<Category> fieldBudget = FieldMoney<Category>(
    labelKey: AppTranslationKeys.fieldBudget,
    serializeName: SharedDomainStrings.domainString024,
    getValueForDisplay: (Category instance) => instance.fieldBudget.value,
    getValueForSerialization: (Category instance) => instance.fieldBudget.value.asDouble(),
    setValue: (Category instance, dynamic value) {
      instance.fieldBudget.value.setAmount(value);
    },
  );

  /// Budget Balance
  /// 7|Balance|money|0||0
  FieldMoney<Category> fieldBudgetBalance = FieldMoney<Category>(
    labelKey: AppTranslationKeys.fieldBudgetBalance,
    name: 'BudgetBalance',
    serializeName: SharedDomainStrings.domainString019,
    getValueForDisplay: (Category instance) => instance.fieldBudgetBalance.value,
    getValueForSerialization: (Category instance) => instance.fieldBudgetBalance.value.asDouble(),
  );

  /// Color
  /// 5|Color|nchar(10)|0||0
  Field<Category, String> fieldColor = Field<Category, String>(
    labelKey: AppTranslationKeys.fieldColor,
    serializeName: SharedDomainStrings.domainString038,
    type: FieldType.widget,
    align: TextAlign.center,
    columnWidth: ColumnWidth.nano,
    defaultValue: '',
    getValueForDisplay: (Category instance) => instance.fieldColor.value,
    getValueForSerialization: (Category instance) => instance.fieldColor.value,
    setValue: (Category instance, dynamic value) {
      instance.fieldColor.value = value as String;
    },
    sort: sortOnValue<Category>((Category c) => c.getColorOrAncestorsColor().computeLuminance()),
  );

  /// Description
  /// 3|Description|nvarchar(255)|0||0
  FieldString<Category> fieldDescription = FieldString<Category>(
    labelKey: AppTranslationKeys.fieldDescription,
    columnWidth: ColumnWidth.large,
    serializeName: SharedDomainStrings.domainString046,
    getValueForDisplay: (Category instance) => instance.fieldDescription.value,
    setValue: (Category instance, dynamic value) => instance.fieldDescription.value = value as String,
  );

  /// 8|Frequency|INT|0||0
  FieldInt<Category> fieldFrequency = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldFrequency,
    serializeName: SharedDomainStrings.domainString056,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForSerialization: (Category instance) => instance.fieldFrequency.value,
  );

  /// Id
  /// 0|Id|INT|0||1
  FieldId<Category> fieldId = FieldId<Category>(
    getValueForSerialization: (Category instance) => instance.uniqueId,
  );

  //-----------------------------------
  // These properties are not persisted

  /// Level
  FieldInt<Category> fieldLevel = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldLevel,
    align: TextAlign.center,
    name: 'Level',
    columnWidth: ColumnWidth.nano,
    type: FieldType.text,
    footer: FooterType.count,
    getValueForDisplay: (Category instance) =>
        (countOccurrences(instance.fieldName.value, ':') + _levelStep).toString(),
  );

  /// Name
  /// 2|Name|nvarchar(80)|1||0
  FieldString<Category> fieldName = FieldString<Category>(
    labelKey: AppTranslationKeys.fieldName,
    columnWidth: ColumnWidth.largest,
    serializeName: SharedDomainStrings.domainString088,
    type: FieldType.widget,
    getValueForDisplay: (Category instance) => instance.fieldName.value,
    getValueForSerialization: (Category instance) => instance.fieldName.value,
    setValue: (Category instance, dynamic value) => instance.fieldName.value = value as String,
    sort: sortOnString<Category>((Category c) => c.fieldName.value),
  );

  /// 1|ParentId|INT|0||0
  FieldInt<Category> fieldParentId = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldParentId,
    serializeName: SharedDomainStrings.domainString102,
    getValueForDisplay: (Category instance) => instance.fieldParentId.value,
  );

  /// Running Balance
  FieldMoney<Category> fieldSum = FieldMoney<Category>(
    labelKey: AppTranslationKeys.fieldSum,
    name: 'Sum',
    getValueForDisplay: (Category instance) => instance.fieldSum.value,
  );

  /// Running Balance
  FieldMoney<Category> fieldSumRollup = FieldMoney<Category>(
    labelKey: AppTranslationKeys.fieldSumRollup,
    name: 'Sum~',
    getValueForDisplay: (Category instance) => instance.fieldSumRollup.value,
  );

  /// 9|TaxRefNum|INT|0||0
  FieldInt<Category> fieldTaxRefNum = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldTaxRefNum,
    serializeName: SharedDomainStrings.domainString135,
    useAsDetailPanels: defaultCallbackValueFalse,
    getValueForSerialization: (Category instance) => instance.fieldTaxRefNum.value,
  );

  /// Count
  FieldInt<Category> fieldTransactionCount = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldTransactionCount,
    name: '#T',
    columnWidth: ColumnWidth.tiny,
    getValueForDisplay: (Category instance) => instance.fieldTransactionCount.value,
  );

  /// Count
  FieldInt<Category> fieldTransactionCountRollup = FieldInt<Category>(
    labelKey: AppTranslationKeys.fieldTransactionCountRollup,
    name: '#T~',
    columnWidth: ColumnWidth.tiny,
    getValueForDisplay: (Category instance) => instance.fieldTransactionCountRollup.value,
  );

  /// Type
  /// 4|Type|INT|1||0
  Field<Category, CategoryType> fieldType = Field<Category, CategoryType>(
    labelKey: AppTranslationKeys.fieldType,
    type: FieldType.text,
    align: TextAlign.center,
    serializeName: SharedDomainStrings.domainString146,
    defaultValue: CategoryType.none,
    footer: FooterType.count,
    getValueForDisplay: (Category instance) => instance.getTypeAsText(),
    getValueForSerialization: (Category instance) => instance.fieldType.value.index,
    setValue: (Category instance, dynamic value) {
      instance.fieldType.value = CategoryTypeExtension.fromInt(value as int);
    },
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

  static final FieldDefinitionCache<Category> _fieldDefinitionCache = FieldDefinitionCache<Category>(
    instanceFactory: () => Category.fromJson(<String, dynamic>{}),
    blueprints: <FieldBlueprint<Category>>[
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldId),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldParentId),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldLevel, includeInColumnView: true),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldColor, includeInColumnView: true),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldName, includeInColumnView: true),
      FieldBlueprint<Category>(
        selector: (Category tmp) => tmp.fieldDescription,
        includeInColumnView: true,
      ),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldType, includeInColumnView: true),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldBudget, includeInColumnView: true),
      FieldBlueprint<Category>(
        selector: (Category tmp) => tmp.fieldBudgetBalance,
        includeInColumnView: true,
      ),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldFrequency),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldTaxRefNum),
      FieldBlueprint<Category>(
        selector: (Category tmp) => tmp.fieldTransactionCount,
        includeInColumnView: true,
      ),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldSum, includeInColumnView: true),
      FieldBlueprint<Category>(
        selector: (Category tmp) => tmp.fieldTransactionCountRollup,
        includeInColumnView: true,
      ),
      FieldBlueprint<Category>(selector: (Category tmp) => tmp.fieldSumRollup, includeInColumnView: true),
    ],
  );

  /// Returns the field definitions for Category entities.
  static Fields<Category> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for Category column view.
  static Fields<Category> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Returns the color of this category or of its nearest colored ancestor, with [level] plus
  /// the number of steps up to that category; transparent and level 0 when none has a color.
  Pair<Color, int> getColorAndLevel(int level) {
    final List<Category> lineage = <Category>[this, ...?data?.getCategoryAncestors(this)];
    for (int step = _zeroInt; step < lineage.length; step++) {
      final String color = lineage[step].fieldColor.value;
      if (color.isNotEmpty) {
        return Pair<Color, int>(getColorFromString(color), level + step);
      }
    }

    // reach the top
    return Pair<Color, int>(_transparent, _zeroInt);
  }

  /// Returns this category's color or inherits from ancestors.
  Color getColorOrAncestorsColor() {
    final Pair<Color, int> pair = getColorAndLevel(_zeroInt);
    return pair.first;
  }

  /// Appends the live categories below this one to [list], each parent before its children.
  void getDescendants(List<Category> list) {
    final CategoryData? data = this.data;
    if (data == null) {
      return;
    }
    // the tree ids start with this category's own id
    list.addAll(data.getCategoryTreeIds(uniqueId).skip(1).map(data.getCategory).whereType<Category>());
  }

  /// Returns the category name; empty string if null.
  static String getName(Category? instance) {
    return instance == null ? '' : instance.fieldName.value;
  }

  /// Returns the category type as a display string.
  String getTypeAsText() {
    return fieldType.value.asString();
  }

  /// True if this category is an expense type.
  bool get isExpense => fieldType.value == CategoryType.expense || fieldType.value == CategoryType.recurringExpense;

  /// True if this category is an income type.
  bool get isIncome => fieldType.value == CategoryType.income || fieldType.value == CategoryType.investment;

  /// True if this category is a recurring expense.
  bool get isRecurring => fieldType.value == CategoryType.recurringExpense;

  ///
  /// The last part of the full name of the Category without the ancestor names
  ///
  String get leafName {
    return name.split(':').last;
  }

  ///
  /// The full name of the Category
  ///
  String get name {
    return fieldName.value;
  }

  /// Returns the parent category, if any.
  Category? get parentCategory {
    return data?.getCategory(this.fieldParentId.value);
  }

  /// Updates the name based on the parent category by appending the leaf name of the category to its current name.
  /// If the parent category is not null, it extracts the leaf name from the current name, and then rebuilds the new full name
  /// by combining the parent's full name with the leaf name.
  void updateNameBaseOnParent() {
    if (parentCategory == null) {
      // No update needed since there is not parent for this category
    } else {
      // rebuild the new full name parent full name + this leaf name
      stashValueBeforeEditing();
      fieldName.value = '${parentCategory!.fieldName.value}:$leafName';
      data!.notifyMutationChanged(
        mutation: MutationType.changed,
        moneyObject: this,
        recalculateBalances: false,
      );
    }
  }
}
