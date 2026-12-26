// ignore: fcheck_layers
// Layers: helpers split out of Transaction, which imports them back.
import 'package:money/data/helpers/investment_type_helper.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/investment_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';

const int _transactionZeroInt = 0;
const double _transactionZeroDouble = 0.0;

/// Checks transfer linkage consistency and adds invalid transactions to [dangling].
void transactionCheckTransfers(Transaction transaction, Set<Transaction> dangling) {
  final Transfer? transfer = transaction.instanceOfTransfer;
  if (transaction.fieldTransfer.value != unsetId && transfer == null) {
    dangling.add(transaction);
  }

  if (transfer != null) {
    final Transaction other = transfer.relatedTransaction!;
    if (other.isSplit) {
      // Intentionally ignored: split transfer dangling auto-fix logic is not implemented.
    } else {
      if (other.instanceOfTransfer == null || other.instanceOfTransfer!.relatedTransaction != transaction) {
        dangling.add(transaction);
      } else if (other.fieldTransfer.value != transaction.uniqueId) {
        dangling.add(transaction);
      }
    }
  }
}

/// Converts [nativeValue] into normalized currency using transaction account ratio.
double transactionGetNormalizedAmount(Transaction transaction, double nativeValue) {
  final Account? account = transaction.instanceOfAccount;
  return account == null ? nativeValue : account.toNormalized(nativeValue);
}

/// Returns existing investment for a transaction or creates a default one.
Investment transactionGetOrCreateInvestment(Transaction transaction) {
  final TransactionData data = transaction.data;
  return transaction.instanceOfInvestment ??=
      data.getInvestment(transaction.uniqueId) ??
      Investment(
        id: transaction.uniqueId,
        security: unsetId,
        unitPrice: _transactionZeroDouble,
        units: _transactionZeroDouble,
        investmentType: _transactionZeroInt,
        tradeType: _transactionZeroInt,
        data: data,
      );
}

/// Returns payee text or transfer caption for [transaction].
String transactionGetPayeeOrTransferCaption(
  Transaction transaction, {
  required bool showAccount,
}) {
  final Investment? investment = transaction.instanceOfInvestment;
  final double amount = transaction.fieldAmount.value.asDouble();

  bool isFrom = false;
  String displayName = '';
  if (transaction.isTransfer) {
    // money tells the direction; only shares moved without money need the investment's type, as every transaction of
    // an investment account has an investment, "Add" by default
    isFrom = amount == _transactionZeroDouble
        ? investment?.fieldInvestmentType.value == InvestmentType.add.index
        : amount > _transactionZeroDouble;

    return transactionGetTransferCaption(
      transaction,
      transaction.instanceOfTransfer?.receiverAccount,
      isFrom,
      showAccount: showAccount,
    );
  } else {
    displayName = transaction.data.getPayeeName(transaction.fieldPayee.value);
  }
  return displayName.isEmpty ? SharedDomainStrings.domainString007 : displayName;
}

/// Builds transfer caption text for [transaction] and [relatedAccount].
String transactionGetTransferCaption(
  Transaction transaction,
  Account? relatedAccount,
  bool isFrom, {
  required bool showAccount,
}) {
  String caption = showAccount ? transaction.accountName : SharedDomainStrings.domainString144;
  final String arrowDirection = isFrom ? ' <- ' : ' -> ';
  caption += arrowDirection;
  caption += transactionRelatedAccountName(relatedAccount);
  return caption;
}

/// Returns formatted account name for [relatedAccount].
String transactionRelatedAccountName(Account? relatedAccount) {
  if (relatedAccount == null) {
    return SharedDomainStrings.domainString006;
  }
  String name = '';

  if (relatedAccount.isClosed()) {
    name += 'Closed-Account: ';
  }
  return name + relatedAccount.fieldName.value;
}

/// Stores original payee text if no original payee has been captured yet.
void transactionStashOriginalPayee(Transaction transaction) {
  if (transaction.fieldOriginalPayee.value.isEmpty) {
    transaction.fieldOriginalPayee.value = transaction.getPayeeOrTransferCaption();
  }
}

/// Returns one-line description combining payee/transfer and category.
String transactionOneLinePayeeAndDescription(Transaction transaction) {
  String description = transaction.getPayeeOrTransferCaption(showAccount: true);
  if (transaction.categoryName.isNotEmpty) {
    description += ' | ${transaction.categoryName}';
  }
  return description;
}

/// Returns true when transaction category or split category matches any target.
bool transactionIsMatchingAnyOfTheseCategories(
  Transaction transaction,
  List<int> categoriesToMatch,
) {
  // A split transaction also matches on its own category.
  return categoriesToMatch.contains(transaction.fieldCategoryId.value) ||
      transaction.categoryLines.any(
        (CategoryLine line) => categoriesToMatch.contains(line.categoryId),
      );
}

/// Links [transaction] and [relatedTransaction] as a transfer pair: each side caches its own [Transfer]
/// whose source is itself and whose related transaction is the other side.
void transactionLinkTransferPair(Transaction transaction, Transaction relatedTransaction) {
  transaction.cachedTransfer = Transfer(
    id: _transactionZeroInt,
    source: transaction,
    relatedTransaction: relatedTransaction,
    isOrphan: false,
  );
  relatedTransaction.cachedTransfer = Transfer(
    id: _transactionZeroInt,
    source: relatedTransaction,
    relatedTransaction: transaction,
    isOrphan: false,
  );
}

/// Lazily resolves and wires transfer linkage for a transaction.
Transfer? transactionResolveInstanceOfTransfer(Transaction transaction) {
  if (transaction.cachedTransfer == null && transaction.isTransfer) {
    final Transaction? relatedTransaction = transaction.data.getTransaction(transaction.fieldTransfer.value);
    if (relatedTransaction != null) {
      transactionLinkTransferPair(transaction, relatedTransaction);
    }
  }
  return transaction.cachedTransfer;
}

/// Sorts transactions by date and uses ID as deterministic tie-breaker.
int transactionSortByDateTime(
  Transaction a,
  Transaction b,
  bool ascending,
) {
  int result = sortByDate(a.fieldDateTime.value, b.fieldDateTime.value, ascending);
  if (result == _transactionZeroInt) {
    result = sortByValue(a.uniqueId, b.uniqueId, ascending);
  }
  return result;
}
