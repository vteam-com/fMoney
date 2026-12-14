// ignore: fcheck_hardcoded_strings
// Tool names, descriptions and results are written for the AI model, in English; the user never sees them.
import 'dart:convert';

import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_linkage_service.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_found_transactions_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_args_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_chat_service.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_transaction_query_model.dart';

/// Argument: the asset account to review.
const String _argAccountId = 'account_id';

/// Most lines of the account in the table, so the result fits in the model's context.
const int _maxLines = 40;

/// Transactions listed in a problem that groups several; the others are counted.
const int _maxRowsPerProblem = 5;

/// Most days between a line of the asset and its other side in another account.
const int _maxLinkDays = 7;

/// Most days between a cost added to the asset and its payment from another account.
const int _maxPaymentDays = 30;

/// Largest relative difference between a cost added to the asset and its payment from another account.
const double _paymentTolerance = 0.15;

/// Share of the account's largest line from which money out with no destination is worth asking about.
const double _significantShare = 0.1;

/// Most days an asset may stay below zero before it is a problem, as between a sale and its gain entry.
const int _maxDipDays = 30;

/// Id meaning "no category".
const int _unsetId = -1;

/// Problem kinds from the most to the least urgent, to list the accounts needing action first.
const List<String> _kindsByUrgency = <String>[
  'inactive',
  'zero_but_open',
  'below_zero',
  'closed_not_zero',
  'no_destination',
  'not_linked',
  'counted_twice',
  'gain_without_category',
];

/// Years without any line after which an asset that still shows a value is worth asking about.
const int _inactiveYears = 3;

/// Smallest amount, without sign, that is not zero.
const double _minAmount = 0.01;

/// Characters other than letters and digits, removed before comparing names.
final RegExp _notAlphanumeric = RegExp('[^a-z0-9]');

/// Separator of the levels of an account name, as in RealEstate:Quebec:Sixplex.
const String _levelSeparator = ':';

/// Kind of a line: money in from another account, linked as a transfer.
const String _kindTransferIn = 'transfer_in';

/// Kind of a line: money out to another account, linked as a transfer.
const String _kindTransferOut = 'transfer_out';

/// Kind of a line: value added with no account on the other side (a market-value update, a gain, or a cost paid
/// from an account that is not linked).
const String _kindInNoSource = 'in_no_source';

/// Kind of a line: value taken out with no account on the other side (a market-value drop, or money paid to
/// someone that is not linked).
const String _kindOutNoDestination = 'out_no_destination';

/// The accounting the model must follow when it explains the review.
const String _rules =
    'Two ways to keep an asset are both correct: at cost (purchases and improvements added as transfers from the '
    'account that paid), or at market value (lines with no source account that move the value up or down; their '
    'sum is the gain). Never say market-value updates are not supported. A sale is a transfer from the asset to '
    'the account that got the money, not spending or income. An asset is never worth less than zero, and a sold '
    'asset ends at zero. A repair that only restores the item adds no value: it is spending, not part of the asset.';

/// Returns the tool that reviews asset accounts (a house, car, collectible...): the app does the arithmetic and
/// finds the problems, so the model only explains them. Reviews [data] and remembers the lines involved in [found].
AiTool aiAssetReviewTool(Data data, [AiFoundTransactions? found]) => AiTool(
  name: 'review_asset_account',
  description:
      'Reviews asset accounts (a house, a car, a collectible, anything owned), kept at cost or at market value. '
      'Without account_id: every asset account with its balance, last date and the kinds of problems found, those '
      'needing action first: use it for which assets to close or account for. With account_id: a table of every '
      'line with its running balance and kind, the totals, and each problem with its fix: an asset below zero, a '
      'closed asset not at zero, an open asset back at zero (to close), an asset with nothing recorded for years '
      'that still shows a value (sold or ended?), a line whose other side is in another account but not linked '
      '(a sale recorded as spending), money out with no account receiving it, a cost also paid as spending '
      'elsewhere (counted twice), and gains of a sold asset with no gain category.',
  parameters: <String, Map<String, Object>>{
    _argAccountId: aiIntParam('The asset account id (from list_accounts); omit to review every asset account.'),
  },
  run: (Map<String, dynamic> args) async => _reviewAssets(args, data, found),
);

