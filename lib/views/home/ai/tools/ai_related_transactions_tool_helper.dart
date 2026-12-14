// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: extra words, comma separated, that point to the group.
const String _argKeywords = 'keywords';

/// Argument: how many candidates to return.
const String _argLimit = 'limit';

/// Candidates returned when the model does not ask for a number.
const int _defaultLimit = 25;

/// Most candidates returned, so the result stays under the tool result size cap.
const int _maxLimit = 60;

/// Candidates named in the summary.
const int _summaryCandidates = 5;

/// Lowest score a transaction needs to be listed.
const int _minScore = 30;

/// Score of a payee whose every transaction is in the group; scaled by the share in the group.
const int _payeeWeight = 60;

/// Score of each group word (learned or given) found in a transaction.
const int _wordWeight = 40;

/// Most group words counted per transaction.
const int _maxWordHits = 2;

/// Score of an amount that recurs in the group.
const int _recurringAmountWeight = 20;

/// Score of a transaction without a category.
const int _uncategorizedWeight = 10;

/// Times an amount or a word must appear in the group to be learned from it.
const int _minRecurrences = 2;

/// Times an amount must appear in the group to count as recurring.
const int _minAmountRecurrences = 3;

/// Smallest absolute amount, in cents, matched as recurring, so small fees do not match everything.
const int _minRecurringCents = 5000;

/// Cents per currency unit.
const int _centsPerUnit = 100;

/// Shortest word kept as a group word, unless it is a number.
const int _minWordLength = 4;

/// Shortest number kept as a group word.
const int _minNumberLength = 3;

/// Smallest share of a word's transactions that must be in the group for the word to be learned.
const double _minWordShare = 0.5;

/// Largest share of all transactions a given keyword may appear in; a more common word points to nothing.
const double _maxKeywordShare = 0.01;

/// Transactions a given keyword may appear in whatever its share, so a small file keeps every keyword.
const int _maxKeywordUsesAlways = 20;

/// Most learned words, and most learned payees listed in the result.
const int _maxLearned = 15;

/// Days added before the first and after the last group transaction when no dates are given.
const Duration _windowMargin = Duration(days: 31);

/// Category id of a transaction without a category.
const int _noCategoryId = -1;

/// Matches a word made only of digits.
final RegExp _digitsOnly = RegExp(r'^\d+$');

/// Returns the tool that finds transactions that probably belong to a group of transactions but are not in it,
/// and remembers the candidates in [found]. It searches [data].
AiTool aiRelatedTransactionsTool(Data data, [AiFoundTransactions? found]) => AiTool(
  name: 'find_related_transactions',
  description:
      'Finds transactions that probably belong with a group but were missed or never categorized: for example '
      'everything that should be linked to a property, a project, a business or a trip. The group is what is '
      'already categorized for it: give its category (or rental building name), payee or text. account_ids and '
      'uncategorized only narrow where to look. The tool learns the group\'s payees, distinctive words and '
      'recurring amounts, and returns candidates best first, each with a score and its reasons, and a summary.',
  parameters: <String, Map<String, Object>>{
    aiArgCategory: AiTransactionQuery.parameters[aiArgCategory]!,
    aiArgPayee: AiTransactionQuery.parameters[aiArgPayee]!,
    aiArgText: AiTransactionQuery.parameters[aiArgText]!,
    aiArgAccountIds: aiIntListParam(
      'Only look in these accounts (from list_accounts); omit to look in all, closed included.',
    ),
    aiArgUncategorized: aiBoolParam('true to only look at transactions without a category.'),
    _argKeywords: aiStringParam(
      'Distinctive words that point to the group, comma separated (a street, a client); never the group\'s name.',
    ),
    aiArgDateFrom: aiStringParam('First date searched, as YYYY-MM-DD; by default a month before the group starts.'),
    aiArgDateTo: aiStringParam('Last date searched, as YYYY-MM-DD; by default a month after the group ends.'),
    _argLimit: aiIntParam('Most candidates to return, $_defaultLimit by default, at most $_maxLimit.'),
  },
  run: (Map<String, dynamic> args) async => _findRelated(args, data, found),
);

