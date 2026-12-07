import 'package:money/data/models/data_object_model.dart';

/// Investment lookups, typed by the investment entity [I] so this file never imports an entity.
abstract class InvestmentOperations<I extends DataObject> {
  /// Returns an investment by ID.
  I? getInvestment(int id);

  /// Returns all investments.
  List<I> getInvestments();
}
