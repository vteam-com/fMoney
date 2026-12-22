import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';

/// One finding of a bookkeeping rule: what looks wrong, the transactions involved and what a fix needs.
class BookkeepingSuggestion {
  /// Creates a finding of [kind] about [subject] covering [transactions].
  const BookkeepingSuggestion({
    required this.kind,
    required this.severity,
    required this.key,
    required this.subject,
    required this.transactions,
    required this.amount,
    this.categories = const <Category>[],
    this.pairs = const <Transfer>[],
    this.suggestedCategory,
    this.suggestedTypes = const <int, CategoryType>{},
    this.suggestedAccount,
    this.suggestedAccountType = AccountType.asset,
    this.accounts = const <Account>[],
    this.transfer,
    this.keptPayments = const <int, Transaction>{},
  });

  /// Creates a finding of [kind] about [subject] covering [transactions], sorted oldest first, keyed by them
  /// ([suggestionKeyOf]) and involving the sum of their absolute amounts. Findings keyed or summed otherwise use the
  /// default constructor.
  BookkeepingSuggestion.forTransactions({
    required this.kind,
    required this.severity,
    required this.subject,
    required List<Transaction> transactions,
    this.suggestedCategory,
    this.suggestedAccount,
    this.suggestedAccountType = AccountType.asset,
    this.accounts = const <Account>[],
    this.keptPayments = const <int, Transaction>{},
  }) : key = suggestionKeyOf(kind, transactions),
       transactions = sortOldestFirst(transactions),
       amount = sumOfAbsoluteAmounts(transactions),
       categories = const <Category>[],
       pairs = const <Transfer>[],
       suggestedTypes = const <int, CategoryType>{},
       transfer = null;

  /// For [SuggestionKind.usualTransfer]: the accounts the transfers of the same payee or memo went to, the suggested
  /// one first, then the most used; the transactions belong to one of them. For [SuggestionKind.cardBalanceTransfer]:
  /// the card left owing, then the card that replaced it. For [SuggestionKind.duplicateImport]: the account of the
  /// copies. For [SuggestionKind.misdirectedTransfer]: the account the transfers belong to.
  final List<Account> accounts;

  /// Total money involved, as a positive amount.
  final double amount;

  /// For the category rules: the categories to fix.
  final List<Category> categories;

  /// For [SuggestionKind.misdirectedTransfer]: by the id of each transaction, the other payment of its day to the same
  /// account, the one that pays that account's statement and stays.
  final Map<int, Transaction> keptPayments;

  /// Stable identity of this finding, used to remember that the user dismissed it.
  final String key;

  /// Rule that produced the finding.
  final SuggestionKind kind;

  /// For [SuggestionKind.unlinkedTransfer]: the transaction pairs to link.
  final List<Transfer> pairs;

  /// How strongly it should be acted on.
  final SuggestionSeverity severity;

  /// What the finding is about: a category branch name, or the two accounts of the transfers.
  final String subject;

  /// For [SuggestionKind.uncategorized]: the category the payee usually has.
  final Category? suggestedCategory;

  /// For [SuggestionKind.untypedCategory]: the type to give each category, by category id.
  final Map<int, CategoryType> suggestedTypes;

  /// For [SuggestionKind.wealthMovement]: an existing account the transactions likely belong to. For
  /// [SuggestionKind.usualTransfer]: the account the transactions go to, or null when it cannot be told and the user
  /// picks. For [SuggestionKind.cardPayment]: the card the payments pay. For [SuggestionKind.misdirectedTransfer]: the
  /// account the transfers belong to. For [SuggestionKind.cardBalanceTransfer]: the card that replaced the one left
  /// owing.
  final Account? suggestedAccount;

  /// For [SuggestionKind.wealthMovement]: the type of account to create when none exists.
  final AccountType suggestedAccountType;

  /// For [SuggestionKind.cardBalanceTransfer]: the transfer to record in the card left owing, from the card that
  /// replaced it: its day, the first the new card was used, and its amount, which pays off the balance left.
  final ({DateTime date, double amount})? transfer;

  /// Transactions involved, oldest first.
  final List<Transaction> transactions;
}
