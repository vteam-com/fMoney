// ignore_for_file: unnecessary_this
import 'dart:ui' show TextAlign;

import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/field_definition_cache_helper.dart';

/// Represents event.
class Event extends DataObject {
  /// Private constructor for static fields only
  Event._static({
    required int id,
    required String name,
    int categoryId = -1,
    required DateTime? dateBegin,
    required DateTime? dateEnd,
    required String people,
    required String memo,
  }) : data = null {
    this.fieldId.value = id;
    this.fieldName.value = name;
    this.fieldCategoryId.value = categoryId;
    this.fieldDateBegin.value = dateBegin;
    this.fieldDateEnd.value = dateEnd;
    this.fieldPeople.value = people;
    this.fieldMemo.value = memo;
  }

  Event({
    required int id,
    required String name,
    int categoryId = -1,
    required DateTime? dateBegin,
    required DateTime? dateEnd,
    required String people,
    required String memo,
    required this.data,
  }) {
    this.fieldId.value = id;
    this.fieldName.value = name;
    this.fieldCategoryId.value = categoryId;
    this.fieldDateBegin.value = dateBegin;
    this.fieldDateEnd.value = dateEnd;
    this.fieldPeople.value = people;
    this.fieldMemo.value = memo;
  }

  /// Constructor from a SQLite row
  factory Event.fromJson(MyJson row, CategoryData data) {
    return Event(
      id: row.getInt(SharedDomainStrings.domainString057, -1),
      name: row.getString(SharedDomainStrings.domainString088),
      categoryId: row.getInt(SharedDomainStrings.domainString029, -1),
      dateBegin: row.getDate(SharedDomainStrings.domainString021),
      dateEnd: row.getDate(SharedDomainStrings.domainString047),
      people: row.getString(SharedDomainStrings.domainString107),
      memo: row.getString(SharedDomainStrings.domainString086),
      data: data,
    );
  }

  /// Category Id
  FieldInt<Event> fieldCategoryId = FieldInt<Event>(
    labelKey: AppTranslationKeys.fieldCategory,
    type: FieldType.widget,
    align: TextAlign.left,
    footer: FooterType.count,
    serializeName: SharedDomainStrings.domainString029,
    defaultValue: -1,
    getValueForDisplay: (Event instance) => instance.categoryName,

    sort: sortOnString<Event>((Event e) => e.categoryName),

    getValueForReading: (Event instance) => instance.categoryName,
    getValueForSerialization: (Event instance) => instance.fieldCategoryId.value,
    setValue: (Event instance, dynamic newValue) => instance.fieldCategoryId.value = newValue as int,
  );

  /// Date Begin
  FieldDate<Event> fieldDateBegin = _createDateField(
    SharedDomainStrings.domainString022,
    SharedDomainStrings.domainString021,
    AppTranslationKeys.fieldBegins,
    (Event event) => event.fieldDateBegin,
  );

  /// Date End
  FieldDate<Event> fieldDateEnd = _createDateField(
    SharedDomainStrings.domainString048,
    SharedDomainStrings.domainString047,
    AppTranslationKeys.fieldEnds,
    (Event event) => event.fieldDateEnd,
  );

  FieldString<Event> fieldDuration = FieldString<Event>(
    labelKey: AppTranslationKeys.fieldDuration,
    name: 'Duration',
    align: TextAlign.center,
    columnWidth: ColumnWidth.small,
    getValueForDisplay: (Event instance) => instance.durationAsString,
    sort: sortOnValue<Event>((Event e) => e.durationInDays),
  );

  /// ID
  FieldId<Event> fieldId = FieldId<Event>(
    getValueForSerialization: (Event instance) => instance.uniqueId,
  );

  /// Memo
  FieldString<Event> fieldMemo = FieldString<Event>(
    labelKey: AppTranslationKeys.fieldMemo,
    serializeName: SharedDomainStrings.domainString086,
    columnWidth: ColumnWidth.large,
    getValueForDisplay: (Event instance) => instance.fieldMemo.value,
  );

