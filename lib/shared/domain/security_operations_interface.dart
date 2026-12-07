import 'package:money/data/models/data_object_model.dart';

/// Security lookups, typed by the security entity [S] so this file never imports an entity.
abstract class SecurityOperations<S extends DataObject> {
  /// Returns the security symbol for a security ID.
  String getSecuritySymbolFromId(int id);

  /// Returns a security by ID.
  S? getSecurity(int id);

  /// Returns a security by symbol.
  S? getSecurityBySymbol(String symbol);

  /// Returns the split ratio for a security before a date.
  double getSplitRatioForSecurityBeforeDate(int securityId, DateTime date);
}
