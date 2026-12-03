// ignore: fcheck_one_class_per_file

import 'dart:ui' show TextAlign;

import 'package:collection/collection.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';

/// Default callback that returns an empty string.
dynamic defaultCallbackValue(DataInterface _) => '';

/// Default callback that always returns true.
bool defaultCallbackValueTrue(DataInterface _) => true;

/// Default callback that always returns false.
bool defaultCallbackValueFalse(DataInterface _) => false;

/// A generic class representing a field in a data model.
///
/// This class is designed to be flexible and can handle various types of fields
/// commonly found in financial and data management applications. It provides
/// properties and methods for managing field values, display, serialization,
/// and UI representation.
///
/// Type parameter:
/// - T: The type of the field's value.
///
/// Key features:
/// - Supports various field types through the [FieldType] enum.
/// - Customizable display and serialization methods.
/// - Configurable UI properties like alignment and column width.
/// - Support for footer calculations in list views.
/// - Flexible value getting and setting mechanisms.

class Field<T> {
  Field({
    // Value related
    required T defaultValue,
    this.name = '',
    this.serializeName = '',
    this.type = FieldType.text,
    this.align = TextAlign.left,
    this.useAsDetailPanels = defaultCallbackValueTrue,
    this.columnWidth = ColumnWidth.normal,
    this.footer = FooterType.none,
    this.fixedFont = false,
    this.getValue = defaultCallbackValue,
    this.getValueForDisplay = defaultCallbackValue,
    // ignore: avoid_init_to_null
    this.getValueForReading = null,
    this.getValueForSerialization = defaultCallbackValue,
    this.getJumpBarText,
    this.setValue,
    this.sort,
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
    if (getValueForDisplay == defaultCallbackValue) {
      final dynamic Function(dynamic)? defaultDisplay = type.defaultDisplayConverter;
      if (defaultDisplay == null) {
        AppLogger.warning(
          module: 'field_model',
          operation: 'FieldDefinition',
          message: 'Unmatched FieldType: $type',
        );
      } else {
        getValueForDisplay = (DataInterface _) => defaultDisplay(value);
        _displaysOwnValue = true;
      }
    }

    ///----------------------------------------------
    /// How to serialize this field
    if (getValueForSerialization == defaultCallbackValue) {
      // if there's no override function
      // apply the same data value to serial
      getValueForSerialization = getValueForDisplay;
      _serializesDisplayValue = true;
    }

    ///----------------------------------------------
    /// How to Sort on this field
    if (sort == null) {
      // if no override on sorting fallback to type sorting
      final FieldType sortType = type;
      sort = (DataInterface a, DataInterface b, bool ascending) =>
          sortType.compareDisplayValues(getValueForDisplay(a), getValueForDisplay(b), ascending);
    }
  }

  /// override the value edited
  dynamic Function(DataInterface, dynamic)? setValue;

  /// Only need for FieldType.widget
  dynamic Function(DataInterface)? getValueForReading;

  /// Returns text a person can read for [instance]: [getValueForReading] when set, else the serialized value.
  String getReadableValue(DataInterface instance) =>
      (getValueForReading ?? getValueForSerialization)(instance).toString();

  TextAlign align;
  ColumnWidth columnWidth;
  bool fixedFont = false;
  // indicate how to handle the column footer
  FooterType footer;

  /// Get the value
  dynamic Function(DataInterface) getValue;

  /// Get the value of the instance
  dynamic Function(DataInterface) getValueForDisplay;

  /// Get the value for storing the instance
  dynamic Function(DataInterface) getValueForSerialization;

  /// Returns the text whose initial letter files a row under the list jump bar.
  ///
  /// Set it on non-text columns sorted by a name, returning the text [sort] compares;
  /// when null, text columns use their display value and other columns get no jump bar.
  String Function(DataInterface)? getJumpBarText;

  // Static properties
  String name;

  String serializeName;
  FieldType type;
  // This properties are evaluated against the instance of the object
  bool Function(DataInterface) useAsDetailPanels;

  int Function(DataInterface, DataInterface, bool)? sort;

  late T _value;

  /// True when [getValueForDisplay] is the default callback, which reads this field's own [value].
  bool _displaysOwnValue = false;

  /// True when [getValueForSerialization] is the default callback, which reuses [getValueForDisplay].
  bool _serializesDisplayValue = false;

  /// Makes the default display and serialization callbacks read the matching field of each row.
  ///
  /// Field definitions come from one template instance and are shared by every row, so a
  /// field declared without callbacks would otherwise show and save the template's value.
  /// [fieldOf] returns, for a row, the field that this definition describes.
  void bindToRows(Field<dynamic> Function(DataInterface row) fieldOf) {
    final dynamic Function(dynamic)? defaultDisplay = type.defaultDisplayConverter;
    if (_displaysOwnValue && defaultDisplay != null) {
      getValueForDisplay = (DataInterface row) => defaultDisplay(fieldOf(row).value);
    }
    if (_serializesDisplayValue) {
      getValueForSerialization = getValueForDisplay;
    }
  }

  /// Returns the best name to use for this field in headers and CSV output.
  String getBestFieldDescribingName() {
    if (serializeName.isNotEmpty) {
      return serializeName;
    }
    if (name.isNotEmpty) {
      return name;
    }
    return T.toString();
  }

  /// Returns true when [other] was declared with the same name and serialize name as this field.
  bool isSameDefinition(Field<dynamic> other) => name == other.name && serializeName == other.serializeName;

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
class FieldDate extends Field<DateTime?> {
  FieldDate({
    super.name,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.setValue,
    super.useAsDetailPanels,
    super.sort,
    super.columnWidth = ColumnWidth.tiny,
  }) : super(
         defaultValue: null,
         align: TextAlign.left,
         type: FieldType.date,
         footer: FooterType.range,
       );
}

/// Represents field double.
class FieldDouble extends Field<double> {
  FieldDouble({
    super.name,
    super.serializeName,
    super.getValueForDisplay,
    super.getValueForSerialization,
    super.defaultValue = 0.00,
    super.useAsDetailPanels,
    super.sort,
  }) : super(align: TextAlign.right, type: FieldType.numeric);
}

/// Represents field percentage.
class FieldPercentage extends Field<double> {
  FieldPercentage({
    super.name,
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
       );
}

/// Represents field id.
class FieldId extends Field<int> {
  FieldId({super.getValueForDisplay, super.getValueForSerialization})
    : super(
        serializeName: SharedStrings.fieldId,
        useAsDetailPanels: defaultCallbackValueFalse,
        defaultValue: -1,
        columnWidth: ColumnWidth.hidden,
      );
}

/// Represents field int.
class FieldInt extends Field<int> {
  FieldInt({
    super.name,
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
  });
}

/// Represents field money.
class FieldMoney extends Field<AmountModel> {
  FieldMoney({
    super.name,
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
}

/// Represents field quantity.
class FieldQuantity extends Field<double> {
  FieldQuantity({
    super.name,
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
  });
}

/// Represents field string.
class FieldString extends Field<String> {
  FieldString({
    super.name,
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
  }) : super(defaultValue: '') {
    if (sort == null) {
      super.sort =
          (
            DataInterface a,
            DataInterface b,
            bool ascending,
          ) {
            return sortByString(
              getValueForDisplay(a),
              getValueForDisplay(b),
              ascending,
            );
          };
    }
  }
}

/// Represents fields.
class Fields<T> {
  /// Constructor
  Fields() {
    assert(T != dynamic, SharedStrings.errorTypeTCannotBeDynamic);
  }

  final FieldDefinitions definitions = <Field<dynamic>>[];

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
  Field<dynamic> getFieldByName(String name) {
    return definitions.firstWhere((Field<dynamic> field) => field.name == name);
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
      final Field<dynamic>? fieldDefinition = definitions.firstWhereOrNull(
        (Field<dynamic> field) => field.name == filter.fieldName,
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
    for (final Field<dynamic> fieldDefinition in definitions) {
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
  void setDefinitions(List<Field<dynamic>> list) {
    definitions.clear();
    for (Field<dynamic> object in list) {
      definitions.add(object);
    }
  }

  DateTime _getFieldValueAsDate(
    DataInterface objectInstance,
    Field<dynamic> fieldDefinition,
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
    Field<dynamic> fieldDefinition,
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

typedef FieldDefinitions = List<Field<dynamic>>;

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
Field<dynamic>? getFieldDefinitionByName(
  FieldDefinitions fields,
  String nameToFind,
) {
  for (final Field<dynamic> f in fields) {
    if (f.name == nameToFind) {
      return f;
    }
    if (f.serializeName == nameToFind) {
      return f;
    }
  }
  return null;
}
