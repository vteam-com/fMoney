import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/data/models/data_mutations_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_aliases_collection.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/accounts_collection.dart';
import 'package:money/shared/domain/alias_entity.dart';
import 'package:money/shared/domain/aliases_collection.dart';
import 'package:money/shared/domain/categories_collection.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/currencies_collection.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/data_collections_registry_model.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/shared/domain/events_collection.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/investments_collection.dart';
import 'package:money/shared/domain/loan_payment_entity.dart';
import 'package:money/shared/domain/loan_payments_collection.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/online_accounts_collection.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/payees_collection.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rent_buildings_collection.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/rental_unit_entity.dart';
import 'package:money/shared/domain/rental_units_collection.dart';
import 'package:money/shared/domain/securities_collection.dart';
import 'package:money/shared/domain/splits_collection.dart';
import 'package:money/shared/domain/stock_split_entity.dart';
import 'package:money/shared/domain/stock_splits_collection.dart';
import 'package:money/shared/domain/transaction_extras_collection.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/shared/domain/transfer_linkage_service.dart';

/// A row field holding the id of another row: [owner] is the row and [field] its id field.
typedef IdReference = ({DataObject owner, Field<DataObject, int> field});

/// Represents data.
///
/// This file used to have a single monolithic `Data` class that mixed:
/// 1) collection/table wiring & dependency injection, and
/// 2) domain operations (mutations, transfers, recalculation, queries).
///
/// It is now split into two responsibilities:
/// - [DataCollections]: owns all MoneyObjects managers + table ordering + DI wiring.
/// - [Data]: the operational facade (implements [DataAbstract]) that delegates to the collections.
class Data implements DataAbstract {
  /// singleton access
  factory Data() => _instance;

  /// private constructor
  Data._internal() {
    DataAbstract.instance = this;

    // Collection/table wiring and DI live in DataCollections.
    collections = DataCollections(data: this);
    _transferLinkage = TransferLinkageService(
      collections: collections,
      notifyMutationChanged: notifyMutationChanged,
      updateAll: updateAll,
    );

    // Wire global callbacks.
    DataObject.onMutationChanged = notifyMutationChanged;
    DataObject.getCategoryName = categories.getNameFromId;
    DataObject.getCurrencyRatio = currencies.getRatioFromSymbol;
  }

  /// singleton
  static final Data _instance = Data._internal();

  /// Collection registry + dependency injection.
  late final DataCollections collections;

  /// Tables in the required load/recalc order.
  List<MoneyObjects<DataObject>> get tables => collections.tables;

  /// 1 Account Aliases
  AccountAliases get accountAliases => collections.accountAliases;

  /// 2 Accounts
  Accounts get accounts => collections.accounts;

  /// 3 Aliases of Payees
  Aliases get aliases => collections.aliases;

  /// 4 Categories of Transactions
  Categories get categories => collections.categories;

  /// 5 Currencies definitions used in the money files
  Currencies get currencies => collections.currencies;

  /// 16 Events
  Events get events => collections.events;

  /// 6 Investment transactions
  Investments get investments => collections.investments;

  /// 7
  LoanPayments get loanPayments => collections.loanPayments;

  /// 8
  OnlineAccounts get onlineAccounts => collections.onlineAccounts;

  /// 9
  Payees get payees => collections.payees;

  /// 10
  RentBuildings get rentBuildings => collections.rentBuildings;

  /// 11
  RentUnits get rentUnits => collections.rentUnits;

  /// 12
  Securities get securities => collections.securities;

  /// 13
  Splits get splits => collections.splits;

  /// 14
  StockSplits get stockSplits => collections.stockSplits;

  /// 15
  TransactionExtras get transactionExtras => collections.transactionExtras;

  /// 16 All Transactions in the Money file
  Transactions get transactions => collections.transactions;

  /// Transfer linking and potential-match lookups, delegated to keep this facade thin.
  late final TransferLinkageService _transferLinkage;

  /// Called with the number of dangling transfers found by [checkTransfers]; bound by the presentation layer.
  void Function(int danglingCount)? onDanglingTransfersFound;

