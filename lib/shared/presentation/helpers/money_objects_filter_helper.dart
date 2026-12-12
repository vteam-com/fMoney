import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/string_helper.dart';

/// Returns the unique [toText] values of [data] in first-seen order, or sorted (by [compare] when given) when [sort] is true.
List<String> _collectUniqueValues(
  List<DataObject> data,
  String Function(DataObject item) toText, {
  bool sort = false,
  Comparator<String>? compare,
}) {
  final List<String> values = <String>{for (final DataObject item in data) toText(item)}.toList();
  if (sort) {
    values.sort(compare);
  }
  return values;
}

/// Builds a unique string list for text-like field values.
List<String> collectUniqueStringValues(
  List<DataObject> data,
  AnyField field,
) => _collectUniqueValues(data, (DataObject item) => field.getValueForDisplay(item).toString());

/// Builds a sorted unique list for date field values.
List<String> collectUniqueDateValues(
  List<DataObject> data,
  AnyField field,
) => _collectUniqueValues(
  data,
  (DataObject item) => dateToString(field.getValueForDisplay(item) as DateTime?),
  sort: true,
);

/// Builds a numerically sorted unique list for numeric field values.
List<String> collectUniqueNumericValues(
  List<DataObject> data,
  AnyField field,
) => _collectUniqueValues(
  data,
  (DataObject item) => field.type.formatValue((field.getValueForDisplay(item) as num).toDouble()),
  sort: true,
  compare: compareStringsAsAmount,
);

/// Builds a sorted unique list for widget-readable field values.
List<String> collectUniqueWidgetValues(
  List<DataObject> data,
  AnyField field,
) => _collectUniqueValues(data, field.getReadableValue, sort: true);
