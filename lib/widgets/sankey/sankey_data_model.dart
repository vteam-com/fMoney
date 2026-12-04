import 'package:money/widgets/sankey/sankey_entry_model.dart';

/// Everything the Sankey chart shows for one period.
class SankeyData {
  /// Creates the chart content.
  const SankeyData({
    required this.incomes,
    required this.expenses,
    required this.destinations,
    required this.incomeTotal,
    required this.expenseTotal,
    required this.savedTotal,
    required this.categorizedRatio,
  });

  /// Part of the money moved (ignoring transfers) that has a category, from 0 to 1.
  final double categorizedRatio;

  /// Account groups the saved money went to (positive) or was drawn from (negative); empty when drilled down.
  final List<SanKeyEntry> destinations;

  /// Center node for all the money out.
  final SanKeyEntry expenseTotal;

  /// Money out, largest first; values are negative.
  final List<SanKeyEntry> expenses;

  /// Center node for all the money in, broken down into earned and investment income.
  final SanKeyEntry incomeTotal;

  /// Money in, largest first.
  final List<SanKeyEntry> incomes;

  /// Center node for what is left: positive when saved, negative when overspent.
  final SanKeyEntry savedTotal;
}
