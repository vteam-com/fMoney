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
  danglingTransfer(SuggestionGroup.transfers),

  /// Regular transactions whose payee or memo was usually recorded as a transfer to another account; those with a
  /// category also repeat the amount of those transfers.
  usualTransfer(SuggestionGroup.transfers),

  /// Transfers of a payee or memo paid to two accounts the same day, recorded both to one: one belongs to the other.
  misdirectedTransfer(SuggestionGroup.transfers),

  /// Uncategorized payments that each pay off a credit card's balance, as an automatic payment of its statement does,
  /// recorded as regular transactions instead of transfers to the card.
  cardPayment(SuggestionGroup.transfers),

  /// A credit card left owing a balance that the first payment of another card in the same currency also pays: the
  /// balance moved to the card that replaced it, without a transfer recording it.
  cardBalanceTransfer(SuggestionGroup.statements),

  /// Transactions imported twice: each has the same bank id and amount as an earlier one of its account.
  duplicateImport(SuggestionGroup.statements);

  const SuggestionKind(this.group);

  /// Group the suggestion is listed under.
  final SuggestionGroup group;
}
