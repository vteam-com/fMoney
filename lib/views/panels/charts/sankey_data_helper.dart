import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_interface.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/widgets/sankey/sankey_averaging_model.dart';
import 'package:money/widgets/sankey/sankey_data_model.dart';
import 'package:money/widgets/sankey/sankey_entry_kind_model.dart';
import 'package:money/widgets/sankey/sankey_entry_model.dart';

const String _pathSeparator = ':';
const int _breakdownSize = 3;
const int _minFoldCount = 2;
const double _smallShare = 0.01;
const double _cent = 0.01;
const double _majorityRatio = 0.5;
const double _zero = 0.0;

/// One categorized money movement: a transaction, or one split line of it.
typedef _Line = ({String category, CategoryType type, double amount});

/// The money movements of one period, ignoring transfers, plus the net change of each account group.
typedef _Period = ({List<_Line> lines, List<double> uncategorized, Map<String, double> accountGroups, int months});

/// Builds the Sankey content for the years [minYear] to [maxYear].
///
/// Each category branch is netted and shown on the side its net amount falls on. With [drillPath]
/// only that category branch is shown, one level deeper. [averaging] scales every amount.
SankeyData buildSankeyData({
  required int minYear,
  required int maxYear,
  String? drillPath,
  SankeyAveraging averaging = SankeyAveraging.total,
}) {
  final _Period current = _collectPeriod(minYear, maxYear);
  final int yearSpan = maxYear - minYear + 1;
  final _Period previous = _collectPeriod(minYear - yearSpan, minYear - 1);
  final double scale = _scaleFor(averaging, current.months);
  final int baseDepth = drillPath == null ? 0 : _depthOf(drillPath);

  final Map<String, List<_Line>> byNode = _groupByNode(current.lines, drillPath, baseDepth);
  final Map<String, double> previousNet = _groupByNode(previous.lines, drillPath, baseDepth).map(
    (String path, List<_Line> lines) => MapEntry<String, double>(path, _sumLines(lines)),
  );
  final bool showUncategorized = drillPath == null && current.uncategorized.isNotEmpty;
  final double uncategorizedNet = _sum(current.uncategorized);

  // Side totals, needed for the shares
  final Iterable<double> nets = <double>[
    ...byNode.values.map(_sumLines),
    if (showUncategorized) uncategorizedNet,
  ];
  final double incomeSum = _sum(nets.where((double v) => v > _zero));
  final double expenseSum = _sum(nets.where((double v) => v < _zero));

  final List<SanKeyEntry> nodes = <SanKeyEntry>[
    for (final MapEntry<String, List<_Line>> node in byNode.entries)
      _categoryNode(
        path: node.key,
        lines: node.value,
        scale: scale,
        sideTotal: _sumLines(node.value) > _zero ? incomeSum : expenseSum,
        change: _change(_sumLines(node.value), current.months, previousNet[node.key], previous.months),
      ),
    if (showUncategorized)
      _amountsNode(
        name: AppL10n.tr(AppTranslationKeys.sankeyUncategorized),
        amounts: current.uncategorized,
        kind: SankeyEntryKind.uncategorized,
        scale: scale,
        sideTotal: uncategorizedNet > _zero ? incomeSum : expenseSum,
        change: _change(uncategorizedNet, current.months, _sum(previous.uncategorized), previous.months),
      ),
  ];

  final List<SanKeyEntry> incomes = _foldSmall(_sortedBySize(nodes.where((SanKeyEntry e) => e.value > _zero)));
  final List<SanKeyEntry> expenses = _foldSmall(_sortedBySize(nodes.where((SanKeyEntry e) => e.value < _zero)));

  // Previous period totals, for the change of the center nodes
  final Iterable<double> previousNets = <double>[
    ...previousNet.values,
    if (drillPath == null) _sum(previous.uncategorized),
  ];
  final double previousIncome = _sum(previousNets.where((double v) => v > _zero));
  final double previousExpense = _sum(previousNets.where((double v) => v < _zero));
  final double saved = incomeSum + expenseSum;

  final List<SanKeyEntry> destinations = drillPath == null
      ? _destinations(current.accountGroups, saved, scale)
      : <SanKeyEntry>[];

  return SankeyData(
    incomes: incomes,
    expenses: expenses,
    destinations: destinations,
    categorizedRatio: _categorizedRatio(current),
    incomeTotal: SanKeyEntry(
      name: AppL10n.tr(AppTranslationKeys.incomes),
      value: incomeSum * scale,
      kind: SankeyEntryKind.total,
      change: _change(incomeSum, current.months, previousIncome, previous.months),
      transactionCount: _countOf(incomes),
      breakdown: _incomeBreakdown(incomes),
    ),
    expenseTotal: SanKeyEntry(
      name: AppL10n.tr(AppTranslationKeys.expenses),
      value: expenseSum * scale,
      kind: SankeyEntryKind.total,
      share: incomeSum == _zero ? _zero : expenseSum.abs() / incomeSum,
      change: _change(expenseSum, current.months, previousExpense, previous.months),
      transactionCount: _countOf(expenses),
    ),
    savedTotal: SanKeyEntry(
      name: AppL10n.tr(saved < _zero ? AppTranslationKeys.sankeyOverspent : AppTranslationKeys.sankeySaved),
      value: saved * scale,
      kind: SankeyEntryKind.total,
      share: incomeSum == _zero ? _zero : saved / incomeSum,
      change: _change(saved, current.months, previousIncome + previousExpense, previous.months),
      breakdown: destinations,
    ),
  );
}

