import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/sankey/sankey_colors_model.dart';
import 'package:money/widgets/sankey/sankey_data_model.dart';
import 'package:money/widgets/sankey/sankey_entry_kind_model.dart';
import 'package:money/widgets/sankey/sankey_entry_model.dart';
import 'package:money/widgets/sankey/sankey_helper.dart';
import 'package:money/widgets/sankey/sankey_node_model.dart';

const double _columnWidthDivisor = 5;
const double _gap = Constants.gapBetweenChannels;
const double _topOfCenters = _gap * 2;
const double _stackGapMultiplier = 5;
const double _channelNudge = 1;
const double _centerBlockMinHeight = 20;
const double _centerHeightCompact = 200;
const double _centerHeightRegular = 300;
const double _percentScale = 100;
const double _smallestShownPercent = 0.01;
const String _percentSign = '%';
const String _lessThanOnePercent = '<1%';
const String _arrowUp = '▲';
const String _arrowDown = '▼';
const String _labelSeparator = ' · ';
const String _nameSeparator = ': ';

/// A curved band from one node edge to another.
typedef SankeyLink = ({ChannelPoint start, ChannelPoint end, Color color});

/// Positions of every Sankey node and link for a given width.
///
/// Columns, left to right: income sources, the incomes total, the expenses and saved totals, expense targets.
/// Saved money flows to the account groups it went to, under the expenses; an overspent amount is fed by the
/// account groups it was drawn from, under the income sources.
class SankeyLayout {
  /// Lays out [data] in [width] using [colors]; [compact] shortens names and the center blocks.
  SankeyLayout.compute({
    required SankeyData data,
    required double width,
    required this.colors,
    required this.compact,
  }) : _columnWidth = width / _columnWidthDivisor {
    final double incomeTotal = data.incomeTotal.value;
    final double expenseTotal = data.expenseTotal.value.abs();
    if (incomeTotal + expenseTotal == 0) {
      height = 0;
      return;
    }
    final double center = width / 2;
    final double ratio = (compact ? _centerHeightCompact : _centerHeightRegular) / (incomeTotal + expenseTotal);

    final SankeyNode incomes = SankeyNode(
      rect: Rect.fromLTWH(
        center - _columnWidth,
        _topOfCenters,
        _columnWidth,
        _centerHeight(ratio, incomeTotal),
      ),
      label: _centerLabel(data.incomeTotal),
      color: colors.colorIncome,
      entry: data.incomeTotal,
    );
    final SankeyNode expenses = SankeyNode(
      rect: Rect.fromLTWH(center + _gap, _topOfCenters, _columnWidth, _centerHeight(ratio, expenseTotal)),
      label: _centerLabel(data.expenseTotal),
      color: colors.colorExpense,
      entry: data.expenseTotal,
    );

    final double leftBottom = _stack(data.incomes, 0, 0, incomes.rect);
    final double rightBottom = _stack(data.expenses, width - _columnWidth, 0, expenses.rect);

    // Incomes to expenses; a side without money gets no block
    final double savedHeight = incomes.rect.height - expenses.rect.height;
    if (incomeTotal > 0 && expenseTotal > 0) {
      links.add((
        start: ChannelPoint(incomes.rect.right, incomes.rect.top, incomes.rect.bottom - savedHeight),
        end: ChannelPoint(expenses.rect.left + _channelNudge, expenses.rect.top, expenses.rect.bottom),
        color: colors.colorExpense,
      ));
    }
    if (incomeTotal > 0) {
      nodes.add(incomes);
    }
    if (expenseTotal > 0) {
      nodes.add(expenses);
    }

    final double saved = data.savedTotal.value;
    if (saved != 0) {
      final bool isSaved = saved > 0;
      final SankeyNode net = SankeyNode(
        rect: Rect.fromLTWH(
          isSaved ? center + _gap : center - (_columnWidth + _gap),
          (isSaved ? expenses.rect.bottom : incomes.rect.bottom) + _gap,
          _columnWidth,
          max(_centerBlockMinHeight, ratio * saved.abs()),
        ),
        label: _centerLabel(data.savedTotal),
        color: colors.colorNet,
        entry: data.savedTotal,
      );
      links.add(
        isSaved
            ? (
                start: ChannelPoint(incomes.rect.right, incomes.rect.bottom - savedHeight, incomes.rect.bottom),
                end: ChannelPoint(net.rect.left + _channelNudge, net.rect.top, net.rect.bottom),
                color: colors.colorNet,
              )
            : (
                start: ChannelPoint(net.rect.right - _channelNudge, net.rect.top, net.rect.bottom),
                end: ChannelPoint(incomes.rect.right, incomes.rect.bottom, expenses.rect.bottom),
                color: colors.colorNet,
              ),
      );

      // Where the saved money went, or where the overspent money came from
      final List<SanKeyEntry> flows = data.destinations.where((SanKeyEntry e) => e.value.sign == saved.sign).toList();
      _stack(
        flows,
        isSaved ? width - _columnWidth : 0,
        max((isSaved ? rightBottom : leftBottom) + _gap * _stackGapMultiplier, net.rect.top),
        net.rect,
      );
      nodes.add(net);
    }

    height = nodes.fold(0.0, (double bottom, SankeyNode n) => max(bottom, n.rect.bottom)) + _gap;
  }