  /// Checks for dangling transfers and reports them through [onDanglingTransfersFound].
  void checkTransfers() {
    final Set<Transaction> dangling = getDanglingTransfers();
    if (dangling.isNotEmpty) {
      onDanglingTransfersFound?.call(dangling.length);
    }
  }

  /// Clears all data and resets mutations.
  void clear() {
    clearExistingData();
  }

  /// Clears all existing data from all tables.
  void clearExistingData() {
    for (final MoneyObjects<DataObject> moneyObjects in tables) {
      moneyObjects.clear();
    }

    DataAccess.trackMutations.reset();
  }

  /// Close data source
  void close() {
    clearExistingData();

    DataAccess.onFileClosed();
    DataAccess.trackMutations.reset();
  }

  /// Deletes [itemsToDelete] unless some are still referenced by rows outside the batch.
  ///
  /// Returns the number of blocking references; when it is not zero nothing is deleted.
  /// Deleting a [Transaction] also deletes its investment row and splits and unlinks its
  /// transfer counterpart (the counterpart itself is kept). Deleted splits leave their parent's list.
  @override
  int deleteItems(List<DataObject> itemsToDelete) {
    final int blockingReferences = countBlockingReferences(itemsToDelete);
    if (blockingReferences > 0) {
      return blockingReferences;
    }

    for (final DataObject item in itemsToDelete) {
      if (item is Transaction) {
        _deleteTransactionDependents(item);
      }
      if (item is TransactionSplit) {
        splits.detachFromTransaction(item);
      }
      notifyMutationChanged(
        mutation: MutationType.deleted,
        moneyObject: item,
        recalculateBalances: false,
      );
    }
    updateAll();
    return 0;
  }

  /// Drops [item], added since the last save, as if it had never been added: it leaves no pending change.
  ///
  /// Used when the editor of a just-created item closes without Apply. An item already saved is deleted instead.
  void discardNewItem(DataObject item) {
    final MoneyObjects<DataObject>? collection = item.mutation == MutationType.inserted
        ? tables.firstWhereOrNull((MoneyObjects<DataObject> table) => identical(table.get(item.uniqueId), item))
        : null;
    if (collection == null) {
      deleteItems(<DataObject>[item]);
      return;
    }
    collection.removeUnsaved(item);
    DataAccess.trackMutations.increaseNumber(increaseAdded: -1);
    updateAll();
  }

  /// Deletes the investment row and splits owned by [transaction] and unlinks its transfer counterpart.
  void _deleteTransactionDependents(Transaction transaction) {
    final Investment? investment = investments.get(transaction.uniqueId);
    if (investment != null && !investment.isDeleted) {
      notifyMutationChanged(mutation: MutationType.deleted, moneyObject: investment, recalculateBalances: false);
    }
    for (final TransactionSplit split in List<TransactionSplit>.of(transaction.splits)) {
      splits.detachFromTransaction(split);
      notifyMutationChanged(mutation: MutationType.deleted, moneyObject: split, recalculateBalances: false);
    }
    _transferLinkage.unlinkTransfer(transaction);
  }