/// Collects the categorized lines, uncategorized amounts and account group changes of [minYear] to [maxYear].
_Period _collectPeriod(int minYear, int maxYear) {
  final List<_Line> lines = <_Line>[];
  final List<double> uncategorized = <double>[];
  final Map<String, double> accountGroups = <String, double>{};
  DateTime? first;
  DateTime? last;

  /// Files [amount] under the category [categoryId], or as uncategorized.
  void addLine(int categoryId, double amount) {
    final Category? category = Data().categories.get(categoryId);
    if (category == null) {
      uncategorized.add(amount);
    } else {
      lines.add((category: category.fieldName.value, type: category.fieldType.value, amount: amount));
    }
  }

  for (final Transaction t in Data().transactions.iterableList()) {
    final DateTime? date = t.fieldDateTime.value;
    if (date == null || date.year < minYear || date.year > maxYear) {
      continue;
    }
    if (first == null || date.isBefore(first)) {
      first = date;
    }
    if (last == null || date.isAfter(last)) {
      last = date;
    }

    // Every transaction, transfers included, changes the balance of its account
    final String group = _accountGroupOf(Data().accounts.get(t.fieldAccountId.value));
    accountGroups[group] = (accountGroups[group] ?? _zero) + t.fieldAmount.value.asDouble();

    if (t.isSplit) {
      for (final TransactionSplit split in t.splits) {
        if (split.fieldTransferId.value == unsetId) {
          addLine(split.fieldCategoryId.value, split.fieldAmount.value.asDouble());
        }
      }
    } else if (!t.isTransfer) {
      addLine(t.fieldCategoryId.value, t.fieldAmount.value.asDouble());
    }
  }

  final int months = first == null || last == null ? 0 : monthIndexOf(last) - monthIndexOf(first) + 1;
  return (lines: lines, uncategorized: uncategorized, accountGroups: accountGroups, months: months);
}

/// Returns the translation key of the group of accounts [account] belongs to.
String _accountGroupOf(Account? account) {
  switch (account?.fieldType.value) {
    case AccountType.savings:
    case AccountType.checking:
    case AccountType.moneyMarket:
    case AccountType.cash:
      return AppTranslationKeys.sankeyBankAndCash;
    case AccountType.investment:
    case AccountType.retirement:
      return AppTranslationKeys.investments;
    case AccountType.credit:
    case AccountType.loan:
    case AccountType.creditLine:
      return AppTranslationKeys.sankeyDebtPaydown;
    default:
      return AppTranslationKeys.assets;
  }
}

/// Returns the factor turning a total over [months] into the [averaging] amount.
double _scaleFor(SankeyAveraging averaging, int months) {
  if (months == 0) {
    return 1;
  }
  switch (averaging) {
    case SankeyAveraging.total:
      return 1;
    case SankeyAveraging.perYear:
      return monthsPerYear / months;
    case SankeyAveraging.perMonth:
      return 1 / months;
  }
}