/// Returns the candidates of [data] for the group [args] describes, and remembers them all in [found].
Map<String, Object> _findRelated(Map<String, dynamic> args, Data data, AiFoundTransactions? found) {
  final AiTransactionQuery group = AiTransactionQuery.fromArgs(<String, dynamic>{
    for (final String key in <String>[aiArgCategory, aiArgPayee, aiArgText])
      if (args[key] != null) key: args[key],
  }, data);
  if (group.category.isEmpty && group.payee.isEmpty && group.text.isEmpty) {
    throw ArgumentError('Describe the group with its category (or rental building name), payee or text.');
  }
  final AiTransactionQuery scope = AiTransactionQuery.fromArgs(<String, dynamic>{
    for (final String key in <String>[aiArgAccountIds, aiArgUncategorized, aiArgDateFrom, aiArgDateTo])
      if (args[key] != null) key: args[key],
  }, data);

  final List<Transaction> all = data.transactions.iterableList().toList();
  final Map<Transaction, Set<String>> wordsByTransaction = <Transaction, Set<String>>{
    for (final Transaction t in all) t: AiTransactionQuery.searchableTextsOf(t).expand(aiWordsOf).toSet(),
  };
  final List<Transaction> members = all.where(group.matches).toList();
  final List<DateTime> dates = members.map((Transaction t) => t.fieldDateTime.value).whereType<DateTime>().toList()
    ..sort();
  if (dates.isEmpty) {
    return <String, Object>{
      'note': 'Nothing is categorized for this group yet; check the name with list_categories or rental_pnl.',
    };
  }

  final _GroupProfile profile = _GroupProfile.learn(members: members, all: all, wordsByTransaction: wordsByTransaction);
  final List<String> ignoredKeywords = <String>[];
  final Set<String> words = <String>{...profile.words};
  for (final String keyword in args.stringArg(_argKeywords).split(',').expand(aiWordsOf)) {
    final int uses = all
        .where((Transaction t) => wordsByTransaction[t]!.any((String w) => w.startsWith(keyword)))
        .length;
    if (uses > _maxKeywordUsesAlways && uses > all.length * _maxKeywordShare) {
      ignoredKeywords.add(keyword);
    } else {
      words.add(keyword);
    }
  }
  final DateTime dateFrom = scope.dateFrom ?? dates.first.subtract(_windowMargin);
  final DateTime dateTo = scope.dateTo ?? dates.last.add(_windowMargin);

  final List<_Candidate> candidates = <_Candidate>[];
  for (final Transaction t in all) {
    final DateTime? date = t.fieldDateTime.value;
    if (date == null || date.isBefore(dateFrom) || date.isAfter(dateTo) || group.matches(t) || !scope.matches(t)) {
      continue;
    }
    final _Candidate candidate = _score(t, wordsByTransaction[t]!, profile, words.toList());
    if (candidate.score >= _minScore) {
      candidates.add(candidate);
    }
  }
  candidates.sort(
    (_Candidate a, _Candidate b) => b.score != a.score
        ? b.score.compareTo(a.score)
        : Transaction.sortByDateTime(b.transaction, a.transaction, true),
  );

  final Map<String, int> countByAccount = <String, int>{};
  for (final _Candidate c in candidates) {
    final Account? account = c.transaction.instanceOfAccount;
    final String name = account == null
        ? c.transaction.accountName
        : '${account.fieldName.value}${account.isOpen ? '' : ' (closed)'}';
    countByAccount[name] = (countByAccount[name] ?? 0) + 1;
  }

  final int limit = (args.intArg(_argLimit) ?? _defaultLimit).clamp(1, _maxLimit);
  found?.remember(candidates.map((_Candidate c) => c.transaction.uniqueId));
  return <String, Object>{
    'summary': _summary(members.length, candidates, dateFrom, dateTo),
    'learned_payees': profile.topPayees(_maxLearned, data),
    'words': words.toList(),
    if (ignoredKeywords.isNotEmpty)
      'ignored_keywords': '${ignoredKeywords.join(', ')}: too common to point to the group',
    'candidates_by_account': countByAccount,
    'candidates': candidates
        .take(limit)
        .map(
          (_Candidate c) => <String, Object>{
            ...aiTransactionRow(c.transaction),
            'score': c.score,
            'reasons': c.reasons,
          },
        )
        .toList(),
    if (candidates.length > limit) 'note': 'Only the best $limit of ${candidates.length} candidates are listed.',
    'next_step':
        'Answer with the summary, then list the best candidates with date, payee, amount and reasons. To let the '
        'user open them all, call show_transactions with last_found true. For the ones the '
        'user confirms, propose set_category with one of the group\'s categories.',
  };
}

