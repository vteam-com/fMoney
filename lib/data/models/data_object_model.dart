// ignore: fcheck_one_class_per_file
import 'dart:ui' show Color;

import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';

const Color _transparent = Color(0x00000000);

/// Represents data object.
abstract class DataObject extends DataInterface {
  DataObject();

  static void Function({
    required MutationType mutation,
    required DataObject moneyObject,
    bool recalculateBalances,
  })?
  onMutationChanged;

  static String Function(int id) getCategoryName = (int id) => id.toString();
  static double Function(String symbol) getCurrencyRatio = (String _) => 1.0;

  /// State of any and all object instances
  /// to indicated any alteration to the data set of the users
  /// to reflect on the customer CRUD actions [Create|Rename|Update|Delete]
  MutationType mutation = MutationType.none;

  MyJson? valueBeforeEdit;

  @override
  String toString() =>
      getPersistableJSon().entries.map((MapEntry<String, dynamic> entry) => '${entry.key}:${entry.value}').join('|');

  /// Returns the field definitions for this object instance.
  FieldDefinitions get fieldDefinitions => <AnyField>[];

  /// Returns the subset of fields that should be shown in detail panels.
  FieldDefinitions getFieldDefinitionsForPanel() {
    return fieldDefinitions.where((AnyField element) => element.useAsDetailPanels(this)).toList();
  }

  /// Returns a diff between stashed values and current values for this object.
  MyJson getMutatedDiff() {
    final MyJson afterEditing = getPersistableJSon();
    return myJsonDiff(
      before: valueBeforeEdit ?? <String, dynamic>{},
      after: afterEditing,
    );
  }

  /// Returns a color for the right-side adornment stripe of a list row.
  /// Subclasses may override to provide per-row right-edge accent colors.
  Color getRightAdornmentColor() => _transparent;

  /// Returns true when this row should display the top cap for the right
  /// adornment stripe.
  bool getShowRightAdornmentTopCap() => false;

  /// Returns true when this row should display the bottom cap for the right
  /// adornment stripe.
  bool getShowRightAdornmentBottomCap() => false;

  /// Serialize object instance to a JSon format
  MyJson getPersistableJSon() {
    final MyJson json = <String, dynamic>{};

    for (final AnyField field in fieldDefinitions) {
      if (field.isPersisted) {
        json[field.serializeName] = field.getValueForSerialization(this);
      }
    }
    return json;
  }

  /// Sets every field read from rows (see [Field.isLoadedFromRow]) to the value [row] stores for it:
  /// the reverse of [getPersistableJSon].
  void loadFieldsFromJson(MyJson row) {
    for (final AnyField field in fieldDefinitions) {
      field.loadFromRow(this, row);
    }
  }

  /// Return the best way to identify this instance, e.g. Name
  String getRepresentation() {
    return '${SharedStrings.idPrefixReadable}$uniqueId'; // By default the ID is the best unique way
  }

  /// Return the where clause use to identify the unique storage identification of a row in the database
  /// for most table it will be " where Id='1' "
  String getWhereClause() {
    return '${SharedStrings.idPrefixWhere}$uniqueId'; // By default the ID is the best unique way
  }

  /// Returns true if [moneyObject] has any persisted changes compared to stashed values.
  static bool isDataModified(DataObject moneyObject) => moneyObject.getMutatedDiff().isNotEmpty;

  /// True if this object is marked as deleted.
  bool get isDeleted => mutation == MutationType.deleted;

  /// Mutates a field by name and optionally triggers balance recalculation; recorded like [recordEdit].
  void mutateField(
    String fieldName,
    dynamic newValue,
    bool rebalance,
  ) {
    final AnyField? field = getFieldDefinitionByName(
      fieldDefinitions,
      fieldName,
    );
    if (field != null && field.canSetValue) {
      recordEdit(() => field.setValue(this, newValue), rebalance: rebalance);
    }
  }

  /// Records [change] as a pending edit of this object: stashes the values before it, runs it, then reports
  /// the change, recalculating balances when [rebalance] is true.
  ///
  /// A change that leaves every stored value as it is in the file records no edit: the object is not listed as
  /// modified with no field to show, and an object it brings back to the file's values is no longer changed.
  /// Either way the change is still reported, so what shows it refreshes.
  void recordEdit(void Function() change, {bool rebalance = false}) {
    stashValueBeforeEditing();
    change();
    // a change while a stored value differs from the file, else none, which takes back a changed mark
    final bool isModified = isDataModified(this);
    if (!isModified) {
      valueBeforeEdit = null;
    }
    onMutationChanged?.call(
      mutation: isModified ? MutationType.changed : MutationType.none,
      moneyObject: this,
      recalculateBalances: rebalance,
    );
  }

  /// Returns a rollup object with fields common across [moneyObjectInstances].
  ///
  /// Rolling up several items needs an entity-specific factory, so only subclasses that
  /// override this (e.g. Transaction) support it; the base version handles a single item.
  DataObject rollup(List<DataObject> moneyObjectInstances) {
    if (moneyObjectInstances.length == 1) {
      return moneyObjectInstances.first;
    }
    assert(moneyObjectInstances.isEmpty, SharedStrings.errorRollupNeedsEntityOverride);
    return EmptyDataObject();
  }

  /// Stashes current persisted values as the baseline for mutation tracking.
  void stashValueBeforeEditing() {
    if (valueBeforeEdit == null) {
      valueBeforeEdit = getPersistableJSon();
    } else {
      // already stashed
    }
  }

  /// attempt to get text that a human could read
  String toReadableString(AnyField field) {
    switch (field.type) {
      case FieldType.widget:
        return field.getReadableValue(this);
      case FieldType.text:
      case FieldType.numeric:
      case FieldType.numericShorthand:
      case FieldType.quantity:
      case FieldType.percentage:
      case FieldType.amount:
      case FieldType.amountShorthand:
      case FieldType.date:
      case FieldType.dateRange:
      case FieldType.toggle:
        return field.getValueForDisplay(this).toString();
    }
  }
}

/// Placeholder [DataObject] with no fields, used where a concrete entity
/// cannot be built (e.g. the base [DataObject.rollup] of several instances).
class EmptyDataObject extends DataObject {
  /// Creates an empty placeholder whose [uniqueId] starts unset.
  EmptyDataObject();

  int _uniqueId = unsetId;

  @override
  int get uniqueId => _uniqueId;

  @override
  set uniqueId(int value) => _uniqueId = value;
}
