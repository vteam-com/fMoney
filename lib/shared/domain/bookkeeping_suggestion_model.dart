import 'package:money/data/models/account_types_enum.dart';
import 'package:money/shared/domain/account_entity.dart';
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
    this.pairs = const <Transfer>[],
    this.suggestedAccount,
    this.suggestedAccountType = AccountType.asset,
  });

  /// Total money involved, as a positive amount.
  final double amount;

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

  /// For [SuggestionKind.wealthMovement]: an existing account the transactions likely belong to.
  final Account? suggestedAccount;

  /// For [SuggestionKind.wealthMovement]: the type of account to create when none exists.
  final AccountType suggestedAccountType;

  /// Transactions involved, oldest first.
  final List<Transaction> transactions;
}