  /// Counts live rows outside [itemsToDelete] that still reference accounts, categories, payees
  /// or securities in [itemsToDelete]; other item types never block a delete.
  int countBlockingReferences(List<DataObject> itemsToDelete) {
    final Set<DataObject> batch = itemsToDelete.toSet();
    final Set<int> accountIds = _idsOf<Account>(itemsToDelete);
    final Set<int> categoryIds = _idsOf<Category>(itemsToDelete);
    final Set<int> payeeIds = _idsOf<Payee>(itemsToDelete);
    final Set<int> securityIds = _idsOf<Security>(itemsToDelete);

    /// Counts the live rows outside the batch that hold one of [ids] in at least one of [references].
    int countReferrers(Set<int> ids, Iterable<IdReference> Function() references) {
      if (ids.isEmpty) {
        return 0;
      }
      return references()
          .where((IdReference r) => ids.contains(r.field.value) && !r.owner.isDeleted && !batch.contains(r.owner))
          .map((IdReference r) => r.owner)
          .toSet()
          .length;
    }

    return countReferrers(categoryIds, categoryReferences) +
        countReferrers(payeeIds, payeeReferences) +
        countReferrers(
          categoryIds,
          () => <IdReference>[
            for (final Category category in categories.iterableList()) (owner: category, field: category.fieldParentId),
          ],
        ) +
        countReferrers(
          accountIds,
          () => <IdReference>[
            for (final Transaction t in transactions.iterableList()) (owner: t, field: t.fieldAccountId),
            for (final LoanPayment payment in loanPayments.iterableList())
              (owner: payment, field: payment.fieldAccountId),
            // Investments of live transactions are already counted through those transactions.
            for (final Investment investment in investments.iterableList())
              if (transactions.get(investment.uniqueId) case final Transaction owner when owner.isDeleted)
                (owner: investment, field: owner.fieldAccountId),
          ],
        ) +
        countReferrers(
          securityIds,
          () => <IdReference>[
            for (final Investment investment in investments.iterableList())
              (owner: investment, field: investment.fieldSecurity),
            for (final StockSplit stockSplit in stockSplits.iterableList())
              (owner: stockSplit, field: stockSplit.fieldSecurity),
          ],
        );
  }

  /// Returns every row field holding a category id: transactions (deleted ones included), split lines, the
  /// principal and interest categories of loan accounts, events and the category roles of rental buildings.
  ///
  /// Child categories are left out: they hold their parent id and are reparented rather than re-pointed.
  Iterable<IdReference> categoryReferences() sync* {
    for (final Transaction t in transactions.iterableList(includeDeleted: true)) {
      yield (owner: t, field: t.fieldCategoryId);
    }
    for (final TransactionSplit split in splits.iterableList()) {
      yield (owner: split, field: split.fieldCategoryId);
    }
    // Only loan accounts use these; other accounts carry the 0 default, which is not a real reference.
    for (final Account account in accounts.iterableList().where((Account a) => a.fieldType.value == AccountType.loan)) {
      yield (owner: account, field: account.fieldCategoryIdForPrincipal);
      yield (owner: account, field: account.fieldCategoryIdForInterest);
    }
    for (final Event event in events.iterableList()) {
      yield (owner: event, field: event.fieldCategoryId);
    }
    for (final RentBuilding building in rentBuildings.iterableList()) {
      for (final RentalCategoryRole role in RentalCategoryRole.values) {
        yield (owner: building, field: building.categoryFieldOf(role));
      }
    }
  }

  /// Returns every row field holding a payee id: transactions (deleted ones included) when [withTransactions],
  /// split lines and aliases.
  Iterable<IdReference> payeeReferences({bool withTransactions = true}) sync* {
    if (withTransactions) {
      for (final Transaction t in transactions.iterableList(includeDeleted: true)) {
        yield (owner: t, field: t.fieldPayee);
      }
    }
    for (final TransactionSplit split in splits.iterableList()) {
      yield (owner: split, field: split.fieldPayeeId);
    }
    for (final Alias alias in aliases.iterableList()) {
      yield (owner: alias, field: alias.fieldPayeeId);
    }
  }

  /// Returns the ids of the items of type [T] in [items].
  static Set<int> _idsOf<T extends DataObject>(List<DataObject> items) =>
      items.whereType<T>().map((T item) => item.uniqueId).toSet();

  /// Breaks the transfer link of [transaction], unlinking a counterpart that still points back at it.
  @override
  void unlinkTransfer(Transaction transaction) => _transferLinkage.unlinkTransfer(transaction);

  /// Returns transfers that reference deleted accounts.
  @override
  Set<Transaction> getDanglingTransfers() {
    final Set<Transaction> dangling = <Transaction>{};
    transactions.checkTransfers(dangling);
    return dangling;
  }

  /// Calculates net worth across all accounts.
  AmountModel getNetWorth() {
    final double sum = accounts.getSumOfAccountBalances();
    return AmountModel(amount: sum);
  }

