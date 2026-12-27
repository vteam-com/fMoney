// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/budget_analyzer_service.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/potential_transfer_match_service.dart';
import 'package:money/shared/domain/reconcile_service.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/rental_pnl_model.dart';
import 'package:money/shared/domain/similar_payees_helper.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/statement_gaps_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_asset_review_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_bookkeeping_errors_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_event_gaps_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_missed_transfers_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_related_transactions_tool_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: a transaction id.
const String _argTransactionId = 'transaction_id';

/// Argument: a payee id.
const String _argPayeeId = 'payee_id';

/// Argument: an account id.
const String _argAccountId = 'account_id';

/// Argument: first year included.
const String _argYearFrom = 'year_from';

/// Argument: last year included.
const String _argYearTo = 'year_to';

/// Argument: part of a building name.
const String _argBuilding = 'building';

/// Argument: one year.
const String _argYear = 'year';

/// Years of history a budget looks at when the model does not say.
const int _defaultBudgetYears = 3;

/// Most categories listed per side of a budget.
const int _maxBudgetCategories = 30;

/// Returns the read-only tools that run the app's own analyses: transfer matching, similar payees,
/// budget, rental profit and loss, related transactions, missed transfers and bookkeeping errors (remembered in
/// [found]), reconciled balances, statement gaps and event gaps, over [data].
List<AiTool> aiAnalysisTools(Data data, [AiFoundTransactions? found]) => <AiTool>[
  AiTool(
    name: 'find_transfer_matches',
    description:
        'Finds transactions in other accounts that look like the other side of a transfer for this '
        'transaction (opposite amount, close date), best match first, using the app\'s transfer matcher.',
    parameters: <String, Map<String, Object>>{_argTransactionId: aiIntParam('Transaction id.')},
    required: <String>[_argTransactionId],
    run: (Map<String, dynamic> args) async => _findTransferMatches(args, data),
  ),
  AiTool(
    name: 'find_similar_payees',
    description:
        'Lists payees whose names look like the same merchant as this payee and that no alias maps yet: '
        'candidates for merge_payees or create_alias.',
    parameters: <String, Map<String, Object>>{_argPayeeId: aiIntParam('Payee id (from list_payees).')},
    required: <String>[_argPayeeId],
    run: (Map<String, dynamic> args) async => _findSimilarPayees(args, data),
  ),
  AiTool(
    name: 'budget_recommendation',
    description:
        'Computes a monthly budget from the income and expense history: projected income, recommended '
        'spending, savings rate, and the monthly amount and frequency of the largest categories.',
    parameters: <String, Map<String, Object>>{
      _argYearFrom: aiIntParam('First year of history used; $_defaultBudgetYears years back by default.'),
      _argYearTo: aiIntParam('Last year of history used; this year by default.'),
    },
    run: (Map<String, dynamic> args) async => _budgetRecommendation(args, data),
  ),
  AiTool(
    name: 'rental_pnl',
    description: 'Returns the profit and loss per year of the rental buildings: income, expenses by kind, profit.',
    parameters: <String, Map<String, Object>>{
      _argBuilding: aiStringParam('Part of the building name; omit for all buildings.'),
      _argYear: aiIntParam('Only this year; omit for every year.'),
    },
    run: (Map<String, dynamic> args) async => _rentalPnl(args, data),
  ),
  aiRelatedTransactionsTool(data, found),
  aiMissedTransfersTool(data, found),
  AiTool(
    name: 'reconciled_balance',
    description:
        'Returns an account\'s current balance, its reconciled balance (opening balance plus reconciled '
        'transactions) and the difference still to reconcile.',
    parameters: <String, Map<String, Object>>{_argAccountId: aiIntParam('Account id (from list_accounts).')},
    required: <String>[_argAccountId],
    run: (Map<String, dynamic> args) async => _reconciledBalance(args, data),
  ),
  AiTool(
    name: 'find_statement_gaps',
    description:
        'Finds missing bank statements: months without any transaction in accounts that have some nearly every '
        'month (a statement never downloaded, often why an account no longer balances; accounts closed at zero are '
        'left out), and stretches without a '
        'reconciled statement for longer than the account is usually reconciled, up to today. For a credit card, '
        'instead of reconcile gaps: from the first transaction where its payments stop clearing its balance '
        '(transaction_id) to its last one.',
    parameters: <String, Map<String, Object>>{
      aiArgAccountIds: aiIntListParam('Only these account ids (from list_accounts). Omit to check every account.'),
    },
    run: (Map<String, dynamic> args) async => _findStatementGaps(args, data),
  ),
  aiEventGapsTool(data),
  aiBookkeepingErrorsTool(data, found),
  aiAssetReviewTool(data, found),
];