/// Groups the [lines] inside [drillPath] (all lines when null) by the category path one level below it.
Map<String, List<_Line>> _groupByNode(List<_Line> lines, String? drillPath, int baseDepth) {
  final Map<String, List<_Line>> byNode = <String, List<_Line>>{};
  for (final _Line line in lines) {
    if (drillPath == null || line.category == drillPath || line.category.startsWith('$drillPath$_pathSeparator')) {
      (byNode[_pathAt(line.category, baseDepth + 1)] ??= <_Line>[]).add(line);
    }
  }
  return byNode;
}

/// Builds the node of the category branch [path] from its [lines].
SanKeyEntry _categoryNode({
  required String path,
  required List<_Line> lines,
  required double scale,
  required double sideTotal,
  required double? change,
}) {
  final int depth = _depthOf(path);
  final double net = _sumLines(lines);
  final double moneyIn = _sum(lines.map((_Line l) => l.amount).where((double v) => v > _zero));
  final double investmentIn = _sum(
    lines
        .where((_Line l) => l.type == CategoryType.investment || l.type == CategoryType.saving)
        .map((_Line l) => l.amount)
        .where((double v) => v > _zero),
  );

  // Net of each subcategory one level down
  final Map<String, double> subNets = <String, double>{};
  for (final _Line line in lines) {
    final String subPath = _pathAt(line.category, depth + 1);
    subNets[subPath] = (subNets[subPath] ?? _zero) + line.amount;
  }
  final List<SanKeyEntry> breakdown = subNets.length < _minFoldCount
      ? <SanKeyEntry>[]
      : _sortedBySize(
          subNets.entries.map(
            (MapEntry<String, double> e) => SanKeyEntry(name: _leafOf(e.key), value: e.value * scale, path: e.key),
          ),
        ).take(_breakdownSize).toList();

  return SanKeyEntry(
    name: _leafOf(path),
    value: net * scale,
    kind: net > _zero && investmentIn > moneyIn * _majorityRatio
        ? SankeyEntryKind.investment
        : SankeyEntryKind.category,
    path: path,
    share: sideTotal == _zero ? _zero : net / sideTotal,
    change: change,
    transactionCount: lines.length,
    moneyIn: moneyIn * scale,
    moneyOut: (net - moneyIn) * scale,
    breakdown: breakdown,
    categoryNames: (lines.map((_Line l) => l.category).toSet().toList()..sort()),
    canDrillDown: lines.any((_Line l) => _depthOf(l.category) > depth),
  );
}

/// Builds a node named [name] from raw [amounts].
SanKeyEntry _amountsNode({
  required String name,
  required List<double> amounts,
  required SankeyEntryKind kind,
  required double scale,
  required double sideTotal,
  required double? change,
}) {
  final double net = _sum(amounts);
  final double moneyIn = _sum(amounts.where((double v) => v > _zero));
  return SanKeyEntry(
    name: name,
    value: net * scale,
    kind: kind,
    share: sideTotal == _zero ? _zero : net / sideTotal,
    change: change,
    transactionCount: amounts.length,
    moneyIn: moneyIn * scale,
    moneyOut: (net - moneyIn) * scale,
  );
}

/// Folds the categories under 1% of their side into one "Other" node, when there are at least two of them.
List<SanKeyEntry> _foldSmall(List<SanKeyEntry> entries) {
  final List<SanKeyEntry> small = entries
      .where((SanKeyEntry e) => e.kind != SankeyEntryKind.uncategorized && e.share < _smallShare)
      .toList();
  if (small.length < _minFoldCount) {
    return entries;
  }
  return <SanKeyEntry>[
    ...entries.where((SanKeyEntry e) => !small.contains(e)),
    SanKeyEntry(
      name: breakdownOtherName(small.length),
      value: _sum(small.map((SanKeyEntry e) => e.value)),
      kind: SankeyEntryKind.other,
      share: _sum(small.map((SanKeyEntry e) => e.share)),
      transactionCount: _countOf(small),
      moneyIn: _sum(small.map((SanKeyEntry e) => e.moneyIn)),
      moneyOut: _sum(small.map((SanKeyEntry e) => e.moneyOut)),
      breakdown: small,
      categoryNames: small.expand((SanKeyEntry e) => e.categoryNames).toList(),
    ),
  ];
}

