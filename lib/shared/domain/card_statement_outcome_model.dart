/// How a credit card statement ended: see `CardStatement`.
enum CardStatementOutcome {
  /// A payment paid the statement balance exactly.
  paid,

  /// A payment followed, but it does not match the statement balance: missing or extra transactions.
  mismatched,

  /// No payment followed for more than a statement cycle, and the card still owes money.
  unpaid,
}
