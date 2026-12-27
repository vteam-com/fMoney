// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/rent_building_entity.dart';
import 'package:money/shared/domain/rental_category_role_enum.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

/// Argument: only these account ids.
const String aiArgAccountIds = 'account_ids';

/// Argument: free text to find.
const String aiArgText = 'text';

/// Argument: payee (or transfer account) name part.
const String aiArgPayee = 'payee';

/// Argument: category name part.
const String aiArgCategory = 'category';

/// Argument: first date included.
const String aiArgDateFrom = 'date_from';

/// Argument: last date included.
const String aiArgDateTo = 'date_to';

/// Argument: smallest absolute amount.
const String aiArgMinAmount = 'min_amount';

/// Argument: largest absolute amount.
const String aiArgMaxAmount = 'max_amount';

/// Argument: only transfers (true) or only non-transfers (false).
const String aiArgIsTransfer = 'is_transfer';

/// Argument: only transactions without a category.
const String aiArgUncategorized = 'uncategorized';

/// Argument: only reconciled transactions (true) or only those not reconciled yet (false).
const String aiArgReconciled = 'reconciled';

/// Category id of a transaction without a category.
const int _noCategoryId = -1;

/// Splits text into words: anything that is not a letter or a digit separates them.
final RegExp _wordSeparator = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Added to the last included date so the whole day is included.
const Duration _oneDay = Duration(days: 1);

/// Cents in one currency unit.
const int _centsPerUnit = 100;

/// Transaction filters shared by the AI tools that search, summarize or show transactions.
///
/// Text filters are case-insensitive and match any part of a name. The free [text] is looked for in
/// the payee, the bank's original text, the memo, the category, the split lines and the transfer
/// counterpart's account, but not in the transaction's own account name, which [accountIds] covers.
class AiTransactionQuery {
  /// Reads the filters from a tool call's [args], looking names up in [data]; missing arguments do not filter.
  AiTransactionQuery.fromArgs(Map<String, dynamic> args, Data data)
    : _data = data,
      accountIds = args.intListArg(aiArgAccountIds).toSet(),
      text = args.stringArg(aiArgText).toLowerCase(),
      payee = args.stringArg(aiArgPayee).toLowerCase(),
      category = args.stringArg(aiArgCategory).toLowerCase(),
      _categoryIds = args.stringArg(aiArgCategory).isEmpty
          ? null
          : aiCategoryIdsNamed(args.stringArg(aiArgCategory), data),
      dateFrom = args.dateArg(aiArgDateFrom),
      dateTo = args.dateArg(aiArgDateTo),
      minAmount = args.doubleArg(aiArgMinAmount),
      maxAmount = args.doubleArg(aiArgMaxAmount),
      isTransfer = args.boolArg(aiArgIsTransfer),
      uncategorizedOnly = args.boolArg(aiArgUncategorized) ?? false,
      reconciled = args.boolArg(aiArgReconciled);

  /// The data the transactions are searched in.
  final Data _data;

  /// Accounts to keep; empty keeps all.
  final Set<int> accountIds;

  /// Lowercase part of a category name to find, or empty.
  final String category;

  /// Ids of the categories whose name contains [category], or null when [category] is empty.
  final List<int>? _categoryIds;

  /// First date kept, or null.
  final DateTime? dateFrom;

  /// Last date kept (whole day), or null.
  final DateTime? dateTo;

  /// True keeps only reconciled transactions, false only those not reconciled yet, null both.
  final bool? reconciled;

  /// True keeps only transfers, false only non-transfers, null both.
  final bool? isTransfer;

  /// Largest absolute amount kept, or null.
  final double? maxAmount;

  /// Smallest absolute amount kept, or null.
  final double? minAmount;

  /// Lowercase part of a payee or transfer account name to find, or empty.
  final String payee;

  /// Lowercase free text to find, or empty.
  final String text;

  /// True keeps only transactions without a category.
  final bool uncategorizedOnly;

  /// JSON-schema description of the filter arguments, for the tools that take them.
  static Map<String, Map<String, Object>> get parameters => <String, Map<String, Object>>{
    aiArgAccountIds: aiIntListParam('Only these account ids (from list_accounts). Omit to search all accounts.'),
    aiArgText: aiStringParam(
      'One keyword to find (the exact text must appear) in the payee, original bank text, memo, category, '
      'split lines or transfer account name.',
    ),
    aiArgPayee: aiStringParam('Part of the payee name, or of the other account for transfers.'),
    aiArgCategory: aiStringParam(
      'Part of the category name, e.g. "Condo" or "Housing:Insurance", or the name of a rental building '
      '(its rental categories).',
    ),
    aiArgDateFrom: aiStringParam('First date included, as YYYY-MM-DD.'),
    aiArgDateTo: aiStringParam('Last date included, as YYYY-MM-DD.'),
    aiArgMinAmount: aiNumberParam('Smallest amount kept, compared without its sign.'),
    aiArgMaxAmount: aiNumberParam('Largest amount kept, compared without its sign.'),
    aiArgIsTransfer: aiBoolParam('true for transfers between accounts only, false to exclude them.'),
    aiArgUncategorized: aiBoolParam('true for transactions without a category only.'),
    aiArgReconciled: aiBoolParam('true for reconciled transactions only, false for those not reconciled yet.'),
  };