/// Splits the income nodes into earned and investment income; empty when there is no investment income.
List<SanKeyEntry> _incomeBreakdown(List<SanKeyEntry> incomes) {
  final double investment = _sum(
    incomes.where((SanKeyEntry e) => e.kind == SankeyEntryKind.investment).map((SanKeyEntry e) => e.value),
  );
  if (investment == _zero) {
    return <SanKeyEntry>[];
  }
  final double earned = _sum(incomes.map((SanKeyEntry e) => e.value)) - investment;
  return <SanKeyEntry>[
    SanKeyEntry(name: AppL10n.tr(AppTranslationKeys.sankeyEarnedIncome), value: earned),
    SanKeyEntry(name: AppL10n.tr(AppTranslationKeys.sankeyInvestmentIncome), value: investment),
  ];
}

/// Lists where the [saved] amount went: the change of each account group, plus the transfers to accounts not tracked.
List<SanKeyEntry> _destinations(Map<String, double> accountGroups, double saved, double scale) {
  final Map<String, double> groups = Map<String, double>.of(accountGroups);
  final double untracked = saved - _sum(accountGroups.values);
  if (untracked.abs() >= _cent) {
    groups[AppTranslationKeys.sankeyUntrackedTransfers] = untracked;
  }
  groups.removeWhere((String _, double v) => v.abs() < _cent);
  final double sameSignTotal = _sum(groups.values.where((double v) => v.sign == saved.sign));
  return _sortedBySize(
    groups.entries.map(
      (MapEntry<String, double> e) => SanKeyEntry(
        name: AppL10n.tr(e.key),
        value: e.value * scale,
        kind: SankeyEntryKind.destination,
        share: e.value.sign == saved.sign && sameSignTotal != _zero ? e.value / sameSignTotal : _zero,
      ),
    ),
  );
}

/// Part of the money moved in [period] that has a category, from 0 to 1.
double _categorizedRatio(_Period period) {
  final double categorized = _sum(period.lines.map((_Line l) => l.amount.abs()));
  final double uncategorized = _sum(period.uncategorized.map((double v) => v.abs()));
  final double all = categorized + uncategorized;
  return all == _zero ? 1 : categorized / all;
}

/// Change of the monthly average from [previous] over [previousMonths] to [current] over [months], on magnitudes;
/// null when either period is empty or the amounts are on different sides.
double? _change(double current, int months, double? previous, int previousMonths) {
  if (previous == null || months == 0 || previousMonths == 0 || previous == _zero || current.sign != previous.sign) {
    return null;
  }
  final double currentMonthly = current.abs() / months;
  final double previousMonthly = previous.abs() / previousMonths;
  return (currentMonthly - previousMonthly) / previousMonthly;
}

/// Returns [entries] largest amount first.
List<SanKeyEntry> _sortedBySize(Iterable<SanKeyEntry> entries) =>
    entries.toList()..sort((SanKeyEntry a, SanKeyEntry b) => b.value.abs().compareTo(a.value.abs()));

/// Returns the first [depth] levels of the category path [name].
String _pathAt(String name, int depth) => name.split(_pathSeparator).take(depth).join(_pathSeparator);

/// Returns the number of levels in the category path [name].
int _depthOf(String name) => name.split(_pathSeparator).length;

/// Returns the last level of the category path [name].
String _leafOf(String name) => name.split(_pathSeparator).last;

/// Sums the amounts of [lines].
double _sumLines(List<_Line> lines) => _sum(lines.map((_Line l) => l.amount));

/// Sums [values].
double _sum(Iterable<double> values) => values.fold(_zero, (double total, double v) => total + v);

/// Sums the transaction counts of [entries].
int _countOf(List<SanKeyEntry> entries) => entries.fold(0, (int total, SanKeyEntry e) => total + e.transactionCount);
