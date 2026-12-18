/// Group a bookkeeping suggestion is listed under in the Assistant.
enum SuggestionGroup {
  /// Money recorded as income or expense that moves wealth to or from an asset or loan account.
  assetsAndLoans,

  /// Pairs that should be linked as one transfer, and broken or missing transfers.
  transfers,

  /// Missing categories, and categories with a wrong place or no type.
  categories,

  /// What keeps statements from balancing: transactions imported twice, a balance left on a replaced card. The
  /// Assistant lists them with the statement gaps.
  statements,
}
