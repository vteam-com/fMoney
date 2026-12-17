import 'package:money/data/models/data_object_model.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/money_objects_collection_base.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';

/// Represents splits.
class Splits extends MoneyObjects<TransactionSplit> {
  /// Creates the collection of the Splits table.
  Splits() : super(tableName: SharedStrings.tableSplits, displayNameKey: AppTranslationKeys.splits);

  @override
  void appendMoneyObject(TransactionSplit moneyObject) {
    super.appendMoneyObject(moneyObject);

    // Attach the split back to the their  container Transaction
    final Transaction? containerTransaction = data.getTransaction(moneyObject.fieldTransactionId.value);
    if (containerTransaction != null) {
      containerTransaction.splits.add(moneyObject);
    }
  }

  /// Gives a new split an id unique within its parent transaction, since splits are keyed by (Transaction, Id).
  @override
  int nextIdFor(TransactionSplit item) => getNextSplitIdForTransaction(item.fieldTransactionId.value);

  /// Returns the next split id for [transactionId]: one more than its highest existing split id.
  int getNextSplitIdForTransaction(int transactionId) {
    int maxId = -1;
    for (final TransactionSplit split in iterableList(includeDeleted: true)) {
      if (split.fieldTransactionId.value == transactionId && split.uniqueId > maxId) {
        maxId = split.uniqueId;
      }
    }
    return maxId + 1;
  }

  /// Marks [itemToDelete] deleted and removes it from its parent transaction's split list.
  @override
  void deleteItem(TransactionSplit itemToDelete) {
    detachFromTransaction(itemToDelete);
    super.deleteItem(itemToDelete);
  }

  /// Removes [split] from its parent transaction's split list so it is no longer shown or counted.
  void detachFromTransaction(TransactionSplit split) {
    final DataObject? containerTransaction = data.getTransaction(split.fieldTransactionId.value);
    if (containerTransaction is Transaction) {
      containerTransaction.splits.remove(split);
    }
  }

  @override
  TransactionSplit instanceFromJson(MyJson json) => TransactionSplit.fromJson(json, data);
}
