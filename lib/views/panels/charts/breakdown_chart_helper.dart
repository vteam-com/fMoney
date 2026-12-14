import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';

/// Most entries one side of a breakdown shows; the smaller ones fold into one "Other" entry.
const int breakdownMaxEntries = 8;

/// Entries of one sign of a breakdown, largest amount first; [folded] is true when the last one is "Other".
typedef BreakdownSide = ({List<PairXYY> entries, bool folded});

/// Returns the entries of [list] whose amount has [sign] (1 or -1), largest amount first, with the smallest
/// folded into one "Other (n)" entry so that at most [breakdownMaxEntries] remain.
BreakdownSide breakdownSide(List<PairXYY> list, int sign) =>
    _folded(list.where((PairXYY e) => e.yValue1.sign == sign).toList());

/// Returns the entries of [list] above or below zero, largest amount without its sign first, folded like
/// [breakdownSide]; a folded "Other" nets the amounts it groups.
BreakdownSide breakdownAll(List<PairXYY> list) => _folded(list.where((PairXYY e) => e.yValue1 != 0).toList());

/// Sorts [side] by amount without its sign, largest first, folding the smallest into one "Other (n)" entry so that
/// at most [breakdownMaxEntries] remain.
BreakdownSide _folded(List<PairXYY> side) {
  side.sort(breakdownByLargest);
  if (side.length <= breakdownMaxEntries) {
    return (entries: side, folded: false);
  }
  final List<PairXYY> rest = side.sublist(breakdownMaxEntries - 1);
  final PairXYY other = PairXYY(breakdownOtherName(rest.length), breakdownTotal(rest));
  return (entries: <PairXYY>[...side.take(breakdownMaxEntries - 1), other], folded: true);
}

/// Orders [a] before [b] when its amount without its sign is larger, to list the largest entries first.
int breakdownByLargest(PairXYY a, PairXYY b) => b.yValue1.abs().compareTo(a.yValue1.abs());

/// Whether the entry at [index] of [side] is the "Other" that folds its smallest entries.
bool breakdownIsOther(BreakdownSide side, int index) => side.folded && index == side.entries.length - 1;

/// Name of the "Other (n)" entry that folds [count] entries.
String breakdownOtherName(int count) =>
    AppL10n.tr(AppTranslationKeys.sankeyOther, params: <String, String>{'count': '$count'});

/// Sum of the amounts of [entries].
double breakdownTotal(List<PairXYY> entries) =>
    entries.fold(0.0, (double sum, PairXYY e) => sum + e.yValue1.toDouble());

/// Room [entries] take on a chart drawn by size: the sum of their amounts without their signs.
double breakdownRoom(List<PairXYY> entries) =>
    entries.fold(0.0, (double sum, PairXYY e) => sum + e.yValue1.abs().toDouble());

/// Sankey of [list]: positive amounts flow in from the left, negative ones out to the right, and the net amount
/// shows in the middle when there are both.
SankeyData breakdownSankeyData(List<PairXYY> list) {
  final BreakdownSide incomes = breakdownSide(list, 1);
  final BreakdownSide expenses = breakdownSide(list, -1);
  final double totalIn = breakdownTotal(incomes.entries);
  final double totalOut = breakdownTotal(expenses.entries);
  final bool hasBothSides = totalIn != 0 && totalOut != 0;
  final String total = AppL10n.tr(AppTranslationKeys.total);
  return SankeyData(
    incomes: _sankeyEntries(incomes, totalIn),
    expenses: _sankeyEntries(expenses, totalOut),
    destinations: const <SanKeyEntry>[],
    incomeTotal: SanKeyEntry(
      name: hasBothSides ? AppL10n.tr(AppTranslationKeys.sankeyMoneyIn) : total,
      value: totalIn,
      kind: SankeyEntryKind.total,
    ),
    expenseTotal: SanKeyEntry(
      name: hasBothSides ? AppL10n.tr(AppTranslationKeys.sankeyMoneyOut) : total,
      value: totalOut,
      kind: SankeyEntryKind.total,
    ),
    savedTotal: SanKeyEntry(
      name: AppL10n.tr(AppTranslationKeys.chartNet),
      value: hasBothSides ? totalIn + totalOut : 0,
      kind: SankeyEntryKind.total,
    ),
    categorizedRatio: 1,
  );
}

/// Sankey nodes of [side], each with its share of [sideTotal].
List<SanKeyEntry> _sankeyEntries(BreakdownSide side, double sideTotal) => <SanKeyEntry>[
  for (int index = 0; index < side.entries.length; index++)
    SanKeyEntry(
      name: side.entries[index].xText,
      value: side.entries[index].yValue1.toDouble(),
      share: side.entries[index].yValue1 / sideTotal,
      kind: breakdownIsOther(side, index) ? SankeyEntryKind.other : SankeyEntryKind.category,
    ),
];

/// Sums [transactions] by the name [nameOf] gives each one, using [amountOf] (the native amount by default); the
/// sums come in the order their names first appear.
List<PairXYY> sumByName(
  Iterable<Transaction> transactions,
  String Function(Transaction) nameOf, {
  double Function(Transaction)? amountOf,
}) => sumAmountsByName(transactions, nameOf, amountOf ?? (Transaction t) => t.fieldAmount.value.asDouble());

/// Sums the amount [amountOf] gives each of [items] by the name [nameOf] gives it; the sums come in the order their
/// names first appear.
List<PairXYY> sumAmountsByName<T>(Iterable<T> items, String Function(T) nameOf, double Function(T) amountOf) {
  final Map<String, double> sums = <String, double>{};
  for (final T item in items) {
    final double amount = amountOf(item);
    sums.update(nameOf(item), (double sum) => sum + amount, ifAbsent: () => amount);
  }
  return <PairXYY>[for (final MapEntry<String, double> e in sums.entries) PairXYY(e.key, e.value)];
}

/// Name of the top-level category of [t], or of the unknown category when it has none.
String topCategoryNameOf(Transaction t) {
  final Category category = Data().categories.get(t.fieldCategoryId.value) ?? Data().categories.unknown;
  return Data().categories.getTopAncestor(category).name;
}
