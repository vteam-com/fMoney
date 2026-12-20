// ignore: fcheck_one_class_per_file

import 'dart:ui' show TextAlign;

import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// Default callback that returns an empty string.
dynamic defaultCallbackValue(DataInterface _) => '';

/// Default callback that always returns true.
bool defaultCallbackValueTrue(DataInterface _) => true;

/// Default callback that always returns false.
bool defaultCallbackValueFalse(DataInterface _) => false;

/// A field of any owner and value type, as lists of column definitions hold them.
///
/// Its callbacks are reached through methods, which check the owner type of their argument, so a field
/// read through this type still only runs on rows of the entity that declared it.
typedef AnyField = Field<DataInterface, dynamic>;

/// Reads, from a stored [row], the value a field keeps under [key], its serialize name.
typedef FieldReader<T> = T Function(MyJson row, String key);

/// A generic class representing a field in a data model.
///
/// This class is designed to be flexible and can handle various types of fields
/// commonly found in financial and data management applications. It provides
/// properties and methods for managing field values, display, serialization,
/// and UI representation.
///
/// Type parameters:
/// - O: The entity that owns the field; its callbacks receive that entity, typed.
/// - T: The type of the field's value.
///
/// Key features:
/// - Supports various field types through the [FieldType] enum.
/// - Customizable display and serialization methods.
/// - Configurable UI properties like alignment and column width.
/// - Support for footer calculations in list views.
/// - Flexible value getting and setting mechanisms.

class Field<O extends DataInterface, T> {
  Field({
    // Value related
    required T defaultValue,
    this.name = '',
    this.labelKey,
    this.serializeName = '',
    this.type = FieldType.text,
    this.align = TextAlign.left,
    this._useAsDetailPanels = defaultCallbackValueTrue,
    this.columnWidth = ColumnWidth.normal,
    this.footer = FooterType.none,
    this.fixedFont = false,
    this._getValue = defaultCallbackValue,
    this._getValueForDisplay = defaultCallbackValue,
    this._getValueForReading,
    this._getValueForSerialization = defaultCallbackValue,
    this._getJumpBarText,
    this._readValue,
    this._setValue,
    this._sort,
  }) {
    ///----------------------------------------------
    /// default value for this field
    value = defaultValue;

    ///----------------------------------------------
    /// The name for this field
    if (name.isEmpty) {
      name = serializeName;
    }

    ///----------------------------------------------
    /// How to get the value of this field
    if (_getValueForDisplay == defaultCallbackValue) {
      final dynamic Function(dynamic)? defaultDisplay = type.defaultDisplayConverter;
      if (defaultDisplay == null) {
        AppLogger.warning(
          module: 'field_model',
          operation: 'FieldDefinition',
          message: 'Unmatched FieldType: $type',
        );
      } else {
        _getValueForDisplay = (O _) => defaultDisplay(value);
        _displaysOwnValue = true;
      }
    }

    ///----------------------------------------------
    /// How to serialize this field
    if (_getValueForSerialization == defaultCallbackValue) {
      // if there's no override function, store the display value, converted when its type says how
      final dynamic Function(dynamic)? toStored = type.defaultSerializationConverter;
      if (toStored == null) {
        _getValueForSerialization = _getValueForDisplay;
        _serializesDisplayValue = true;
      } else {
        _getValueForSerialization = (O row) => toStored(_getValueForDisplay(row));
      }
    }

    ///----------------------------------------------
    /// How to Sort on this field
    if (_sort == null) {
      // if no override on sorting fallback to type sorting
      final FieldType sortType = type;
      _sort = (O a, O b, bool ascending) =>
          sortType.compareDisplayValues(getValueForDisplay(a), getValueForDisplay(b), ascending);
    }
  }

  /// Applies an edited value to its owner; null when the field is read-only.
  final dynamic Function(O, dynamic)? _setValue;

  /// Reads the value of this field from a stored row; null when the field is not read from rows.
  final FieldReader<T>? _readValue;

  /// Returns, for a row, the copy of this field that the row holds; set by [bindToRows].
  Field<O, dynamic> Function(O row)? _fieldOfRow;