/// Returns [budgets] as rows, largest monthly amount first, capped at [_maxBudgetCategories].
List<Map<String, Object>> _budgetRows(Map<String, BudgetCumulator> budgets) {
  final List<MapEntry<String, BudgetCumulator>> sorted = budgets.entries.toList()
    ..sort(
      (MapEntry<String, BudgetCumulator> a, MapEntry<String, BudgetCumulator> b) =>
          b.value.monthlyAmount.abs().compareTo(a.value.monthlyAmount.abs()),
    );
  return sorted
      .take(_maxBudgetCategories)
      .map(
        (MapEntry<String, BudgetCumulator> entry) => <String, Object>{
          'category': entry.key,
          'monthly': aiRoundToCents(entry.value.monthlyAmount),
          'frequency': entry.value.frequency.name,
        },
      )
      .toList();
}

/// Returns the budget recommendation for the years [args] asks for.
Map<String, Object> _budgetRecommendation(Map<String, dynamic> args, Data data) {
  final int thisYear = DateTime.now().year;
  final int yearTo = args.intArg(_argYearTo) ?? thisYear;
  final int yearFrom = args.intArg(_argYearFrom) ?? yearTo - _defaultBudgetYears + 1;
  final List<Transaction> transactions = data.transactions.getListFlattenSplitsInYearRange(
    minYear: yearFrom,
    maxYear: yearTo,
    where: (Transaction t) => t.isCandidateForBudget,
  );
  if (transactions.isEmpty) {
    return <String, Object>{'note': 'No categorized income or expense from $yearFrom to $yearTo.'};
  }
  final BudgetRecommendation budget = BudgetAnalyzer(transactions).calculateMonthlyBudget();
  return <String, Object>{
    'years': '$yearFrom-$yearTo',
    'projected_monthly_income': aiRoundToCents(budget.projectedIncome),
    'recommended_monthly_expense': aiRoundToCents(budget.recommendedExpense),
    'minimum_monthly_expense': aiRoundToCents(budget.minimumExpense),
    'maximum_monthly_expense': aiRoundToCents(budget.maximumExpense),
    'savings_rate': aiRoundToCents(budget.savingsRate),
    'expense_categories': _budgetRows(budget.categoryBudgetsExpenses),
    'income_categories': _budgetRows(budget.categoryBudgetsIncomes),
  };
}

/// Returns the likely transfer counterparts of the transaction [args] names.
Map<String, Object> _findTransferMatches(Map<String, dynamic> args, Data data) {
  final Transaction t = aiTransactionFromArgs(args, _argTransactionId, data);
  if (!isTransferMatchEligible(t, includeClosedAccounts: true)) {
    return <String, Object>{
      'note': 'Transaction ${t.uniqueId} is already a transfer or is split; it cannot be matched.',
    };
  }
  return <String, Object>{
    'transaction': aiTransactionRow(t),
    'candidates': data.findPotentialTransferMatches(transaction: t).map(aiTransactionRow).toList(),
  };
}