  /// Finds likely disconnected transactions that could be linked as a transfer
  /// counterpart for [transaction].
  @override
  List<Transaction> findPotentialTransferMatches({
    required Transaction transaction,
    int maxDays = potentialTransferDefaultMaxDays,
    int maxResults = potentialTransferDefaultMaxResults,
  }) => _transferLinkage.findPotentialTransferMatches(
    transaction: transaction,
    maxDays: maxDays,
    maxResults: maxResults,
  );

  /// Returns true when [transaction] has at least one likely disconnected
  /// counterpart that could be linked as a transfer (cached, O(1) per call).
  @override
  bool hasPotentialTransferMatch(Transaction transaction) => _transferLinkage.hasPotentialTransferMatch(transaction);

  /// Converts two existing disconnected transactions into one linked transfer pair.
  @override
  bool convertDisconnectedTransactionsToTransfer({
    required Transaction transaction,
    required Transaction relatedTransaction,
  }) => _transferLinkage.convertDisconnectedTransactionsToTransfer(
    sourceTransaction: transaction,
    targetTransaction: relatedTransaction,
  );

  /// Ensures transfer linkage exists or updates it for the given transaction.
  @override
  void verifyApplyTransfer({
    required Transaction transaction,
    required Account? relatedAccount,
  }) => _transferLinkage.verifyApplyTransfer(transaction: transaction, relatedAccount: relatedAccount);

  /// Creates a transfer linkage between source and destination transactions.
  @override
  Transaction makeTransferLinkage({
    required Transaction transactionSource,
    required Account destinationAccount,
  }) => _transferLinkage.makeTransferLinkage(
    transactionSource: transactionSource,
    destinationAccount: destinationAccount,
  );

  /// let the app know that something has changed
  @override
  void notifyMutationChanged({
    required MutationType mutation,
    required DataObject moneyObject,
    bool recalculateBalances = true,
  }) {
    switch (mutation) {
      case MutationType.inserted:
        moneyObject.mutation = MutationType.inserted;
        DataAccess.trackMutations.increaseNumber(increaseAdded: 1);
      case MutationType.changed:
        // ensure that we only count editing once and discard if this was edited on a new inserted items
        if (moneyObject.mutation == MutationType.none) {
          moneyObject.mutation = MutationType.changed;
          DataAccess.trackMutations.increaseNumber(increaseChanged: 1);
        } else {
          DataAccess.trackMutations.setLastEditToNow();
        }
      case MutationType.none:
        // an edit brought every stored value back to the file's: a changed object is no longer changed
        if (moneyObject.mutation == MutationType.changed) {
          moneyObject.mutation = MutationType.none;
          DataAccess.trackMutations.increaseNumber(increaseChanged: -1);
        } else {
          DataAccess.trackMutations.setLastEditToNow();
        }
      case MutationType.deleted:
        // the object leaves the count of the change it had, so the counts match the tables
        final MutationType before = moneyObject.mutation;
        moneyObject.mutation = MutationType.deleted;
        DataAccess.trackMutations.increaseNumber(
          increaseAdded: before == MutationType.inserted ? -1 : 0,
          increaseChanged: before == MutationType.changed ? -1 : 0,
          increaseDeleted: before == MutationType.deleted ? 0 : 1,
        );
      default:
        break;
    }

    if (recalculateBalances) {
      updateAll();
    }
  }

  /// Counts the objects of every table that are added, changed and deleted since the last save.
  MutationCounts countMutations() {
    int count(MutationType typeOfMutation) => tables.fold(
      0,
      (int sum, MoneyObjects<DataObject> table) => sum + table.countMutated(typeOfMutation),
    );
    return (
      added: count(MutationType.inserted),
      changed: count(MutationType.changed),
      deleted: count(MutationType.deleted),
    );
  }

  /// Recalculates every table, then reports dangling transfers; used after loading and on Rebalance.
  void recalculateBalances() {
    _recalculateTables();
    checkTransfers();
  }

  /// Recalculates every table's derived values (balances, totals, cross references) in load order.
  void _recalculateTables() {
    for (final MoneyObjects<DataObject> moneyObjects in tables) {
      moneyObjects.onAllDataLoaded();
    }
  }