  /// True when [loadFromRow] reads this field: it is stored under a name and knows how to read it back.
  bool get isLoadedFromRow => isPersisted && _readsRows;

  /// True when this field knows how to read its value from a stored row.
  bool get _readsRows => _readValue != null;

  /// Sets the copy of this field that [owner] holds to the value [row] stores; does nothing unless [isLoadedFromRow].
  void loadFromRow(O owner, MyJson row) {
    if (isLoadedFromRow) {
      (_fieldOfRow?.call(owner) ?? this)._loadOwnValue(row);
    }
  }

  /// Sets this field's own value to the one [row] stores under [serializeName].
  void _loadOwnValue(MyJson row) => value = _readValue!(row, serializeName);

  /// Returns the text a person reads for a [FieldType.widget] field; null uses the serialized value.
  final dynamic Function(O)? _getValueForReading;

  /// Returns text a person can read for [instance]: the reading callback when set, else the serialized value.
  String getReadableValue(O instance) => (_getValueForReading ?? _getValueForSerialization)(instance).toString();

  /// True when the field has its own text for people to read, see [getReadableValue].
  bool get hasValueForReading => _getValueForReading != null;

  /// True when the field accepts edits through [setValue].
  bool get canSetValue => _setValue != null;

  /// Applies [newValue] to [instance]; does nothing when the field is read-only, see [canSetValue].
  void setValue(O instance, dynamic newValue) => _setValue?.call(instance, newValue);

  TextAlign align;
  ColumnWidth columnWidth;
  bool fixedFont = false;
  // indicate how to handle the column footer
  FooterType footer;

  /// Returns the raw value of the field for an instance, used by footers that need more than the display value.
  final dynamic Function(O) _getValue;

  /// Returns the value shown for an instance.
  dynamic Function(O) _getValueForDisplay;

  /// Returns the value stored for an instance.
  dynamic Function(O) _getValueForSerialization;

  /// Returns the text whose initial letter files a row under the list jump bar.
  ///
  /// Set it on non-text columns sorted by a name, returning the text [compare] compares;
  /// when null, text columns use their display value and other columns get no jump bar.
  final String Function(O)? _getJumpBarText;

  /// Returns the raw value of this field for [instance].
  dynamic getValue(O instance) => _getValue(instance);

  /// Returns the value shown for [instance].
  dynamic getValueForDisplay(O instance) => _getValueForDisplay(instance);

  /// Returns the value stored for [instance].
  dynamic getValueForSerialization(O instance) => _getValueForSerialization(instance);

  /// True when the field stores a value of its own: false for a widget field declared without callbacks.
  bool get hasValueForSerialization => _getValueForSerialization != defaultCallbackValue;

  /// True when the field files rows under the jump bar by its own text, see [getJumpBarText].
  bool get hasJumpBarText => _getJumpBarText != null;

  /// Returns the jump bar text of [row], or null when the field declares none, see [hasJumpBarText].
  String? getJumpBarText(O row) => _getJumpBarText?.call(row);

  // Static properties
  /// Stable identifier of the field: filters, edits and lookups match on it, so it is never translated.
  String name;

  /// Translation key of the text shown for this field in headers and forms; null shows [name].
  final String? labelKey;

  /// Returns the text shown for this field, translated in the current language.
  String get label => labelKey == null ? name : AppL10n.tr(labelKey!);

  String serializeName;

  /// True when this field is stored in the file: it has a [serializeName].
  bool get isPersisted => serializeName.isNotEmpty;

  FieldType type;

  /// Returns whether the field shows in the detail panel of an instance.
  final bool Function(O) _useAsDetailPanels;

  /// Compares two instances for sorting on this field; set by the constructor when not given.
  int Function(O, O, bool)? _sort;

  /// Returns whether the field shows in the detail panel of [instance].
  bool useAsDetailPanels(O instance) => _useAsDetailPanels(instance);

  /// Compares [a] and [b] on this field, in [ascending] order or the reverse.
  int compare(O a, O b, bool ascending) => _sort!(a, b, ascending);

  late T _value;

  /// True when the display callback is the default one, which reads this field's own [value].
  bool _displaysOwnValue = false;