/// Returns one sentence the model can repeat: the group size, how many candidates, and the best ones.
String _summary(int groupSize, List<_Candidate> candidates, DateTime from, DateTime to) {
  final String range = '${dateToString(from)} to ${dateToString(to)}';
  if (candidates.isEmpty) {
    return 'The group has $groupSize categorized transactions; no other transaction from $range looks related.';
  }
  final String best = candidates
      .take(_summaryCandidates)
      .map(
        (_Candidate c) =>
            '${dateToString(c.transaction.fieldDateTime.value)} ${aiPayeeOrTransferName(c.transaction)} '
            '${c.transaction.fieldAmount.value.asDouble()}',
      )
      .join('; ');
  return 'The group has $groupSize categorized transactions. ${candidates.length} other transactions from $range '
      'look related; the most likely: $best.';
}

/// Returns true when [word] is distinctive enough to learn: a long word, or a number of several digits.
bool _isDistinctive(String word) =>
    _digitsOnly.hasMatch(word) ? word.length >= _minNumberLength : word.length >= _minWordLength;

/// Returns the amount of [t] in cents.
int _centsOf(Transaction t) => (t.fieldAmount.value.asDouble() * _centsPerUnit).round();

/// An amount in cents of one currency: the same number in another currency is a different amount.
typedef _Amount = ({String currency, int cents});

/// Returns the amount of [t] with its currency.
_Amount _amountOf(Transaction t) => (currency: t.currency, cents: _centsOf(t));

/// Returns how strongly [t], whose words are [transactionWords], points to the group described by [profile]
/// and [words], with the reasons.
_Candidate _score(Transaction t, Set<String> transactionWords, _GroupProfile profile, List<String> words) {
  int score = 0;
  final List<String> reasons = <String>[];

  final ({int inGroup, int total})? payee = t.isTransfer ? null : profile.payeeCounts[t.fieldPayee.value];
  final int payeePoints = payee == null ? 0 : (_payeeWeight * payee.inGroup / payee.total).round();
  if (payee != null && payeePoints > 0) {
    score += payeePoints;
    reasons.add('payee "${t.payeeName}": ${payee.inGroup} of its ${payee.total} transactions are in the group');
  }

  final List<String> wordHits = words
      .where((String word) => transactionWords.any((String w) => w.startsWith(word)))
      .take(_maxWordHits)
      .toList();
  for (final String word in wordHits) {
    score += _wordWeight;
    reasons.add('mentions "$word"');
  }

  final int recurrences = profile.recurringAmounts[_amountOf(t)] ?? 0;
  if (recurrences > 0) {
    score += _recurringAmountWeight;
    reasons.add('same amount as $recurrences group transactions');
  }

  if (!t.isTransfer && !t.isSplit && t.fieldCategoryId.value == _noCategoryId) {
    score += _uncategorizedWeight;
    reasons.add('no category');
  }
  return _Candidate(t, score, reasons);
}

/// A transaction that may belong to the group, with its [score] and the [reasons] for it.
class _Candidate {
  /// Creates a candidate for [transaction].
  const _Candidate(this.transaction, this.score, this.reasons);

  /// Why the transaction points to the group.
  final List<String> reasons;

  /// How strongly the transaction points to the group; higher is more likely.
  final int score;

  /// The transaction.
  final Transaction transaction;
}