  /// ReBalance all objects values
  /// and Rebuild the UI
  @override
  void updateAll() {
    // Edits don't re-run the dangling-transfer check: its warning stays up until dismissed, so it would pile up.
    _recalculateTables();
    DataAccess.onDataChanged();
  }

  @override
  Payee? getPayee(int id) => payees.get(id);

  @override
  Payee? getPayeeByName(String name) => payees.getByName(name);

  @override
  Payee getOrCreatePayee(String name, {bool fireNotification = true}) =>
      payees.getOrCreate(name, fireNotification: fireNotification);

  /// Re-points everything that uses [source] to [target]: transactions, split lines, child categories,
  /// loan accounts, events and rental buildings; then deletes [source].
  ///
  /// Returns false, changing nothing, when [target] is [source] or one of its subcategories.
  @override
  bool mergeCategoryInto(Category source, Category target) {
    if (categories.isSameOrDescendantOf(target, source)) {
      return false;
    }

    for (final IdReference reference in categoryReferences().toList()) {
      if (reference.field.value == source.uniqueId) {
        reference.owner.recordEdit(() => reference.field.value = target.uniqueId);
      }
    }
    // Children keep their own subtree; reparenting renames them and marks them changed.
    for (final Category child in categories.getCategoriesWithThisParent(source.uniqueId)) {
      categories.reparentCategory(child, target);
    }

    source.stashValueBeforeEditing();
    notifyMutationChanged(mutation: MutationType.deleted, moneyObject: source, recalculateBalances: false);
    updateAll();
    return true;
  }

  /// Re-points the split lines and aliases of each payee in [fromPayeeIds] that no longer has
  /// transactions to [toPayeeId], then deletes that payee.
  @override
  void mergePayeesWithNoTransactionsInto(List<int> fromPayeeIds, int toPayeeId) {
    for (final int payeeId in fromPayeeIds) {
      final Payee? payee = payees.get(payeeId);
      if (payee == null || payee.isDeleted || payeeId == toPayeeId) {
        continue;
      }
      if (transactions.iterableList().any((Transaction t) => t.isForPayee(payeeId))) {
        continue; // still in use: a partial merge keeps this payee and its references
      }
      for (final IdReference reference in payeeReferences(withTransactions: false).toList()) {
        if (reference.field.value == payeeId) {
          reference.owner.recordEdit(() => reference.field.value = toPayeeId);
        }
      }
      payees.deleteItem(payee);
    }
  }

  /// Moves [moved] to payee [toPayeeId], deleted rows included, as pending edits, then removes the payees they came
  /// from once left without transactions (see [mergePayeesWithNoTransactionsInto]).
  ///
  /// With a [categoryId], every moved transaction takes it; without one, those without a category take the category
  /// the target payee's transactions pass on (see [getInheritedCategoryIdForPayee]).
  @override
  void moveTransactionsToPayee(List<Transaction> moved, int toPayeeId, {int? categoryId}) =>
      _moveTransactionsToPayee(moved, toPayeeId, categoryId, <int>{});

  /// Merges the payees in [fromPayeeIds] into [toPayeeId]: moves their transactions, deleted rows included, then
  /// removes each emptied payee after re-pointing its split lines and aliases. Returns how many transactions moved.
  int mergePayeesInto(List<int> fromPayeeIds, int toPayeeId) {
    final List<Transaction> moved = transactions.ofPayees(fromPayeeIds);
    // Payees with only split lines or aliases have no transaction to move, but are merged too.
    _moveTransactionsToPayee(moved, toPayeeId, null, fromPayeeIds.toSet());
    return moved.length;
  }