  /// Colors of the nodes and links.
  final SankeyColors colors;

  /// True to shorten the names and the center blocks for small screens.
  final bool compact;

  /// Height needed to show every node.
  late final double height;

  /// Bands between the nodes, in drawing order.
  final List<SankeyLink> links = <SankeyLink>[];

  /// Nodes, in drawing order; later ones are on top.
  final List<SankeyNode> nodes = <SankeyNode>[];

  final double _columnWidth;

  /// Returns the top-most node under [position], or null.
  SankeyNode? nodeAt(Offset position) {
    for (final SankeyNode node in nodes.reversed) {
      if (node.rect.contains(position)) {
        return node;
      }
    }
    return null;
  }

  /// Stacks [entries] from [top] in the column at [left] and links them to [target]; returns the bottom of the stack.
  double _stack(List<SanKeyEntry> entries, double left, double top, Rect target) {
    final double total = entries.fold(0.0, (double sum, SanKeyEntry e) => sum + e.value.abs());
    final double ratio = total == 0 ? 0 : target.height / total;
    final List<SankeyNode> stacked = <SankeyNode>[];
    double y = top;
    for (final SanKeyEntry entry in entries) {
      final double nodeHeight = max(Constants.minBlockHeight, entry.value.abs() * ratio);
      stacked.add(
        SankeyNode(
          rect: Rect.fromLTWH(left, y, _columnWidth, nodeHeight),
          label: _sideLabel(entry),
          color: _colorOf(entry),
          entry: entry,
        ),
      );
      y += nodeHeight + _gap;
    }

    // Each band takes a slice of the target in proportion to its node height
    final double heights = stacked.fold(0.0, (double sum, SankeyNode n) => sum + n.rect.height);
    double targetY = target.top;
    for (final SankeyNode node in stacked) {
      final double slice = target.height * node.rect.height / heights;
      final bool targetOnRight = target.center.dx > node.rect.center.dx;
      links.add((
        start: ChannelPoint(
          targetOnRight ? node.rect.right - _channelNudge : node.rect.left + _channelNudge,
          node.rect.top,
          node.rect.bottom,
        ),
        end: ChannelPoint(
          targetOnRight ? target.left + _channelNudge : target.right - _channelNudge,
          targetY,
          targetY + slice,
        ),
        color: node.color,
      ));
      targetY += slice;
    }
    nodes.addAll(stacked);
    return y;
  }

  /// Height of a center block for [total] at [ratio]: none without money, else at least [_centerBlockMinHeight].
  static double _centerHeight(double ratio, double total) => total == 0 ? 0 : max(_centerBlockMinHeight, ratio * total);

  /// Returns the fill color of the side node for [entry].
  Color _colorOf(SanKeyEntry entry) {
    switch (entry.kind) {
      case SankeyEntryKind.investment:
        return colors.colorInvestment;
      case SankeyEntryKind.uncategorized:
        return colors.colorUncategorized;
      case SankeyEntryKind.destination:
      case SankeyEntryKind.total:
        return colors.colorNet;
      case SankeyEntryKind.category:
      case SankeyEntryKind.other:
        return entry.value > 0 ? colors.colorIncome : colors.colorExpense;
    }
  }

  /// One-line label of a side node: name, amount, share and change.
  String _sideLabel(SanKeyEntry entry) {
    final String name = compact ? shortenLongText(entry.name) : entry.name;
    final double? change = entry.change;
    return '$name$_nameSeparator${getAmountAsShorthandText(entry.value)}'
        '$_labelSeparator${formatSankeyPercent(entry.share)}'
        '${change == null ? '' : ' ${formatSankeyChange(change)}'}';
  }

  /// Label of a center node: name, then amount with its share of income when it has one.
  String _centerLabel(SanKeyEntry entry) {
    return '${entry.name}${SharedStrings.lineFeed}${getAmountAsShorthandText(entry.value)}'
        '${entry.share == 0 ? '' : '$_labelSeparator${formatSankeyPercent(entry.share)}'}';
  }
}

/// Formats [ratio] as a whole percentage, showing "<1%" for small non-zero ratios.
String formatSankeyPercent(double ratio) {
  if (ratio != 0 && ratio.abs() < _smallestShownPercent) {
    return _lessThanOnePercent;
  }
  return '${(ratio * _percentScale).round()}$_percentSign';
}

/// Formats [change] as an arrow and a whole percentage, for example "▲12%".
String formatSankeyChange(double change) {
  return '${change < 0 ? _arrowDown : _arrowUp}${formatSankeyPercent(change.abs())}';
}