/// What a group's transactions have in common: their payees, distinctive words and recurring amounts.
class _GroupProfile {
  /// Creates a profile from its parts.
  const _GroupProfile(this.payeeCounts, this.words, this.recurringAmounts);

  /// Learns the profile of the group [members] against [all] transactions, whose words are [wordsByTransaction].
  factory _GroupProfile.learn({
    required List<Transaction> members,
    required List<Transaction> all,
    required Map<Transaction, Set<String>> wordsByTransaction,
  }) {
    final Map<int, int> payeeInGroup = <int, int>{};
    final Map<_Amount, int> amountInGroup = <_Amount, int>{};
    final Map<String, int> wordInGroup = <String, int>{};
    for (final Transaction t in members) {
      for (final String word in wordsByTransaction[t]!.where(_isDistinctive)) {
        wordInGroup[word] = (wordInGroup[word] ?? 0) + 1;
      }
      if (t.isTransfer) {
        continue;
      }
      if (t.fieldPayee.value >= 0) {
        payeeInGroup[t.fieldPayee.value] = (payeeInGroup[t.fieldPayee.value] ?? 0) + 1;
      }
      if (_centsOf(t).abs() >= _minRecurringCents) {
        amountInGroup[_amountOf(t)] = (amountInGroup[_amountOf(t)] ?? 0) + 1;
      }
    }
    final Map<int, int> payeeTotal = <int, int>{};
    final Map<String, int> wordTotal = <String, int>{};
    for (final Transaction t in all) {
      if (payeeInGroup.containsKey(t.fieldPayee.value)) {
        payeeTotal[t.fieldPayee.value] = (payeeTotal[t.fieldPayee.value] ?? 0) + 1;
      }
      for (final String word in wordsByTransaction[t]!.where(wordInGroup.containsKey)) {
        wordTotal[word] = (wordTotal[word] ?? 0) + 1;
      }
    }
    // A word is learned when it recurs in the group, is mostly found in the group, and appears outside it.
    final List<MapEntry<String, int>> words =
        wordInGroup.entries
            .where(
              (MapEntry<String, int> e) =>
                  e.value >= _minRecurrences &&
                  e.value / wordTotal[e.key]! >= _minWordShare &&
                  wordTotal[e.key]! > e.value,
            )
            .toList()
          ..sort((MapEntry<String, int> a, MapEntry<String, int> b) => b.value.compareTo(a.value));
    return _GroupProfile(
      <int, ({int inGroup, int total})>{
        for (final MapEntry<int, int> e in payeeInGroup.entries)
          e.key: (inGroup: e.value, total: payeeTotal[e.key] ?? e.value),
      },
      words.take(_maxLearned).map((MapEntry<String, int> e) => e.key).toList(),
      <_Amount, int>{
        for (final MapEntry<_Amount, int> e in amountInGroup.entries)
          if (e.value >= _minAmountRecurrences) e.key: e.value,
      },
    );
  }

  /// For each payee id found in the group: how many of its transactions are in the group, out of its total.
  final Map<int, ({int inGroup, int total})> payeeCounts;

  /// Amounts, in their currency, found at least [_minAmountRecurrences] times in the group, with their count.
  final Map<_Amount, int> recurringAmounts;

  /// Words that recur in the group, are mostly found in it, and also appear outside it; most frequent first.
  final List<String> words;

  /// Returns the [count] payees with the most transactions in the group, named from [data], as rows for the result.
  List<Map<String, Object>> topPayees(int count, Data data) {
    final List<MapEntry<int, ({int inGroup, int total})>> sorted = payeeCounts.entries.toList()
      ..sort(
        (MapEntry<int, ({int inGroup, int total})> a, MapEntry<int, ({int inGroup, int total})> b) =>
            b.value.inGroup.compareTo(a.value.inGroup),
      );
    return sorted
        .take(count)
        .map(
          (MapEntry<int, ({int inGroup, int total})> e) => <String, Object>{
            'payee': data.getPayeeName(e.key),
            'in_group': e.value.inGroup,
            'total': e.value.total,
          },
        )
        .toList();
  }
}
