import 'package:money/data/models/data_object_model.dart';

/// Account lookups, typed by the account entity [A] so this file never imports an entity.
abstract class AccountOperations<A extends DataObject> {
  /// Returns an account by ID.
  A? getAccount(int id);

  /// Returns the name of an account by ID.
  String getAccountName(int id);

  /// Returns true if the account is an asset type.
  bool isAccountAsset(int id);

  /// Returns an account by its name.
  A? getAccountByName(String name);

  /// Returns all account names sorted.
  List<String> getAccountNamesSorted();

  /// Returns the accounts that are not deleted.
  Iterable<A> getAccounts();

  /// Adds an open account named [name], made unique, as a pending edit, and returns it.
  A addNewAccount(String name);
}
