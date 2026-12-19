import 'package:money/data/models/data_object_model.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';

/// The objects of one table that have the same kind of pending change, such as the transactions added.
class MutationGroup {
  /// Creates the group of [objects] from [collection], shown under [title].
  const MutationGroup({required this.title, required this.objects, required this.collection});

  /// The collection [objects] belong to, which rebuilds an object as it was before its changes.
  final MoneyObjects<DataObject> collection;

  /// The changed objects.
  final List<DataObject> objects;

  /// The translated name of the table, such as "Transactions".
  final String title;
}
