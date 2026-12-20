import 'dart:math';

import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/data/models/sql_row_write_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';

const int _zeroInt = 0;
const int _nextIdIncrement = 1;

/// Collection of [T] money objects as both List and Map.
abstract class MoneyObjects<T extends DataObject> {
  /// Creates the collection stored in the table [tableName], shown to people as the text of [displayNameKey].
  MoneyObjects({required this.tableName, required this.displayNameKey});

  /// Name of the SQL table, and of the CSV file in snake case, the collection is saved in; never translated.
  final String tableName;

  /// Translation key of the name people see for this collection, e.g. in the pending changes.
  final String displayNameKey;

  /// Returns the name people see for this collection, translated.
  String get displayName => AppL10n.tr(displayNameKey);

  /// The data the collection's items resolve their related items through; set by [DataCollections].
  late DataAbstract data;

  final List<T> _list = <T>[];
  final Map<num, T> _map = <num, T>{};

  /// Lowest id [getNextId] may return, so ids of deleted rows dropped after a save are not reused
  /// while something may still refer to them.
  int _lowestNextId = 0;

  /// Appends an existing money object to the collection.
  void appendMoneyObject(T moneyObject) {
    // assert(moneyObject.uniqueId != -1);

    _list.add(moneyObject);
    _map[moneyObject.uniqueId] = moneyObject;
  }

  /// Appends a new money object, assigns it a unique ID, and optionally fires notifications.
  T appendNewMoneyObject(
    T moneyObject, {
    bool fireNotification = true,
  }) {
    assert(moneyObject.uniqueId == unsetId);

    // assign the next available unique ID
    moneyObject.uniqueId = nextIdFor(moneyObject);

    appendMoneyObject(moneyObject);

    DataObject.onMutationChanged?.call(
      mutation: MutationType.inserted,
      moneyObject: moneyObject,
      recalculateBalances: fireNotification,
    );
    return moneyObject;
  }

  /// Clears the collection.
  void clear() {
    _list.clear();
    _map.clear();
    _lowestNextId = 0;
  }

  /// Returns true if an object with [id] exists in the collection.
  bool containsKey(int id) {
    return _map.containsKey(id);
  }

  /// Removes [item] from memory without a trace, for an item never saved: nothing is left to save or delete.
  void removeUnsaved(T item) {
    _list.remove(item);
    _map.remove(item.uniqueId);
  }

  /// Remove/tag a Transaction instance from the list in memory
  void deleteItem(T itemToDelete) {
    DataObject.onMutationChanged?.call(
      mutation: MutationType.deleted,
      moneyObject: itemToDelete,
      recalculateBalances: false,
    );
  }

  /// Returns the first item in the collection, or null if empty.
  T? firstItem([bool includeDeleted = false]) {
    final List<T> list = iterableList(includeDeleted: includeDeleted).toList();
    if (list.isEmpty) {
      return null;
    }
    return iterableList(includeDeleted: includeDeleted).toList().first;
  }

  /// Returns the item with [id], or null if not found.
  T? get(int id) {
    if (_map.containsKey(id)) {
      return _map[id];
    }
    return null;
  }

  /// Builds a CSV document from a list of money objects.
  static String getCsvFromList(
    List<DataObject> moneyObjects, {
    String valueSeparator = ',',
    bool forSerialization = true,
  }) {
    final StringBuffer csv = StringBuffer();

    // Add the UTF-8 BOM for Excel
    // This does not affect clients like Google sheets
    csv.write('\uFEFF');

    if (moneyObjects.isNotEmpty) {
      final FieldDefinitions declarations = moneyObjects.first.fieldDefinitions;

      // CSV Header
      csv.writeln(getCsvHeader(declarations, forSerialization));

      // CSV Rows values
      for (final DataObject item in moneyObjects) {
        csv.writeln(
          toStringAsSeparatedValues(
            declarations,
            item,
            valueSeparator,
            forSerialization,
          ),
        );
      }
    }

    return csv.toString();
  }

  /// Returns the CSV header row for the given [declarations].
  static String getCsvHeader(
    FieldDefinitions declarations,
    bool forSerialization,
  ) {
    final List<String> headerList = <String>[];

    for (final AnyField field in declarations) {
      if (isFieldMatchingCondition(field, forSerialization)) {
        headerList.add('"${field.getBestFieldDescribingName()}"');
      }
    }
    return headerList.join(',');
  }