/// Reviews the account of [data] that [args] names, or every asset account when it names none; remembers the lines
/// in [found].
Map<String, Object> _reviewAssets(Map<String, dynamic> args, Data data, AiFoundTransactions? found) {
  final List<Transaction> all = data.transactions.iterableList().where(_isLive).toList();
  if (args.intArg(_argAccountId) == null) {
    final List<Account> assets = data.accounts
        .iterableList()
        .where((Account a) => !a.isDeleted && a.fieldType.value == AccountType.asset)
        .toList();
    final List<_AssetReview> reviews = assets.map((Account a) => _AssetReview(a, all, data)).toList()
      ..sort((_AssetReview a, _AssetReview b) {
        final int byOpen = (a.account.isClosed() ? 1 : 0).compareTo(b.account.isClosed() ? 1 : 0);
        return byOpen != 0 ? byOpen : a.urgency.compareTo(b.urgency);
      });
    // Problem sentences of the last accounts give way to their kinds when the result would not fit.
    int detailed = reviews.length;
    Map<String, Object> result() => <String, Object>{
      'asset_accounts': <Map<String, Object>>[
        for (int i = 0; i < reviews.length; i++) reviews[i].summary(withDetails: i < detailed),
      ],
      'next': 'Call review_asset_account with an account_id for the lines and every detail of one account.',
      'accounting_rules': _rules,
    };
    while (detailed > 0 && jsonEncode(result()).length > aiMaxToolResultChars) {
      detailed--;
    }
    return result();
  }
  final Account account = aiItemById(args.intArg(_argAccountId), data.accounts, 'list_accounts');
  final _AssetReview review = _AssetReview(account, all, data);
  found?.remember(review.lines.map((Transaction t) => t.uniqueId));
  return review.toJson();
}

/// The review of one asset account: its lines in order, each one's kind and running balance, and its problems.
class _AssetReview {
  /// Reviews [account] of [data], whose other sides are looked for in [all].
  _AssetReview(this.account, this.all, this.data)
    : lines = all.where((Transaction t) => t.fieldAccountId.value == account.uniqueId).toList()
        ..sort((Transaction a, Transaction b) {
          final int byDate = a.fieldDateTime.value!.compareTo(b.fieldDateTime.value!);
          return byDate != 0 ? byDate : a.uniqueId.compareTo(b.uniqueId);
        }) {
    double running = account.fieldOpeningBalance.value.asDouble();
    for (final Transaction t in lines) {
      running += _amountOf(t);
      balances.add(running);
    }
    _findProblems();
  }

  /// The account reviewed.
  final Account account;

  /// Every live transaction, where the other sides are looked for.
  final List<Transaction> all;

  /// The data the account belongs to, where the gain categories are looked for.
  final Data data;

  /// The account's lines, oldest first.
  final List<Transaction> lines;

  /// The running balance after each of [lines].
  final List<double> balances = <double>[];

  /// The problems found, each with its kind, what is wrong and its fix.
  final List<Map<String, Object>> problems = <Map<String, Object>>[];

  /// The balance after the last line.
  double get end => balances.isEmpty ? account.fieldOpeningBalance.value.asDouble() : balances.last;

  /// True when the asset was sold: closed, or back at zero after money went out.
  bool get isSold => lines.any((Transaction t) => _amountOf(t) < 0) && (account.isClosed() || end.abs() < _minAmount);

  /// Rank of the most urgent problem kind found, by [_kindsByUrgency]; past them all when there is none.
  int get urgency => problems
      .map((Map<String, Object> p) => _kindsByUrgency.indexOf(p['kind']! as String))
      .fold(_kindsByUrgency.length, (int best, int rank) => rank < best ? rank : best);

  /// Returns the account as a row of the overview: each problem with its sentence and fix when [withDetails], else
  /// only its kind.
  Map<String, Object> summary({required bool withDetails}) => <String, Object>{
    'id': account.uniqueId,
    'name': account.fieldName.value,
    'closed': account.isClosed(),
    'balance': aiRoundToCents(end),
    if (lines.isNotEmpty) 'last_date': dateToString(lines.last.fieldDateTime.value),
    'problems': withDetails
        ? problems
              .map(
                (Map<String, Object> p) => <String, Object>{
                  for (final String key in <String>['kind', 'problem', 'fix'])
                    if (p.containsKey(key)) key: p[key]!,
                },
              )
              .toList()
        : problems.map((Map<String, Object> p) => p['kind']!).toSet().toList(),
  };