  /// True when the serialization callback is the default one, which reuses the display callback.
  bool _serializesDisplayValue = false;

  /// Makes the default display and serialization callbacks read the matching field of each row.
  ///
  /// Field definitions come from one template instance and are shared by every row, so a
  /// field declared without callbacks would otherwise show and save the template's value.
  /// [fieldOf] returns, for a row, the field that this definition describes.
  void bindToRows(Field<O, dynamic> Function(O row) fieldOf) {
    _fieldOfRow = fieldOf;
    final dynamic Function(dynamic)? defaultDisplay = type.defaultDisplayConverter;
    if (_displaysOwnValue && defaultDisplay != null) {
      _getValueForDisplay = (O row) => defaultDisplay(fieldOf(row).value);
    }
    if (_serializesDisplayValue) {
      _getValueForSerialization = _getValueForDisplay;
    }
  }

  /// Returns the best name to use for this field in headers and CSV output.
  String getBestFieldDescribingName() {
    if (isPersisted) {
      return serializeName;
    }
    if (name.isNotEmpty) {
      return name;
    }
    return T.toString();
  }

  /// Returns true when [other] was declared with the same name and serialize name as this field.
  bool isSameDefinition(AnyField other) => name == other.name && serializeName == other.serializeName;

  /// Returns a string representation for [value] based on this field's type.
  String getString(dynamic value) => type.formatValue(value);

  /// Gets the current field value.
  // ignore: unnecessary_getters_setters
  T get value {
    return _value;
  }

  /// Sets the current field value.
  set value(T v) {
    _value = v;
  }
}

/// Represents field date.
class FieldDate<O extends DataInterface> extends Field<O, DateTime?> {
  FieldDate({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.setValue,
    super.useAsDetailPanels,
    super.sort,
    super.columnWidth = ColumnWidth.tiny,
    FieldReader<DateTime?>? readValue,
  }) : super(
         readValue: readValue ?? _readDate,
         defaultValue: null,
         align: TextAlign.left,
         type: FieldType.date,
         footer: FooterType.range,
       );
}

/// Represents field double.
class FieldDouble<O extends DataInterface> extends Field<O, double> {
  FieldDouble({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.defaultValue = 0.00,
    super.useAsDetailPanels,
    super.sort,
  }) : super(align: TextAlign.right, type: FieldType.numeric, readValue: _readDouble);
}

/// Represents field percentage.
class FieldPercentage<O extends DataInterface> extends Field<O, double> {
  FieldPercentage({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.defaultValue = 0.000,
    super.useAsDetailPanels,
    super.sort,
  }) : super(
         align: TextAlign.right,
         type: FieldType.percentage,
         fixedFont: true,
         readValue: _readDouble,
       );
}

/// Represents field id: stored as the [DataInterface.uniqueId] of its owner, read back as the unset id when missing.
class FieldId<O extends DataInterface> extends Field<O, int> {
  FieldId()
    : super(
        serializeName: SharedStrings.fieldId,
        useAsDetailPanels: defaultCallbackValueFalse,
        defaultValue: unsetId,
        columnWidth: ColumnWidth.hidden,
        getValueForSerialization: (O instance) => instance.uniqueId,
        readValue: (MyJson row, String key) => row.getInt(key, unsetId),
      );
}

/// Represents field int.
class FieldInt<O extends DataInterface> extends Field<O, int> {
  FieldInt({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.getValueForReading,
    super.getJumpBarText,
    super.columnWidth,
    super.useAsDetailPanels,
    super.defaultValue = -1,
    super.setValue,
    super.sort,
    super.align = TextAlign.right,
    super.type = FieldType.numeric,
    super.footer = FooterType.sum,
    int valueWhenMissing = 0,
  }) : super(readValue: (MyJson row, String key) => row.getInt(key, valueWhenMissing));
}

/// Represents field money.
class FieldMoney<O extends DataInterface> extends Field<O, AmountModel> {
  FieldMoney({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.setValue,
    super.columnWidth = ColumnWidth.small,
    super.footer = FooterType.sum,
    super.useAsDetailPanels,
    super.sort,
  }) : super(
         defaultValue: AmountModel(amount: 0.00, autoColor: true),
         align: TextAlign.right,
         type: FieldType.amount,
       );

