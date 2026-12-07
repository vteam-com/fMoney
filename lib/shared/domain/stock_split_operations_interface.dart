import 'package:money/data/models/data_object_model.dart';

/// Stock split lookups, typed by the security [S] and stock split [SS] entities so this file never imports an entity.
abstract class StockSplitOperations<S extends DataObject, SS extends DataObject> {
  /// Returns stock splits for a security.
  List<SS> getStockSplitsForSecurity(S security);
}
