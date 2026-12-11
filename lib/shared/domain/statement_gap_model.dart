import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';

/// A stretch of an [account]'s history that a bank statement should cover but does not: found by
/// `findStatementGaps`.
class StatementGap {
  /// Creates a gap of [kind] in [account] from [from] to [to], covering about [missingStatements] statements.
  const StatementGap({
    required this.account,
    required this.kind,
    required this.from,
    required this.to,
    required this.missingStatements,
  });

  /// The account with the gap.
  final Account account;

  /// First day of the gap.
  final DateTime from;

  /// What is missing.
  final StatementGapKind kind;

  /// About how many monthly statements the gap covers, at least one.
  final int missingStatements;

  /// Last day of the gap.
  final DateTime to;
}