  /// Returns the review as the tool result.
  Map<String, Object> toJson() {
    double sumOf(String kind) => _sum(lines.where((Transaction t) => _kindOf(t) == kind));
    return <String, Object>{
      'account': account.fieldName.value,
      'closed': account.isClosed(),
      'table': _table(),
      if (lines.length > _maxLines) 'more_lines': lines.length - _maxLines,
      'transfers_in': aiRoundToCents(sumOf(_kindTransferIn)),
      'transfers_out': aiRoundToCents(sumOf(_kindTransferOut)),
      'value_changes': aiRoundToCents(sumOf(_kindInNoSource) + sumOf(_kindOutNoDestination)),
      'balance': aiRoundToCents(end),
      'problems': problems,
      if (problems.isEmpty) 'note': 'No problem found.',
      'accounting_rules': _rules,
    };
  }

  /// Runs every check on the lines and fills [problems].
  void _findProblems() {
    final int? below = _longestBelowZero();
    if (below != null) {
      problems.add(<String, Object>{
        'kind': 'below_zero',
        'problem':
            'An asset is never worth less than zero, but this one is at ${aiRoundToCents(balances[below])} from '
            '${dateToString(lines[below].fieldDateTime.value)} and ends at ${aiRoundToCents(end)}: money out is too '
            'much, or money in is missing.',
        'fix': 'Go through the lines with the user to find what is missing or recorded wrong around that date.',
      });
    }
    if (account.isClosed() && end.abs() >= _minAmount) {
      problems.add(<String, Object>{
        'kind': 'closed_not_zero',
        'problem':
            'The account is closed but still shows ${aiRoundToCents(end)}: how it left (a sale, a '
            'write-off) was never recorded.',
        'fix':
            'Ask the user what happened to it: record the sale as a transfer to the account that got the money, '
            'or a value change of ${aiRoundToCents(-end)} if it was written off or given away.',
      });
    }
    if (!account.isClosed() && isSold) {
      problems.add(<String, Object>{
        'kind': 'zero_but_open',
        'problem':
            'The asset is back at zero since ${dateToString(lines.last.fieldDateTime.value)}: sold or ended, '
            'but the account is still open.',
        'fix': 'The user closes the account in the app.',
      });
    }
    final DateTime? last = lines.lastOrNull?.fieldDateTime.value;
    if (!account.isClosed() && end.abs() >= _minAmount && last != null && last.isBefore(_yearsAgo(_inactiveYears))) {
      problems.add(<String, Object>{
        'kind': 'inactive',
        'problem':
            'Nothing recorded since ${dateToString(last)}, but the asset still shows '
            '${aiRoundToCents(end)}.',
        'fix':
            'Ask the user: if it was sold or ended, record the sale (a transfer to the account that got the money) '
            'and any gain or loss, then close the account; if it is still owned, update its value.',
      });
    }
    final Set<Transaction> linkable = <Transaction>{};
    for (final Transaction t in lines.where((Transaction t) => !t.isTransfer)) {
      final List<Transaction> others = _otherSides(t);
      if (others.isNotEmpty) {
        linkable.add(t);
        problems.add(<String, Object>{
          'kind': 'not_linked',
          'problem':
              'The other side of this line is in ${others.first.accountName} but not linked, so the money '
              'counts as spending or income instead of moving between your accounts.',
          'transaction': aiTransactionRow(t),
          'other_side': aiTransactionRow(others.first),
          'fix': 'link_transfer ${t.uniqueId} with ${others.first.uniqueId}.',
        });
      }
    }
    final double largest = lines.fold(
      0.0,
      (double m, Transaction t) => _amountOf(t).abs() > m ? _amountOf(t).abs() : m,
    );
    final List<Transaction> noDestination = lines
        .where(
          (Transaction t) =>
              _kindOf(t) == _kindOutNoDestination &&
              t.fieldCategoryId.value == _unsetId &&
              !linkable.contains(t) &&
              _amountOf(t).abs() >= largest * _significantShare,
        )
        .toList();
    // While the asset still holds value, money out with no destination is a market-value drop; a categorized drop
    // (depreciation) always is.
    if (noDestination.isNotEmpty && (isSold || problems.any((Map<String, Object> p) => p['kind'] == 'below_zero'))) {
      problems.add(<String, Object>{
        'kind': 'no_destination',
        'problem':
            'Money left the asset with no account receiving it. Fine for a market-value drop; but a sale, '
            'or a share paid to someone, belongs in the account that got the money.',
        'transactions': noDestination.take(_maxRowsPerProblem).map(aiTransactionRow).toList(),
        if (noDestination.length > _maxRowsPerProblem) 'more_transactions': noDestination.length - _maxRowsPerProblem,
        'fix': 'Ask the user which account got each one, then link_transfer it with the deposit there.',
      });
    }
    final Set<Transaction> twice = <Transaction>{};
    for (final Transaction t in lines.where(
      (Transaction t) => _kindOf(t) == _kindInNoSource && !linkable.contains(t),
    )) {
      final List<Transaction> payments = _paymentsOf(t);
      if (payments.isNotEmpty) {
        twice.add(t);
        problems.add(_countedTwice(t, payments.first));
      }
    }
    final int lastOut = lines.lastIndexWhere((Transaction t) => _amountOf(t) < 0);
    final List<Transaction> gains = lines
        .skip(lastOut + 1)
        .where(
          (Transaction t) =>
              _kindOf(t) == _kindInNoSource && !linkable.contains(t) && !twice.contains(t) && !_isGainCategory(t),
        )
        .toList();
    if (isSold && gains.isNotEmpty) {
      problems.add(<String, Object>{
        'kind': 'gain_without_category',
        'problem':
            'The asset is sold, but the gain recorded after the sale has no income or gain category, so it '
            'never shows in income reports.',
        'transactions': gains.take(_maxRowsPerProblem).map(aiTransactionRow).toList(),
        'fix': 'Ask the user, then set_category with one of gain_categories.',
        'gain_categories': _gainCategories(data),
      });
    }
  }