  /// Sets the amount held by this field from [newValue] (a number or numeric text).
  void setAmount(dynamic newValue) => value.setAmount(newValue);

  /// Money is read as a number, into the amount this field already holds.
  @override
  bool get _readsRows => true;

  @override
  void _loadOwnValue(MyJson row) => setAmount(row.getDouble(serializeName));
}

/// Represents field quantity.
class FieldQuantity<O extends DataInterface> extends Field<O, double> {
  FieldQuantity({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.setValue,
    super.columnWidth = ColumnWidth.small,
    super.useAsDetailPanels,
    super.defaultValue = 0,
    super.align = TextAlign.right,
    super.type = FieldType.quantity,
    super.footer = FooterType.sum,
    super.sort,
  }) : super(readValue: _readDouble);
}

/// Represents field string.
class FieldString<O extends DataInterface> extends Field<O, String> {
  FieldString({
    super.name,
    super.labelKey,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForReading,
    super.getValueForSerialization,
    super.columnWidth,
    super.useAsDetailPanels = defaultCallbackValueTrue,
    super.align = TextAlign.left,
    super.fixedFont = false,
    super.setValue,
    super.type = FieldType.text,
    super.footer = FooterType.count,
    super.sort,
    FieldReader<String>? readValue,
  }) : super(defaultValue: '', readValue: readValue ?? _readString);
}

/// Reads the date stored under [key], null when missing.
DateTime? _readDate(MyJson row, String key) => row.getDate(key);

/// Reads the number stored under [key], 0 when missing.
double _readDouble(MyJson row, String key) => row.getDouble(key);

/// Reads the text stored under [key], empty when missing.
String _readString(MyJson row, String key) => row.getString(key);

/// Represents fields.
class Fields<T> {
  /// Constructor
  Fields() {
    assert(T != dynamic, SharedStrings.errorTypeTCannotBeDynamic);
  }

  final FieldDefinitions definitions = <AnyField>[];

  /// Returns true if [objectInstance] matches free-text and/or column filters.
  bool applyFilters(
    DataInterface objectInstance,
    String filterBytFreeStyleLowerCaseText, // Optional empty string
    FieldFilters filterByFieldsValue, // Optional empty array
  ) {
    // Optimize - Simple case of using partial text search in all fields, no Column field filtering
    if (filterByFieldsValue.isEmpty) {
      // If no field filters are provided, check if the lowerCaseTextToFind matches
      return isMatchingFreeStyleText(
        objectInstance,
        filterBytFreeStyleLowerCaseText,
      );
    }

    // Optimize - Looking for column matching
    if (filterBytFreeStyleLowerCaseText.isEmpty) {
      return isMatchingColumnFiltering(objectInstance, filterByFieldsValue);
    }

    // Looking for Both freestyle text and column filtering, both condition needs to be met
    return isMatchingFreeStyleText(
          objectInstance,
          filterBytFreeStyleLowerCaseText,
        ) &&
        isMatchingColumnFiltering(objectInstance, filterByFieldsValue);
  }

  /// Returns the field definition with the given [name].
  AnyField getFieldByName(String name) {
    return definitions.firstWhere((AnyField field) => field.name == name);
  }

  /// Returns true if this field definition list has no entries.
  bool get isEmpty => definitions.isEmpty;

  /// Returns true if [objectInstance] matches all column filters.
  bool isMatchingColumnFiltering(
    DataInterface objectInstance,
    FieldFilters filterByFieldsValue,
  ) {
    for (final FieldFilter filter in filterByFieldsValue.list) {
      // A filter saved for a column that no longer exists (renamed or removed) is ignored.
      final AnyField? fieldDefinition = definitions.firstWhereOrNull(
        (AnyField field) => field.name == filter.fieldName,
      );
      if (fieldDefinition == null) {
        continue;
      }
      if (filter.byDateRange) {
        // caller supplied a date range
        final DateTime date = _getFieldValueAsDate(
          objectInstance,
          fieldDefinition,
        );

        if (filter.asDateRange != null && filter.asDateRange!.isBetweenEqual(date) == false) {
          return false;
        }
      } else {
        // using a list of strings to match
        final String fieldValueAsString = _getFieldValueAsStringForFiltering(
          objectInstance,
          fieldDefinition,
        );
        if (!filter.contains(fieldValueAsString)) {
          return false;
        }
      }
    }
    return true;
  }

