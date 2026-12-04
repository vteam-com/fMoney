/// Which bookkeeping rule produced a suggestion.
enum SuggestionKind {
  /// Large amounts in income or expense categories that look like buying or selling something owned, or a loan.
  wealthMovement,

  /// Pairs of transactions in two accounts that look like the two sides of one transfer.
  unlinkedTransfer,
}