  /// Returns the index of the lowest balance of the longest stretch below zero lasting more than [_maxDipDays]
  /// (or still below zero at the end), or null when there is none: a sale recorded a day before its gain is not one.
  int? _longestBelowZero() {
    int? worst;
    int start = -1;
    for (int i = 0; i <= lines.length; i++) {
      final bool below = i < lines.length && balances[i] <= -_minAmount;
      if (below && start < 0) {
        start = i;
      } else if (!below && start >= 0) {
        final DateTime until = i < lines.length ? lines[i].fieldDateTime.value! : DateTime.now();
        if (i == lines.length || until.difference(lines[start].fieldDateTime.value!).inDays > _maxDipDays) {
          for (int j = start; j < i; j++) {
            if (worst == null || balances[j] < balances[worst]) {
              worst = j;
            }
          }
        }
        start = -1;
      }
    }
    return worst;
  }

  /// Returns the problem of a cost [added] to the asset with no source that [payment], in another account, also
  /// records as spending: what the user must do if it was a repair or an improvement.
  Map<String, Object> _countedTwice(Transaction added, Transaction payment) {
    final double amount = _amountOf(added);
    final double paid = _amountOf(payment).abs();
    final Transaction? lastChange = lines
        .where(
          (Transaction t) =>
              _kindOf(t) == _kindInNoSource && t.fieldDateTime.value!.isAfter(added.fieldDateTime.value!),
        )
        .lastOrNull;
    String keepEnd(double change) => lastChange != null
        ? '; to keep the balance, the user changes the later value change ${lastChange.uniqueId} from '
              '${aiRoundToCents(_amountOf(lastChange))} to ${aiRoundToCents(_amountOf(lastChange) + change)}'
        : '; the balance then ends at ${aiRoundToCents(end - change)}';
    return <String, Object>{
      'kind': 'counted_twice',
      'problem':
          'Added to the asset with no source account, and also paid as spending in ${payment.accountName}: '
          'the same cost counted twice.',
      'transaction': aiTransactionRow(added),
      'payment': aiTransactionRow(payment),
      'ask_the_user': 'Was it a repair (restores, adds no value: spending) or an improvement that added value?',
      'if_repair': 'The user deletes ${added.uniqueId} in the app${keepEnd(amount)}.',
      'if_improvement':
          'The user changes ${added.uniqueId} to ${aiRoundToCents(paid)} in the app, then '
          'link_transfer it with ${payment.uniqueId}${keepEnd(amount - paid)}.',
    };
  }

  /// Returns the transactions of other accounts that could be the other side of [t] as a transfer, closest first.
  List<Transaction> _otherSides(Transaction t) =>
      all.where((Transaction o) => canLinkAsTransfer(t, o) && _daysApart(t, o) <= _maxLinkDays).toList()
        ..sort((Transaction a, Transaction b) => _daysApart(t, a).compareTo(_daysApart(t, b)));

