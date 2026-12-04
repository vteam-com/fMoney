/// What a Sankey node stands for; decides its color and what clicking it does.
enum SankeyEntryKind {
  /// A category (or a category branch) of income or expense.
  category,

  /// A category whose money in comes mostly from investment or saving categories.
  investment,

  /// Transactions that have no category.
  uncategorized,

  /// Several small categories folded into one node.
  other,

  /// A group of accounts the saved money went to, or was drawn from.
  destination,

  /// One of the center totals: incomes, expenses, or saved/overspent.
  total,
}