  /// Returns the internal list sorted by unique ID.
  List<T> getListSortedById() {
    _list.sort((T a, T b) {
      return sortByValue(a.uniqueId, b.uniqueId, true);
    });
    return _list;
  }

  /// Returns objects that have the given mutation type.
  List<T> getMutatedObjects(MutationType typeOfMutation) {
    return _list.where((T element) => element.mutation == typeOfMutation).toList();
  }

  /// Returns the next available unique ID.
  int getNextId() {
    int nextId = unsetId;
    for (DataObject moneyObject in _list) {
      nextId = max(nextId, moneyObject.uniqueId);
    }
    return max(nextId + _nextIdIncrement, _lowestNextId);
  }

  /// Returns the id [appendNewMoneyObject] gives a new item: the next id of the collection, see [getNextId].
  int nextIdFor(T _) => getNextId();

  /// Creates the [T] a row of the table or file describes.
  T instanceFromJson(MyJson json);

  /// Returns true if the collection is empty.
  bool get isEmpty {
    return _list.isEmpty;
  }

  /// Returns true if [field] should be included based on serialization mode.
  static bool isFieldMatchingCondition(
    AnyField field,
    bool forSerialization,
  ) {
    return !forSerialization || field.isPersisted;
  }

  /// Returns true if the collection is not empty.
  bool get isNotEmpty => !isEmpty;

  /// Returns the items, without the deleted ones unless [includeDeleted] is true.
  Iterable<T> iterableList({bool includeDeleted = false}) {
    return _iterableListOfMoneyObject(includeDeleted);
  }

  /// Returns the number of items in the collection.
  int get length {
    return _list.length;
  }

  /// Loads objects from JSON rows, replacing any existing content.
  void loadFromJson(List<MyJson> rows) {
    clear();
    for (final MyJson row in rows) {
      final T moneyObject = instanceFromJson(row);
      appendMoneyObject(moneyObject);
    }
  }

  /// Override in derived classes
  void onAllDataLoaded() {
    // implement in the override derived classes
  }

  /// Returns each object of this collection with a pending change, with the row a save writes for it.
  ///
  /// Mutation flags are left as-is; call [commitWritten] with the result once the save succeeded,
  /// so a failed save keeps every pending change.
  List<PendingWrite<T>> pendingWrites() => <PendingWrite<T>>[
    for (final T item in _list)
      if (SqlRowWrite.pendingOf(item) case final SqlRowWrite write) (object: item, write: write),
  ];

  /// Returns every live (not deleted) object as a row to insert, ignoring mutation flags; used to write a new file.
  List<SqlRowWrite> allSqlWrites() => <SqlRowWrite>[
    for (final DataObject item in _iterableListOfMoneyObject()) SqlRowWrite.insert(item.getPersistableJSon()),
  ];

  /// Marks [written], the changes from [pendingWrites] a successful save wrote, as matching the file.
  ///
  /// Only what the file now holds is marked: a deleted object still deleted leaves memory, and an object whose
  /// stored values are still those written becomes unchanged. An object edited since its row was captured stays
  /// changed, now against the values written, and one deleted since stays deleted so the next save removes its row.
  void commitWritten(List<PendingWrite<T>> written) {
    _lowestNextId = max(_lowestNextId, getNextId());
    for (final PendingWrite<T> pending in written) {
      final T item = pending.object;
      final bool isInCollection = identical(_map[item.uniqueId], item);
      if (pending.write.kind == MutationType.deleted) {
        if (isInCollection && item.isDeleted) {
          _list.remove(item);
          _map.remove(item.uniqueId);
        }
        continue;
      }
      if (!isInCollection) {
        // dropped as never saved while its row was written: put it back as deleted, so that row goes too
        appendMoneyObject(item);
        item.mutation = MutationType.deleted;
      }
      if (item.isDeleted) {
        item.valueBeforeEdit = pending.write.row;
      } else if (myJsonDiff(before: pending.write.row, after: item.getPersistableJSon()).isEmpty) {
        item.mutation = MutationType.none;
        item.valueBeforeEdit = null;
      } else {
        item.mutation = MutationType.changed;
        item.valueBeforeEdit = pending.write.row;
      }
    }
  }

  /// Returns how many objects of this collection have the pending change [typeOfMutation].
  int countMutated(MutationType typeOfMutation) =>
      _list.where((T element) => element.mutation == typeOfMutation).length;

