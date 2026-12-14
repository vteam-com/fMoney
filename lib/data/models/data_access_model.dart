import 'package:money/data/models/data_mutations_model.dart';

/// Represents data access.
class DataAccess {
  // breaking dependency with DataController
  static late DataMutations trackMutations;
  static late void Function() onDataChanged;
  static late void Function() onFileClosed;
}
