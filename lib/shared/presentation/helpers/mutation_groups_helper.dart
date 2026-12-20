import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/presentation/helpers/field_change_model.dart';
import 'package:money/shared/presentation/helpers/mutation_group_model.dart';

/// Groups the objects of [data] with the given [typeOfMutation] by table, for the pending changes UI.
List<MutationGroup> getMutationGroups(Data data, MutationType typeOfMutation) {
  return <MutationGroup>[
    for (final MoneyObjects<DataObject> collection in data.tables)
      if (collection.getMutatedObjects(typeOfMutation) case final List<DataObject> objects when objects.isNotEmpty)
        MutationGroup(title: collection.displayName, objects: objects, collection: collection),
  ];
}

/// Returns the fields of [object], from [collection], that its pending change sets, as a person reads them.
///
/// An added object lists the values it gets, and a deleted object the values it had, skipping those a blank new
/// object has too; a changed object lists each field that differs from the file, before and after.
List<FieldChange> describeFieldChanges(DataObject object, MoneyObjects<DataObject> collection) {
  switch (object.mutation) {
    case MutationType.inserted:
      return <FieldChange>[
        for (final (AnyField field, String text) in _valuesSet(object, collection))
          FieldChange(label: field.label, before: '', after: text),
      ];
    case MutationType.deleted:
      // as it is in the file, even when it was edited before being deleted
      return <FieldChange>[
        for (final (AnyField field, String text) in _valuesSet(_asInFile(object, collection), collection))
          FieldChange(label: field.label, before: text, after: ''),
      ];
    default:
      if (object.valueBeforeEdit == null) {
        return <FieldChange>[];
      }
      final DataObject before = _asInFile(object, collection);
      final Set<String> changedNames = object.getMutatedDiff().keys.toSet();
      return <FieldChange>[
        for (final AnyField field in _describedFields(object))
          if (changedNames.contains(field.serializeName)) _changeOf(field, before, object),
      ];
  }
}

/// Returns [object], from [collection], as it is in the file: rebuilt from the values it had before its edits,
/// or [object] itself when it is not edited.
DataObject _asInFile(DataObject object, MoneyObjects<DataObject> collection) {
  final MyJson? saved = object.valueBeforeEdit;
  return saved == null ? object : collection.instanceFromJson(saved);
}

/// Returns the change of [field] from [before] to [after]; when both read the same (e.g. the time of a date
/// changed), the stored values tell them apart.
FieldChange _changeOf(AnyField field, DataObject before, DataObject after) {
  final String beforeText = readableFieldText(before, field);
  final String afterText = readableFieldText(after, field);
  return beforeText == afterText
      ? FieldChange(
          label: field.label,
          before: '${field.getValueForSerialization(before) ?? ''}',
          after: '${field.getValueForSerialization(after) ?? ''}',
        )
      : FieldChange(label: field.label, before: beforeText, after: afterText);
}

/// The blank new object of each collection, built once: [_valuesSet] compares every pending object with it.
final Expando<DataObject> _blankObjects = Expando<DataObject>();

/// Returns each field of [object], from [collection], whose text differs from a blank new object's, with that text.
Iterable<(AnyField, String)> _valuesSet(DataObject object, MoneyObjects<DataObject> collection) sync* {
  final DataObject blank = _blankObjects[collection] ??= collection.instanceFromJson(<String, dynamic>{});
  for (final AnyField field in _describedFields(object)) {
    final String text = readableFieldText(object, field);
    if (text != readableFieldText(blank, field)) {
      yield (field, text);
    }
  }
}

/// Returns the stored fields of [object] worth showing a person: all but its id, which the row shows already.
Iterable<AnyField> _describedFields(DataObject object) =>
    object.fieldDefinitions.where((AnyField field) => field.isPersisted && field is! FieldId);

/// Returns the text a person reads for [field] of [object]: its own reading text when it has one, a date as a
/// date, and nothing for no value.
String readableFieldText(DataObject object, AnyField field) {
  if (field.hasValueForReading) {
    return field.getReadableValue(object);
  }
  final dynamic value = field.getValueForDisplay(object);
  return switch (value) {
    null => '',
    final DateTime date => dateToString(date),
    _ => value.toString(),
  };
}