/// Returns the payees similar to the payee [args] names.
Map<String, Object> _findSimilarPayees(Map<String, dynamic> args, Data data) {
  final Payee payee = aiPayeeFromArgs(args, _argPayeeId, data);
  return <String, Object>{
    'payee': payee.fieldName.value,
    'similar': findSimilarPayees(
      payee,
      data.payees.iterableList(),
      data.aliases.iterableList(),
    ).map(aiPayeeRow).toList(),
  };
}

/// Returns the balances of the account [args] names.
Map<String, Object> _reconciledBalance(Map<String, dynamic> args, Data data) {
  final Account account = aiItemById(args.intArg(_argAccountId), data.accounts, 'list_accounts');
  if (!ReconcileService.supportsAccount(account)) {
    return <String, Object>{'note': 'Investment and loan accounts are not reconciled.'};
  }
  final double reconciled = ReconcileService.reconciledBalanceOf(account, data);
  return <String, Object>{
    'account': account.fieldName.value,
    'balance': aiRoundToCents(account.balance),
    'reconciled_balance': aiRoundToCents(reconciled),
    'not_reconciled': aiRoundToCents(account.balance - reconciled),
  };
}

/// Returns the statement gaps of the accounts [args] names, or of every account.
Map<String, Object> _findStatementGaps(Map<String, dynamic> args, Data data) {
  final Set<int> ids = args.intListArg(aiArgAccountIds).toSet();
  final List<StatementGap> gaps = findStatementGapsOf(
    data,
    accounts: data.accounts.iterableList().where((Account a) => ids.isEmpty || ids.contains(a.uniqueId)),
    today: DateTime.now(),
  );
  return <String, Object>{
    'gaps': gaps.map(_statementGapRow).toList(),
    if (gaps.isEmpty) 'note': 'No account misses a statement.',
  };
}

/// Returns [gap] as a row of find_statement_gaps: its account, what is missing, when, and the transaction to show.
Map<String, Object> _statementGapRow(StatementGap gap) => <String, Object>{
  'account': gap.account.fieldName.value,
  'account_id': gap.account.uniqueId,
  'missing': switch (gap.kind) {
    StatementGapKind.noTransactions => 'no transactions downloaded',
    StatementGapKind.notReconciled => 'not reconciled',
    StatementGapKind.notPaidOff => 'card balance not paid off',
  },
  'from': dateToString(gap.from),
  'to': dateToString(gap.to),
  'missing_statements': gap.missingStatements,
  'transaction_id': gap.transaction.uniqueId,
};

/// Returns the yearly profit and loss of the buildings and year [args] asks for.
Map<String, Object> _rentalPnl(Map<String, dynamic> args, Data data) {
  final String search = args.stringArg(_argBuilding).toLowerCase();
  final int? year = args.intArg(_argYear);
  final List<Map<String, Object>> buildings = data.rentBuildings
      .iterableList()
      .where((RentBuilding b) => b.fieldName.value.toLowerCase().contains(search))
      .map(
        (RentBuilding b) => <String, Object>{
          'building': b.fieldName.value,
          'years':
              (b.pnlOverYears.entries.where((MapEntry<int, RentalPnL> e) => year == null || e.key == year).toList()
                    ..sort((MapEntry<int, RentalPnL> a, MapEntry<int, RentalPnL> c) => a.key.compareTo(c.key)))
                  .map(
                    (MapEntry<int, RentalPnL> e) => <String, Object>{
                      'year': e.key,
                      'income': aiRoundToCents(e.value.income),
                      'expenses': aiRoundToCents(e.value.expenses),
                      for (final RentalCategoryRole role in RentalCategoryRole.values)
                        if (role.isExpense) role.name: aiRoundToCents(e.value.amountOf(role)),
                      'profit': aiRoundToCents(e.value.profit),
                    },
                  )
                  .toList(),
        },
      )
      .toList();
  return <String, Object>{'buildings': buildings};
}
