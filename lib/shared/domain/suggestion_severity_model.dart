/// How strongly a bookkeeping suggestion should be acted on.
enum SuggestionSeverity {
  /// Very likely wrong: it distorts reports such as the cash flow.
  warning,

  /// Probably worth fixing.
  suggestion,
}