  /// Returns true when [t] passes every filter.
  bool matches(Transaction t) {
    if (accountIds.isNotEmpty && !accountIds.contains(t.fieldAccountId.value)) {
      return false;
    }
    if (!_isInDateRange(t.fieldDateTime.value) || !_isInAmountRange(t.fieldAmount.value.asDouble().abs())) {
      return false;
    }
    if (reconciled != null && (t.fieldStatus.value == TransactionStatus.reconciled) != reconciled) {
      return false;
    }
    if ((isTransfer != null && t.isTransfer != isTransfer) ||
        (uncategorizedOnly && (t.isTransfer || t.fieldCategoryId.value != _noCategoryId))) {
      return false;
    }
    if (payee.isNotEmpty && !aiPayeeOrTransferName(t).toLowerCase().contains(payee)) {
      return false;
    }
    if (_categoryIds != null && !t.isMatchingAnyOfTheseCategories(_categoryIds)) {
      return false;
    }
    return text.isEmpty || searchableTextsOf(t).any((String value) => value.toLowerCase().contains(text));
  }

  /// Returns the live transactions passing every filter.
  List<Transaction> run() => _data.transactions.iterableList().where(matches).toList();

  /// Returns true when [date] is within [dateFrom] and [dateTo].
  bool _isInDateRange(DateTime? date) {
    if (dateFrom == null && dateTo == null) {
      return true;
    }
    if (date == null) {
      return false;
    }
    return (dateFrom == null || !date.isBefore(dateFrom!)) && (dateTo == null || date.isBefore(dateTo!.add(_oneDay)));
  }

  /// Returns true when [absoluteAmount] is within [minAmount] and [maxAmount].
  bool _isInAmountRange(double absoluteAmount) =>
      (minAmount == null || absoluteAmount >= minAmount!) && (maxAmount == null || absoluteAmount <= maxAmount!);

  /// Returns the texts the free [text] filter looks in.
  static Iterable<String> searchableTextsOf(Transaction t) sync* {
    yield aiPayeeOrTransferName(t);
    yield t.fieldOriginalPayee.value;
    yield t.fieldMemo.value;
    yield t.categoryName;
    for (final TransactionSplit split in t.splits) {
      yield t.data.getCategoryNameFromId(split.fieldCategoryId.value);
      yield split.fieldMemo.value;
      yield t.data.getPayeeName(split.fieldPayeeId.value);
    }
  }
}

/// Returns the categories of [data] whose full name contains [part], ignoring case; all of them when [part] is empty.
Iterable<Category> aiCategoriesNamed(String part, Data data) {
  final String lowerPart = part.toLowerCase();
  return data.categories.iterableList().where((Category c) => c.name.toLowerCase().contains(lowerPart));
}

/// Returns the ids of the categories [name] designates: those whose full name contains it, ignoring case,
/// and every category assigned to a rental building whose name words all appear in [name]; looked up in [data].
List<int> aiCategoryIdsNamed(String name, Data data) {
  final Set<String> nameWords = aiWordsOf(name).toSet();
  return <int>{
    ...aiCategoriesNamed(name, data).map((Category c) => c.uniqueId),
    for (final RentBuilding building in data.rentBuildings.iterableList())
      if (aiWordsOf(building.fieldName.value).every(nameWords.contains))
        for (final RentalCategoryRole role in RentalCategoryRole.values) ...building.categoryTreeIdsOf(role),
  }.toList();
}

/// Returns the lowercase words of [text]: anything that is not a letter or a digit separates them.
Iterable<String> aiWordsOf(String text) =>
    text.toLowerCase().split(_wordSeparator).where((String word) => word.isNotEmpty);

/// Returns the payee name of [t], or the name of the other account when [t] is a transfer.
String aiPayeeOrTransferName(Transaction t) {
  if (t.isTransfer) {
    return t.relatedAccount?.fieldName.value ?? '';
  }
  return t.payeeName;
}

/// True when [t] counts in an analysis ([Transaction.isLive]) and is dated.
bool aiIsLive(Transaction t) => t.isLive && t.fieldDateTime.value != null;

/// Returns the number of calendar days between the dated [a] and [b].
int aiDaysApart(Transaction a, Transaction b) => calendarDaysBetween(a.fieldDateTime.value!, b.fieldDateTime.value!);

/// Returns the signed amount of [t] in cents, so equal amounts compare exactly.
int aiCentsOf(Transaction t) => (t.fieldAmount.value.asDouble() * _centsPerUnit).round();

/// Returns [t] as a compact row for a tool result, leaving out empty values to save tokens.
Map<String, Object> aiTransactionRow(Transaction t) {
  final String memo = t.fieldMemo.value;
  return <String, Object>{
    'id': t.uniqueId,
    'date': dateToString(t.fieldDateTime.value),
    'account': t.accountName,
    'amount': t.fieldAmount.value.asDouble(),
    if (t.isTransfer) 'transfer_account': aiPayeeOrTransferName(t) else 'payee': t.payeeName,
    'category': t.categoryName,
    if (memo.isNotEmpty) 'memo': memo,
    if (t.isSplit) 'split_lines': t.splits.length,
  };
}
