import 'package:money/widgets/sankey/sankey_entry_kind_model.dart';

/// One Sankey node: a named amount plus the details its tooltip shows.
class SanKeyEntry {
  /// Creates a node named [name] carrying [value] (positive for money in, negative for money out).
  const SanKeyEntry({
    required this.name,
    required this.value,
    this.kind = SankeyEntryKind.category,
    this.path = '',
    this.share = 0,
    this.change,
    this.transactionCount = 0,
    this.moneyIn = 0,
    this.moneyOut = 0,
    this.breakdown = const <SanKeyEntry>[],
    this.categoryNames = const <String>[],
    this.canDrillDown = false,
  });

  /// Largest parts of this node (subcategories, folded categories or account groups), largest first.
  final List<SanKeyEntry> breakdown;

  /// True when the node has subcategories to drill into.
  final bool canDrillDown;

  /// Full names of the categories whose transactions make up this node.
  final List<String> categoryNames;

  /// Change of the monthly average amount from the previous period of the same length, as a ratio; null when unknown.
  final double? change;

  /// What the node stands for.
  final SankeyEntryKind kind;

  /// Sum of the positive amounts, before netting.
  final double moneyIn;

  /// Sum of the negative amounts, before netting.
  final double moneyOut;

  /// Display name.
  final String name;

  /// Full category path the node groups, for example `House:Bills`; empty when not a category.
  final String path;

  /// Part of its side's total this node represents, from 0 to 1.
  final double share;

  /// Number of transactions and split lines in the node.
  final int transactionCount;

  /// Net amount, already scaled to the chosen averaging.
  final double value;
}