  /// Name
  FieldString<Event> fieldName = FieldString<Event>(
    labelKey: AppTranslationKeys.fieldName,
    serializeName: SharedDomainStrings.domainString088,
    type: FieldType.widget,
    getValueForDisplay: (Event instance) => instance.eventName,
    getValueForSerialization: (Event instance) => instance.fieldName.value,
    setValue: (Event instance, dynamic value) => instance.fieldName.value = value as String,
    sort: sortOnString<Event>((Event e) => e.fieldName.value),
  );

  /// People
  FieldString<Event> fieldPeople = FieldString<Event>(
    labelKey: AppTranslationKeys.fieldPeople,
    serializeName: SharedDomainStrings.domainString107,
    getValueForDisplay: (Event instance) => instance.fieldPeople.value,
  );

  int possibleMatchingCategoryId = -1;

  final CategoryData? data;

  // Fields for this instance
  @override
  FieldDefinitions get fieldDefinitions => fields.definitions;

  @override
  String getRepresentation() {
    return eventName;
  }

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;

  static final FieldDefinitionCache<Event> _fieldDefinitionCache = FieldDefinitionCache<Event>(
    instanceFactory: _createStaticFieldInstance,
    blueprints: <FieldBlueprint<Event>>[
      FieldBlueprint<Event>(selector: (Event tmpInstance) => tmpInstance.fieldId),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldName,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldCategoryId,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldDateBegin,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldDateEnd,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldDuration,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldPeople,
        includeInColumnView: true,
      ),
      FieldBlueprint<Event>(
        selector: (Event tmpInstance) => tmpInstance.fieldMemo,
        includeInColumnView: true,
      ),
    ],
  );

  /// Returns the category name for this event.
  String get categoryName => data!.getCategoryNameFromId(this.fieldCategoryId.value);

  /// Updates the category for an event and notifies listeners.
  static void changeCategory(Event item, int categoryId) {
    // record the change
    item.stashValueBeforeEditing();

    // Make change
    item.fieldCategoryId.value = categoryId;
    item.possibleMatchingCategoryId = -1;

    // inform of changes
    item.data!.notifyMutationChanged(
      mutation: MutationType.changed,
      moneyObject: item,
      recalculateBalances: true,
    );
  }

  /// Returns the event duration as a [DateRange].
  DateRange get durationInDateRange => DateRange(
    min: fieldDateBegin.value,
    max: fieldDateEnd.value ?? DateTime.now(),
  );

  /// Returns the event duration in days.
  int get durationInDays => durationInDateRange.durationInDays;

  /// Returns the event duration as a display string.
  String get durationAsString => durationInDateRange.toStringDuration();

  /// Returns the event name or a generated fallback.
  String get eventName => fieldName.value.isEmpty ? '${SharedDomainStrings.domainString050}$uniqueId' : fieldName.value;

  /// Creates a lightweight static [Event] used only for field definition wiring.
  static Event _createStaticFieldInstance() {
    return Event._static(
      id: -1,
      name: '',
      dateBegin: null,
      dateEnd: null,
      people: '',
      memo: '',
    );
  }

  /// Returns the field definitions for Event entities.
  static Fields<Event> get fields => _fieldDefinitionCache.fields;

  /// Returns the field definitions for Event column view.
  static Fields<Event> get fieldsForColumnView => _fieldDefinitionCache.fieldsForColumnView;

  /// Creates a date field definition with picker/editor and serialization behavior, labelled by [labelKey].
  static FieldDate<Event> _createDateField(
    String name,
    String serializeName,
    String labelKey,
    FieldDate<Event> Function(Event) getField,
  ) {
    return FieldDate<Event>(
      name: name,
      labelKey: labelKey,
      serializeName: serializeName,
      columnWidth: ColumnWidth.small,
      getValueForDisplay: (Event instance) => getField(instance).value,
      setValue: (Event instance, dynamic newValue) => getField(instance).value = attemptToGetDateFromText(
        newValue as String,
      ),
      getValueForSerialization: (Event instance) => dateToIso8601OrDefaultString(getField(instance).value),
    );
  }
}
