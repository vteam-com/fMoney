import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';

/// A [DataObject] whose [uniqueId] is the value of its [fieldId], stored in the `Id` column.
///
/// [T] is the entity class itself, so the id field's callbacks receive the entity, typed.
abstract class IdEntity<T extends IdEntity<T>> extends DataObject {
  /// Creates the entity with an unset id.
  IdEntity();

  /// The id of this entity, see [uniqueId].
  final FieldId<T> fieldId = FieldId<T>();

  @override
  int get uniqueId => fieldId.value;

  @override
  set uniqueId(int value) => fieldId.value = value;
}
