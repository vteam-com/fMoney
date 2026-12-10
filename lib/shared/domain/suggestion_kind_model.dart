import 'package:money/shared/domain/suggestion_group_model.dart';

/// Which bookkeeping rule produced a suggestion, and the group it is listed under.
enum SuggestionKind {
  /// Large amounts in income or expense categories that look like buying or selling something owned, or a loan.
  wealthMovement(SuggestionGroup.assetsAndLoans),

  /// Pairs of transactions in two accounts that look like the two sides of one transfer.
  unlinkedTransfer(SuggestionGroup.transfers),

  /// Uncategorized transactions whose payee usually has a category.
  uncategorized(SuggestionGroup.categories),

  /// Categories named with a full path, such as `House:Bills`, but not attached to their parent.
  parentlessCategory(SuggestionGroup.categories),

  /// Categories used by transactions but typed neither income nor expense.
  untypedCategory(SuggestionGroup.categories),

  /// Transfers whose other side is missing or points elsewhere.
  danglingTransfer(SuggestionGroup.transfers);

  const SuggestionKind(this.group);

  /// Group the suggestion is listed under.
  final SuggestionGroup group;
}
