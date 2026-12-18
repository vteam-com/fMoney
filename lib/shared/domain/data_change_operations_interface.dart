import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';

/// Change notification and cross-table maintenance operations.
abstract class DataChangeOperations {
  /// Notifies listeners of a mutation to a money object.
  void notifyMutationChanged({
    required MutationType mutation,
    required DataObject moneyObject,
    bool recalculateBalances = true,
  });

  /// Deletes [itemsToDelete] as pending edits unless rows outside the batch still reference some of them; returns
  /// the number of those references, 0 when the items were deleted.
  int deleteItems(List<DataObject> itemsToDelete);

  /// Updates all data/collections after changes.
  void updateAll();
}