  /// If the field is found and has a sort function then use it, else default to sortByString
  static List<E> sortList<E extends DataObject>(
    List<E> list,
    FieldDefinitions fieldDefinitions,
    int sortBy,
    bool sortAscending,
  ) {
    final AnyField? fieldDefinition = isIndexInRange(fieldDefinitions, sortBy) ? fieldDefinitions[sortBy] : null;

    sortListFallbackOnIdForTieBreaker(
      list,
      fieldDefinition?.compare ?? sortByString,
      sortAscending,
    );

    return list;
  }

  /// Sorts [list] using [sortWith] and falls back to unique ID for stable ordering.
  static void sortListFallbackOnIdForTieBreaker<E extends DataObject>(
    List<E> list,
    int Function(E, E, bool) sortWith,
    bool ascending,
  ) {
    list.sort((E a, E b) {
      int result = sortWith(a, b, ascending);
      if (result == _zeroInt) {
        result = a.uniqueId.compareTo(b.uniqueId);
      }
      return result;
    });
  }

  /// Returns a CSV representation of the collection.
  String toCSV() {
    return getCsvFromList(getListSortedById().where((DataObject item) => !item.isDeleted).toList());
  }

  /// Returns the field values for [item] as a single separated-values row.
  static String toStringAsSeparatedValues(
    FieldDefinitions fieldDefinitions,
    DataObject item, [
    String valueSeparator = ',',
    bool forSerialization = true,
  ]) {
    return fieldDefinitions
        .where((AnyField field) => isFieldMatchingCondition(field, forSerialization))
        .map((AnyField field) {
          final dynamic value = !field.hasValueForSerialization || !forSerialization
              ? item.toReadableString(field)
              : field.getValueForSerialization(item);
          return '"${_escapeCsvValue(value)}"';
        })
        .join(valueSeparator);
  }

  /// Escapes a single CSV field value by doubling embedded quote characters.
  static String _escapeCsvValue(Object? value) {
    final String text = value?.toString() ?? SharedStrings.empty;
    return text.replaceAll('"', '""');
  }

  /// Returns an iterable view of the collection, optionally including deleted items.
  Iterable<T> _iterableListOfMoneyObject([
    bool includeDeleted = false,
  ]) {
    if (includeDeleted) {
      // No filtering needed
      return _list;
    }
    return _list.where(
      (T item) => item.mutation != MutationType.deleted,
    );
  }
}

/// Name lookups shared by the collections whose items are known by their name.
mixin NamedMoneyObjects<T extends DataObject> on MoneyObjects<T> {
  /// Finds a live item by [name], ignoring case; null when [name] is empty or matches none.
  T? getByName(String name) {
    if (name.isEmpty) {
      return null;
    }
    return iterableList().firstWhereOrNull((T item) => stringCompareIgnoreCasing(nameOf(item), name) == _zeroInt);
  }

  /// Returns the live items accepted by [isListed], sorted by name.
  List<T> getListSorted() {
    final List<T> list = iterableList().where(isListed).toList();
    list.sort((T a, T b) => sortByString(nameOf(a), nameOf(b), true));
    return list;
  }

  /// Returns the name of the item with [id]: empty for the unset id, [nameOfMissingId] when no item has [id].
  String getNameFromId(int id) {
    if (id == unsetId) {
      return '';
    }
    final T? item = get(id);
    return item == null ? nameOfMissingId(id) : nameOf(item);
  }

  /// Returns [baseName], or when an item already has that name, the first free `baseName 1`, `baseName 2`, ...
  String uniqueName(String baseName) {
    String name = baseName;
    for (int next = 1; getByName(name) != null; next++) {
      name = '$baseName $next';
    }
    return name;
  }

  /// Returns true when [getListSorted] offers the given item; every item by default.
  bool isListed(T _) => true;

  /// Returns the name of [item].
  String nameOf(T item);

  /// Returns what [getNameFromId] shows for an id that no item has; empty by default.
  String nameOfMissingId(int _) => '';
}

/// Finds the first object with [uniqueId] in [listToSearch].
T? findObjectById<T extends DataObject>(
  int? uniqueId,
  List<T> listToSearch,
) {
  if (uniqueId == null) {
    return null;
  }
  return listToSearch.firstWhereOrNull(
    (T element) => element.uniqueId == uniqueId,
  );
}
