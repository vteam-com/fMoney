import 'package:collection/collection.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/field_model.dart';

/// Most values of one column filter listed by [describeActiveFilters].
const int _maxDescribedFilterValues = 10;

/// Returns the active filters, one per line: the quoted [filterByText], then each column filter of
/// [filterByFieldsValue] as its field name and values (a date range as "from - to"), long lists shortened.
String describeActiveFilters(String filterByText, FieldFilters filterByFieldsValue) {
  final List<String> lines = <String>[
    if (filterByText.isNotEmpty) '"$filterByText"',
    for (final FieldFilter filter in filterByFieldsValue.list) '${filter.fieldName}: ${_describeFilterValues(filter)}',
  ];
  return lines.join('\n');
}

/// Returns the values of [filter], at most [_maxDescribedFilterValues] of them followed by the count left out.
String _describeFilterValues(FieldFilter filter) {
  if (filter.byDateRange) {
    return filter.strings.join(' - ');
  }
  final int hidden = filter.strings.length - _maxDescribedFilterValues;
  final String shown = filter.strings.take(_maxDescribedFilterValues).join(', ');
  return hidden > 0 ? '$shown, +$hidden' : shown;
}

/// Returns the first selected item ID from [selectedIds], or null when empty.
int? getFirstSelectedMoneyObjectId(List<int> selectedIds) {
  return selectedIds.firstOrNull;
}

/// Returns the first selected data object from [list] for the given [selectedIds].
T? getFirstSelectedMoneyObject<T extends DataObject>(
  List<int> selectedIds,
  List<DataObject> list,
) {
  final int? firstId = getFirstSelectedMoneyObjectId(selectedIds);
  if (firstId == null) {
    return null;
  }

  return list.firstWhereOrNull(
    (DataObject moneyObject) => moneyObject.uniqueId == firstId,
  ) as T?;
}

/// Returns selected data objects from [list] matching [selectedIds].
List<DataObject> getSelectedMoneyObjectsFromIds(
  List<int> selectedIds,
  List<DataObject> list,
) {
  if (selectedIds.isEmpty) {
    return <DataObject>[];
  }

  final Set<int> selectedIdsSet = selectedIds.toSet();
  return list
      .where(
        (DataObject moneyObject) => selectedIdsSet.contains(moneyObject.uniqueId),
      )
      .toList();
}

/// Returns true if [instance] matches the current text filter, looked for in [fieldToDisplay], and column
/// filters, matched against [fieldsForColumnFilters] (also [fieldToDisplay] when not given).
bool isMoneyObjectMatchingFilters({
  required bool areFiltersOn,
  required Fields<DataObject> fieldToDisplay,
  required DataInterface instance,
  required String filterByText,
  required FieldFilters filterByFieldsValue,
  Fields<DataObject>? fieldsForColumnFilters,
}) {
  if (!areFiltersOn) {
    return true;
  }
  if (fieldsForColumnFilters == null) {
    return fieldToDisplay.applyFilters(instance, filterByText, filterByFieldsValue);
  }
  return fieldToDisplay.applyFilters(instance, filterByText, FieldFilters()) &&
      fieldsForColumnFilters.isMatchingColumnFiltering(instance, filterByFieldsValue);
}

/// Returns the first element of type [T] in [listOfItems] matching the first selected ID.
T? getMoneyObjectFromFirstSelectedIdInList<T>(
  List<int> selectedIds,
  List<dynamic> listOfItems,
) {
  if (selectedIds.isEmpty) {
    return null;
  }

  final int id = selectedIds.first;
  return listOfItems.firstWhereOrNull(
    (dynamic element) => (element as DataObject).uniqueId == id,
  ) as T?;
}
