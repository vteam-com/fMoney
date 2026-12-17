import 'package:money/data/models/data_object_model.dart';

/// Transaction lookups, categorization and transfer linking, typed by the transaction entity [T]
/// so this file never imports an entity.
abstract class TransactionOperations<T extends DataObject> {
  /// Returns a transaction by ID.
  T? getTransaction(int id);

  /// Returns all transactions.
  Iterable<T> getTransactions({bool includeDeleted = false});

  /// Appends a new transaction with optional notification.
  void appendNewTransaction(T transaction, {bool fireNotification = true});

  /// Returns transactions with splits flattened.
  List<T> getTransactionsFlattenSplits({bool Function(T)? whereClause});

  /// Changes the category for a transaction.
  void changeCategory(T transaction, int categoryId);

  /// Moves [moved] to payee [toPayeeId] as pending edits, setting their category to [categoryId] when given, then
  /// removes the payees they came from once left without transactions.
  void moveTransactionsToPayee(List<T> moved, int toPayeeId, {int? categoryId});

  /// Changes the category for a transaction by category name.
  void changeCategoryFromCategoryName(T transaction, String categoryName);

  /// Finds likely disconnected transfer counterparts for a transaction.
  List<T> findPotentialTransferMatches({
    required T transaction,
    int maxDays,
    int maxResults,
  });

  /// Returns true when a transaction has at least one likely disconnected
  /// transfer counterpart; cached per data version so it is cheap per row.
  bool hasPotentialTransferMatch(T transaction);

  /// Returns the transfers whose other side is missing or points elsewhere.
  Set<T> getDanglingTransfers();

  /// Breaks the transfer link of [transaction], unlinking a counterpart that still points back at it.
  void unlinkTransfer(T transaction);

  /// Converts two existing disconnected transactions into a linked transfer pair.
  bool convertDisconnectedTransactionsToTransfer({
    required T transaction,
    required T relatedTransaction,
  });
}