  /// Returns the spending in other accounts that looks like the payment of [added]: the same amount within days,
  /// or a close amount within a month that names the asset (the last level of the account's name). Closest amount first.
  List<Transaction> _paymentsOf(Transaction added) {
    final double amount = _amountOf(added);
    final String name = _normalized(account.fieldName.value.split(_levelSeparator).last);
    double gap(Transaction t) => (_amountOf(t).abs() - amount).abs();
    return all
        .where(
          (Transaction t) =>
              t.fieldAccountId.value != account.uniqueId &&
              !t.isTransfer &&
              _amountOf(t) < 0 &&
              ((gap(t) < _minAmount && _daysApart(added, t) <= _maxLinkDays) ||
                  (gap(t) <= amount * _paymentTolerance &&
                      _daysApart(added, t) <= _maxPaymentDays &&
                      _mentions(t, name))),
        )
        .toList()
      ..sort((Transaction a, Transaction b) => gap(a).compareTo(gap(b)));
  }

  /// Returns the lines as a markdown table the model shows as it is.
  String _table() {
    final StringBuffer table = StringBuffer('| Date | Payee | Amount | Balance | Kind |\n|---|---|--:|--:|---|\n');
    for (int i = 0; i < lines.length && i < _maxLines; i++) {
      final Transaction t = lines[i];
      final String name = t.isTransfer ? aiPayeeOrTransferName(t) : t.payeeName;
      table.writeln(
        '| ${dateToString(t.fieldDateTime.value)} | ${name.replaceAll('|', '/')} | ${aiRoundToCents(_amountOf(t))} '
        '| ${aiRoundToCents(balances[i])} | ${_kindOf(t)} |',
      );
    }
    return table.toString();
  }
}

/// Returns the kind of the asset line [t].
String _kindOf(Transaction t) => t.isTransfer
    ? (_amountOf(t) < 0 ? _kindTransferOut : _kindTransferIn)
    : (_amountOf(t) < 0 ? _kindOutNoDestination : _kindInNoSource);

/// Returns the categories of [data] whose name says gain, as rows the model can pass to set_category.
List<Map<String, Object>> _gainCategories(Data data) => data.categories
    .iterableList()
    .where((Category c) => !c.isDeleted && c.fieldName.value.toLowerCase().contains('gain'))
    .map((Category c) => <String, Object>{'id': c.uniqueId, 'name': c.fieldName.value})
    .toList();

/// True when [t] is in an income or investment category, where a gain belongs.
bool _isGainCategory(Transaction t) {
  final CategoryType? type = t.category?.fieldType.value;
  return type == CategoryType.income || type == CategoryType.investment;
}

/// True when the payee, category or memo of [t] names the asset [name] (normalized, see [_normalized]): its whole
/// name, so a common word of it (insurance, house) is not enough.
bool _mentions(Transaction t, String name) =>
    name.isNotEmpty && _normalized('${t.payeeName} ${t.categoryName} ${t.fieldMemo.value}').contains(name);

/// Returns [text] in lowercase with only its letters and digits, so "T-Bird" and "TBIRD" compare equal.
String _normalized(String text) => text.toLowerCase().replaceAll(_notAlphanumeric, '');

/// True when [t] counts: not deleted, dated, not voided.
bool _isLive(Transaction t) =>
    !t.isDeleted && t.fieldDateTime.value != null && t.fieldStatus.value != TransactionStatus.voided;

/// Returns the signed amount of [t].
double _amountOf(Transaction t) => t.fieldAmount.value.asDouble();

/// Returns the sum of the amounts of [transactions].
double _sum(Iterable<Transaction> transactions) =>
    transactions.fold(0.0, (double total, Transaction t) => total + _amountOf(t));

/// Returns the number of calendar days between [a] and [b].
int _daysApart(Transaction a, Transaction b) => _day(a).difference(_day(b)).inDays.abs();

/// Returns the calendar day of [t], unaffected by time of day or daylight saving.
DateTime _day(Transaction t) {
  final DateTime date = t.fieldDateTime.value!;
  return DateTime.utc(date.year, date.month, date.day);
}

/// Returns today's date [years] years ago.
DateTime _yearsAgo(int years) {
  final DateTime now = DateTime.now();
  return DateTime(now.year - years, now.month, now.day);
}
