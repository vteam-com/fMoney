/// What is missing in a stretch of an account's history: see [StatementGap].
enum StatementGapKind {
  /// No transaction at all, in an account that has some nearly every month: a statement was never downloaded.
  noTransactions,

  /// Transactions but no reconciled statement, for longer than the account is usually reconciled.
  notReconciled,
}