  /// Moves [moved] to [toPayeeId] (see [moveTransactionsToPayee]), then merges the payees in [fromPayeeIds] and those
  /// the moved transactions came from into [toPayeeId].
  void _moveTransactionsToPayee(List<Transaction> moved, int toPayeeId, int? categoryId, Set<int> fromPayeeIds) {
    final int? blankCategoryFill = categoryId == null ? getInheritedCategoryIdForPayee(toPayeeId) : null;
    for (final Transaction t in moved) {
      fromPayeeIds.add(t.fieldPayee.value);
      t.recordEdit(() {
        // Keeps the current payee as the original bank text, so merging payees never loses that text.
        t.stashOriginalPayee();
        t.fieldPayee.value = toPayeeId;
        if (categoryId != null) {
          t.fieldCategoryId.value = categoryId;
        } else if (blankCategoryFill != null && t.fieldCategoryId.value == unsetId) {
          t.fieldCategoryId.value = blankCategoryFill;
        }
      });
    }
    mergePayeesWithNoTransactionsInto(fromPayeeIds.toList(), toPayeeId);
    updateAll();
  }

  /// The transactions an alias can rename: all but transfers, which aliases leave alone.
  Iterable<Transaction> aliasableTransactions() =>
      transactions.iterableList().where((Transaction transaction) => !transaction.isTransfer);

  /// The transactions [applyAlias] would point at [alias]'s payee: the non-transfers it matches that
  /// have another payee.
  Iterable<Transaction> transactionsRenamedBy(Alias alias) => aliasableTransactions().where(
    (Transaction t) => t.fieldPayee.value != alias.fieldPayeeId.value && Aliases.matchesTransaction(alias, t),
  );

  /// Points every non-transfer transaction and split line that [alias] matches at the alias payee,
  /// and returns how many changed. A transaction matches on its original bank text or its payee name.
  int applyAlias(Alias alias) {
    final int toPayeeId = alias.fieldPayeeId.value;
    if (payees.get(toPayeeId) == null) {
      return 0;
    }
    int count = 0;
    for (final Transaction t in transactionsRenamedBy(alias).toList()) {
      t.recordEdit(() {
        t.stashOriginalPayee();
        t.fieldPayee.value = toPayeeId;
        t.applyCategoryFromPayeeHistory();
      });
      count++;
    }
    for (final TransactionSplit split in splits.iterableList()) {
      if (split.fieldPayeeId.value != toPayeeId &&
          split.fieldTransferId.value == -1 &&
          alias.isMatch(getPayeeName(split.fieldPayeeId.value))) {
        split.recordEdit(() => split.fieldPayeeId.value = toPayeeId);
        count++;
      }
    }
    return count;
  }

  @override
  String getPayeeName(int id) => payees.getNameFromId(id);

  @override
  List<String> getPayeeNamesSorted() => payees.getSortedPayeeNames();

  // Accounts
  @override
  Account? getAccount(int id) => accounts.get(id);

  @override
  String getAccountName(int id) => accounts.getNameFromId(id);

  @override
  Account? getAccountByName(String name) => accounts.getByName(name);

  @override
  List<String> getAccountNamesSorted() => accounts.getSortedAccountNames();

  @override
  Iterable<Account> getAccounts() => accounts.iterableList();

  @override
  Account addNewAccount(String name) => accounts.addNewAccount(name);

  @override
  bool isAccountAsset(int id) {
    final Account? a = accounts.get(id);
    if (a != null) {
      return a.isAssetAccount;
    }
    return false;
  }

  // Aliases
  @override
  Payee? findOrCreateNewPayee(String name, {bool fireNotification = true}) =>
      aliases.findOrCreateNewPayee(name, fireNotification: fireNotification);

  @override
  String getCategoryNameFromId(int id) => categories.getNameFromId(id);

  @override
  Category? getCategory(int id) => categories.get(id);

  @override
  Category? getCategoryByName(String name) => categories.getByName(name);

  @override
  bool isCategoryExpense(int id) => categories.isCategoryAnExpense(id);

  @override
  bool isCategoryIncome(int id) => categories.isCategoryAnIncome(id);

  @override
  String getSecuritySymbolFromId(int id) => securities.getSymbolFromId(id);

  @override
  Security? getSecurity(int id) => securities.get(id);

  @override
  Security? getSecurityBySymbol(String symbol) => securities.getBySymbol(symbol);

  @override
  int? getCategoryIdFromName(String name) => categories.getIdByName(name);

  @override
  List<String> getCategoriesAsStrings() => categories.getCategoriesAsStrings();

