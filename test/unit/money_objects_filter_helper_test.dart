import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/shared/presentation/helpers/money_objects_filter_helper.dart';

/// Row holding one quantity [units].
class _Row extends DataObject {
  /// Creates a row holding [units].
  _Row(this.units);

  final double units;
  int _id = -1;

  @override
  int get uniqueId => _id;

  @override
  set uniqueId(int value) => _id = value;
}

void main() {
  test('quantity filter values keep the decimals the cells show', () {
    final Field<dynamic> units = Field<dynamic>(
      type: FieldType.quantity,
      name: 'Units',
      defaultValue: 0.0,
      getValueForDisplay: (dynamic row) => (row as _Row).units,
    );

    expect(collectUniqueNumericValues(<DataObject>[_Row(0.123), _Row(0.124), _Row(2)], units), <String>[
      '0.123',
      '0.124',
      '2',
    ]);
  });
}
