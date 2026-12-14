import 'package:money/data/models/data_mutations_model.dart';

/// Represents data access.
class DataAccess {
  // breaking dependency with DataController, which replaces these defaults when it is created

  /// Counts the unsaved changes; a standalone tracker until a data file controller supplies its own.
  static DataMutations trackMutations = DataMutations();

  /// Called after the data changed; does nothing until a data file controller is created.
  static void Function() onDataChanged = () {};

  /// Called when the data file is closed; does nothing until a data file controller is created.
  static void Function() onFileClosed = () {};
}