  @override
  bool isSplitCategoryId(int id) => categories.isSplitCategoryId(id);

  @override
  Iterable<Category> getCategories() => categories.iterableList();

  @override
  Category ensureCategoryExists({required String name, CategoryType? overrideTypeOfParent}) =>
      categories.ensureAncestorExist(name: name, overrideTypeOfParent: overrideTypeOfParent);

  @override
  bool reparentCategory(Category category, Category newParent) => categories.reparentCategory(category, newParent);

  @override
  int? getInheritedCategoryIdForPayee(int payeeId) {
    final Map<int, int> categoryCounts = getCategoryCountsForPayee(payeeId);
    return categoryCounts.length == 1 ? categoryCounts.keys.first : null;
  }

  @override
  Map<int, int> getCategoryCountsForPayee(int payeeId) {
    if (payeeId == unsetId) {
      return <int, int>{};
    }
    final Map<int, int> countByCategoryId = countBy(
      transactions.iterableList().where(
        (Transaction t) =>
            t.isForPayee(payeeId) &&
            t.fieldCategoryId.value != unsetId &&
            !categories.isSplitCategoryId(t.fieldCategoryId.value),
      ),
      (Transaction t) => t.fieldCategoryId.value,
    );
    final List<int> mostUsedFirst = countByCategoryId.keys.toList()
      ..sort((int a, int b) => countByCategoryId[b]!.compareTo(countByCategoryId[a]!));
    return <int, int>{for (final int id in mostUsedFirst) id: countByCategoryId[id]!};
  }

  @override
  List<int> getCategoryTreeIds(int categoryId) => categories.getTreeIds(categoryId);

  @override
  List<Category> getCategoryAncestors(Category category) => categories.ancestorsOf(category);

  @override
  void appendNewCategory(Category category) => categories.appendNewMoneyObject(category);

  @override
  List<StockSplit> getStockSplitsForSecurity(Security security) => stockSplits.getStockSplitsForSecurity(security);

  @override
  List<LoanPayment> getLoanPayments() => loanPayments.iterableList().toList();

  @override
  Investment? getInvestment(int id) => investments.get(id);

  @override
  List<Investment> getInvestments() => investments.iterableList().toList();

  @override
  Transaction? getTransaction(int id) => transactions.get(id);

  @override
  Iterable<Transaction> getTransactions({bool includeDeleted = false}) =>
      transactions.iterableList(includeDeleted: includeDeleted);

  @override
  void appendNewTransaction(Transaction t, {bool fireNotification = true}) =>
      transactions.appendNewMoneyObject(t, fireNotification: fireNotification);

  @override
  List<Transaction> getTransactionsFlattenSplits({bool Function(Transaction)? whereClause}) =>
      transactions.getListFlattenSplits(whereClause: (Transaction t) => whereClause == null || whereClause(t));

  @override
  void changeCategory(Transaction t, int categoryId) => Transaction.changeCategory(t, categoryId);

  @override
  void changeCategoryFromCategoryName(Transaction t, String categoryName) {
    final int categoryId = getCategoryIdFromName(categoryName) ?? -1;
    if (categoryId != -1) {
      Transaction.changeCategory(t, categoryId);
    }
  }

  @override
  double getSplitRatioForSecurityBeforeDate(int securityId, DateTime date) {
    final Security? security = securities.get(securityId);
    if (security == null || security.isDeleted) {
      return 1.0;
    }
    final List<StockSplit> splits = stockSplits.getStockSplitsForSecurity(security);
    double ratio = 1.0;
    for (final StockSplit split in splits) {
      if (date.isBefore(split.fieldDate.value!) &&
          split.fieldDenominator.value != 0 &&
          split.fieldNumerator.value != 0) {
        ratio *= split.fieldNumerator.value / split.fieldDenominator.value;
      }
    }
    return ratio;
  }

  @override
  List<RentUnit> getRentUnits() => rentUnits.iterableList().toList();

  @override
  Iterable<DateTime> getEventDates() {
    return events.iterableList().map((Event event) => event.fieldDateBegin.value!);
  }
}