  /// Returns true if any field contains [filterBytFreeStyleLowerCaseText].
  bool isMatchingFreeStyleText(
    DataInterface objectInstance,
    String filterBytFreeStyleLowerCaseText,
  ) {
    for (final AnyField fieldDefinition in definitions) {
      final String fieldValueAsString = _getFieldValueAsStringForFiltering(
        objectInstance,
        fieldDefinition,
      );

      if (fieldValueAsString.contains(filterBytFreeStyleLowerCaseText)) {
        return true;
      }
    }
    return false;
  }

  /// Replaces current definitions with [list].
  void setDefinitions(List<AnyField> list) {
    definitions.clear();
    for (AnyField object in list) {
      definitions.add(object);
    }
  }

  DateTime _getFieldValueAsDate(
    DataInterface objectInstance,
    AnyField fieldDefinition,
  ) {
    final dynamic fieldValue = fieldDefinition.getValueForDisplay(
      objectInstance,
    );
    return fieldValue as DateTime;
  }

  /// Converts the given field value to a string representation suitable for filtering.
  ///
  /// For date fields, the value is converted to a string in the format "YYYY-MM-DD" without the time component.
  /// For all other field types, the value is converted to a lowercase string using the generic `toString()` method.
  ///
  /// This function is used to prepare field values for comparison during the filtering process.
  ///
  /// @param fieldDefinition The [Field] definition for the current field.
  /// @param fieldValue The value of the current field.
  /// @return The string representation of the field value, suitable for filtering.
  String _getFieldValueAsStringForFiltering(
    DataInterface objectInstance,
    AnyField fieldDefinition,
  ) {
    switch (fieldDefinition.type) {
      case FieldType.widget:
        // lowercase like the other branches: free-text search lowercases what the user typed
        return fieldDefinition.getReadableValue(objectInstance).toLowerCase();

      case FieldType.date:
        final dynamic fieldValue = fieldDefinition.getValueForDisplay(
          objectInstance,
        );
        return dateToString(fieldValue as DateTime?);

      case FieldType.quantity:
        final dynamic fieldValue = fieldDefinition.getValueForDisplay(
          objectInstance,
        );
        if (fieldValue is num) {
          // Same text as the cell and the filter picker, so values that differ on screen never collapse.
          return FieldType.quantity.formatValue(fieldValue.toDouble());
        } else {
          return fieldValue.toString();
        }

      case FieldType.text:
      case FieldType.numeric:
      case FieldType.numericShorthand:
      case FieldType.percentage:
      case FieldType.amount:
      case FieldType.amountShorthand:
      case FieldType.dateRange:
      case FieldType.toggle:
        final dynamic fieldValue = fieldDefinition.getValueForDisplay(
          objectInstance,
        );
        return fieldValue.toString().toLowerCase();
    }
  }
}

/// This is the base class for all field types.
/// It defines common properties and methods that are shared across different field types.

typedef FieldDefinitions = List<AnyField>;

/// This enum defines the different column widths that can be used for displaying fields in a table or grid layout.
enum ColumnWidth {
  hidden, // 0
  nano, // 1
  tiny, // 1
  small, // 2
  normal, // 3
  large, // 4
  largest, // 5
}

enum FooterType {
  none,
  count,
  countNotEmpty, // TODO   12/50 (24%) - meaning 12 rows out of 50 have data, should this be shown in Percentage?
  sum,
  average,
  range,
}

/// Returns the field definition that matches [nameToFind] by name or serialize name.
AnyField? getFieldDefinitionByName(
  FieldDefinitions fields,
  String nameToFind,
) {
  for (final AnyField f in fields) {
    if (f.name == nameToFind) {
      return f;
    }
    if (f.serializeName == nameToFind) {
      return f;
    }
  }
  return null;
}
