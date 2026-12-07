import 'package:money/data/models/data_object_model.dart';

/// Rental unit lookups, typed by the rental unit entity [R] so this file never imports an entity.
abstract class RentUnitOperations<R extends DataObject> {
  /// Returns rent units.
  List<R> getRentUnits();
}
