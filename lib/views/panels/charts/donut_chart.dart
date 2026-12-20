import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/widgets/charts/chart_hatch_gradient_model.dart';
import 'package:money/widgets/charts/chart_palette_helper.dart';
import 'package:money/widgets/pure/color_swatch_box_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const double _ringRatio = 0.38;

/// Share of the ring's thickness a part's badge takes, up to [_badgeMaxSide].
const double _badgeRatio = 0.6;

/// Widest a part's badge gets, however thick the ring.
const double _badgeMaxSide = 28;

/// How many badge widths of arc a part needs to show its badge, so badges never crowd small parts.
const double _badgeRoom = 1.5;

/// Where a badge sits across its ring: halfway between the ring's inner and outer edges.
const double _badgeCentered = 0.5;
const double _hoverGrowth = 6;

const double _sliceGap = 2;
const double _percentWidth = 44;
const double _legendMaxWidth = 320;

/// Widest the donut gets, however much room it has: past this it only grows emptier, so the room left over goes
/// around it, as Apple's charts do.
const double _maxDiameter = 800;

/// Narrower than this, the legend goes under the donut instead of beside it.
const double _sideBySideMinWidth = 440;

/// Width a legend row needs besides its amount: padding, swatch, gaps, the shortest useful name and the share.
const double _legendRowWidthWithoutAmount = 140;
const double _highlightAlpha = 0.12;

/// Size of the chevron telling whether a legend row's items are listed.
const double _chevronSize = 16;

/// Donut of one side of a breakdown, with a legend giving each slice its name, amount and share.
///
/// Hovering a slice or its legend row highlights both. With [parts], the ring shows the parts instead, each in a shade
/// of its slice's color, and the legend lists each slice with its parts under it. Each slice or part takes room for
/// its amount without its sign, and its share is of the room they all take.
class DonutChart extends StatefulWidget {
  /// Creates the donut of [side], with amounts in [currency], an optional [title] above it, an optional [center] in
  /// its hole, and optional [parts] that break its slices down.
  const DonutChart({
    super.key,
    required this.side,
    required this.currency,
    this.title,
    this.center,
    this.parts,
    this.badgeOf,
    this.belowZeroHatched = false,
    this.itemsOf,
  });

  /// Builds the badge of a slice or part, such as a flag, or null for none; it shows before its name in the legend,
  /// and on its arc when the arc has room for it. On a ring of parts, a slice's badge shows on its largest part when
  /// that part has none of its own.
  final Widget? Function(PairXYY entry)? badgeOf;

  /// Whether the slices and parts on the ring whose amounts are below zero show in stripes of their own color, there
  /// and on their legend swatch, for a donut that mixes amounts above and below zero.
  final bool belowZeroHatched;

  /// Shown in the hole of the donut, such as a total, scaled down to fit it.
  final Widget? center;

  /// ISO 4217 code of the amounts.
  final String currency;

  /// Lists what makes up a slice or part, such as its accounts, or none; a legend row with items opens on a click to
  /// list them under it.
  final List<PairXYY> Function(PairXYY entry)? itemsOf;

  /// Breakdown of each slice of [side], in the same order; the parts of a slice add up to it and take its place on
  /// the ring.
  final List<List<PairXYY>>? parts;

  /// Slices, largest first; the last one is "Other" when folded.
  final BreakdownSide side;

  /// Heading with the total, shown when the chart has a donut per sign.
  final String? title;
  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart> {
  /// Index of the highlighted slice, or -1.
  int _hovered = -1;

  /// Index of the highlighted part, counted across all slices' parts in order, or -1.
  int _hoveredPart = -1;

  /// Keys of the open legend rows: "s" and a slice's index, or "p" and a part's.
  final Set<String> _opened = <String>{};
  @override
  Widget build(BuildContext context) {
    final bool darkTheme = Theme.of(context).brightness == Brightness.dark;
    final List<PairXYY> entries = widget.side.entries;
    final double total = breakdownTotal(entries);
    final List<List<PairXYY>> parts = widget.parts ?? const <List<PairXYY>>[];
    final List<Color> colors = <Color>[
      for (int index = 0; index < entries.length; index++)
        breakdownIsOther(widget.side, index)
            ? chartOtherColor(darkTheme: darkTheme)
            : chartSeriesColor(index, darkTheme: darkTheme),
    ];
    final Color background = getColorTheme(context).surface;
    final List<List<Color>> partColors = <List<Color>>[
      for (int index = 0; index < parts.length; index++)
        <Color>[
          for (int part = 0; part < parts[index].length; part++)
            chartShadeColor(colors[index], part, parts[index].length, background: background),
        ],
    ];
    // What is on the ring: the slices, or their parts when they have some
    final List<PairXYY> onRing = parts.isEmpty ? entries : <PairXYY>[for (final List<PairXYY> list in parts) ...list];
    final List<Color> ringColors = parts.isEmpty ? colors : <Color>[for (final List<Color> list in partColors) ...list];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (widget.title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: SizeForPadding.normal),
            child: Text(
              '${widget.title}  ${getAmountAsStringUsingCurrency(total, iso4217code: widget.currency)}',
              style: getTextTheme(context).titleSmall,
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext _, BoxConstraints constraints) {
              final Widget donut = _buildDonut(entries, parts, onRing, ringColors);
              final Widget legend = Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _legendMaxWidth),
                  child: _buildLegend(entries, colors, parts, partColors, onRing),
                ),
              );
              if (constraints.maxWidth < _sideBySideMinWidth) {
                // Too narrow for both side by side: the legend goes under the donut
                return Column(
                  children: <Widget>[
                    Expanded(child: donut),
                    gapNormal(),
                    legend,
                  ],
                );
              }
              // Beside its legend, the donut is as tall as the room, leaving the legend its widest; the pair is
              // centered so the room left over splits evenly on both sides
              final double side = min(
                min(constraints.maxHeight, _maxDiameter),
                constraints.maxWidth - _legendMaxWidth - SizeForPadding.huge,
              );
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  SizedBox(width: side, child: donut),
                  gapHuge(),
                  legend,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Badges of what is on the ring, [onRing], from those [wanted] for it, each fitted in a square that a ring [ring]
  /// thick inside a radius of [outer] has room for, or null where its arc is too small to hold it.
  List<Widget?> _arcBadges(List<PairXYY> onRing, List<Widget?> wanted, {required double outer, required double ring}) {
    final double side = min(ring * _badgeRatio, _badgeMaxSide);
    // Each arc's length, through the middle of the ring, is its share of the circumference there
    final double arcPerUnit = 2 * pi * (outer - ring / 2) / breakdownRoom(onRing);
    return <Widget?>[
      for (int index = 0; index < onRing.length; index++)
        if (wanted[index] == null || onRing[index].yValue1.abs() * arcPerUnit < side * _badgeRoom)
          null
        else
          SizedBox.square(
            dimension: side,
            child: FittedBox(child: wanted[index]),
          ),
    ];
  }

  /// Builds the ring, sized to fit its box up to [_maxDiameter] and centered in it: [onRing] in [ringColors], the slices of [entries] or, when there are
  /// [parts], those parts, each with its badge when its arc has room for it. A part grows when it or its slice is
  /// hovered.
  Widget _buildDonut(
    List<PairXYY> entries,
    List<List<PairXYY>> parts,
    List<PairXYY> onRing,
    List<Color> ringColors,
  ) {
    final List<int> sliceOf = <int>[
      for (int index = 0; index < parts.length; index++) ...List<int>.filled(parts[index].length, index),
    ];
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double side = min(min(constraints.maxWidth, constraints.maxHeight), _maxDiameter);
        final double outer = side / 2 - _hoverGrowth;
        if (outer <= 0) {
          return const SizedBox.shrink();
        }
        final double ring = outer * _ringRatio;
        // The largest square inside the hole holds the center content
        final double centerSide = (outer - ring) * sqrt2;
        // Sized to the ring, else the stack would take the center's size and miss touches on the ring around it
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned.fill(
                  child: _buildPie(
                    onRing,
                    ringColors,
                    badges: _arcBadges(onRing, _ringBadges(entries, parts), outer: outer, ring: ring),
                    isHovered: parts.isEmpty
                        ? (int index) => index == _hovered
                        : (int index) => index == _hoveredPart || sliceOf[index] == _hovered,
                    hole: outer - ring,
                    ring: ring,
                    onTouch: parts.isEmpty ? _hover : (int index) => _hover(-1, part: index),
                  ),
                ),
                if (widget.center != null)
                  SizedBox.square(
                    dimension: centerSide,
                    child: FittedBox(fit: BoxFit.scaleDown, child: widget.center),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds one row per slice: color swatch, name, amount and share of the ring, in aligned columns; a narrow legend
  /// leaves out the amounts. A slice with parts opens on a click to list them under it, and a slice or part with items
  /// to list its items; all start closed. Only what is [onRing] lists items, and shares are of the room it all takes.
  Widget _buildLegend(
    List<PairXYY> entries,
    List<Color> colors,
    List<List<PairXYY>> parts,
    List<List<Color>> partColors,
    List<PairXYY> onRing,
  ) {
    // A slice with parts takes the room of its parts
    final List<double> slicesRoom = <double>[
      for (int index = 0; index < entries.length; index++)
        parts.isEmpty ? entries[index].yValue1.abs().toDouble() : breakdownRoom(parts[index]),
    ];
    final double ringRoom = breakdownRoom(onRing);
    // Only what is on the ring, [onRing], lists items
    final Map<PairXYY, List<PairXYY>> itemsOf = Map<PairXYY, List<PairXYY>>.identity()
      ..addEntries(<MapEntry<PairXYY, List<PairXYY>>>[
        for (final PairXYY entry in onRing)
          MapEntry<PairXYY, List<PairXYY>>(entry, widget.itemsOf?.call(entry) ?? const <PairXYY>[]),
      ]);
    final List<String> amounts = <String>[
      for (final PairXYY entry in <PairXYY>[
        ...entries,
        ...onRing,
        for (final List<PairXYY> items in itemsOf.values) ...items,
      ])
        getAmountAsStringUsingCurrency(entry.yValue1, iso4217code: widget.currency),
    ];
    final double amountWidth = amounts.map(_textWidth).fold(0.0, max);
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool showAmounts = constraints.maxWidth >= amountWidth + _legendRowWidthWithoutAmount;
        final List<Widget> rows = <Widget>[];

        // Adds the row of [entry], with its [share] of the ring, under [key], then, when it is open, what [addChildren] adds, or else its items
        // starting where its swatch does
        void addRow(
          PairXYY entry,
          Color color, {
          required double share,
          required String key,
          required bool highlighted,
          required VoidCallback onEnter,
          Widget? badge,
          required int depth,
          VoidCallback? addChildren,
        }) {
          final List<PairXYY> items = itemsOf[entry] ?? const <PairXYY>[];
          final bool canOpen = addChildren != null || items.isNotEmpty;
          final bool open = canOpen && _opened.contains(key);
          rows.add(
            _buildLegendRow(
              entry,
              color,
              share: share,
              highlighted: highlighted,
              onEnter: onEnter,
              onTap: canOpen ? () => _toggle(key) : null,
              opened: canOpen ? open : null,
              badge: badge,
              // A slice with parts is not on the ring, so it is never striped
              hatched: addChildren == null && _isHatched(entry),
              depth: depth,
              showAmounts: showAmounts,
              amountWidth: amountWidth,
            ),
          );
          if (open) {
            addChildren?.call();
            for (final PairXYY item in items) {
              rows.add(
                _buildLegendRow(
                  item,
                  null,
                  share: item.yValue1.abs() / ringRoom,
                  depth: depth,
                  showAmounts: showAmounts,
                  amountWidth: amountWidth,
                ),
              );
            }
          }
        }

        int firstPart = 0;
        for (int index = 0; index < entries.length; index++) {
          final int slice = index;
          final int first = firstPart;
          final List<PairXYY> sliceParts = index < parts.length ? parts[index] : const <PairXYY>[];
          firstPart += sliceParts.length;
          addRow(
            entries[index],
            colors[index],
            share: slicesRoom[index] / ringRoom,
            key: 's$index',
            highlighted: index == _hovered,
            onEnter: () => _hover(slice),
            badge: widget.badgeOf?.call(entries[index]),
            depth: 0,
            addChildren: sliceParts.isEmpty
                ? null
                : () {
                    for (int i = 0; i < sliceParts.length; i++) {
                      final int flat = first + i;
                      addRow(
                        sliceParts[i],
                        partColors[slice][i],
                        share: sliceParts[i].yValue1.abs() / ringRoom,
                        key: 'p$flat',
                        highlighted: flat == _hoveredPart,
                        onEnter: () => _hover(-1, part: flat),
                        badge: widget.badgeOf?.call(sliceParts[i]),
                        depth: 1,
                      );
                    }
                  },
          );
        }
        return ListView(shrinkWrap: true, children: rows);
      },
    );
  }

  /// Builds the legend row of [entry], [depth] levels in, with its [share] of the ring and a column [amountWidth]
  /// wide for its amount when [showAmounts]. A slice or part has its [color] swatch, striped when [hatched], and its
  /// [badge] before its name, is tinted when [highlighted] and calls [onEnter] when pointed at; when [opened] is not
  /// null, it shows whether what it lists is open, and a click calls [onTap]. An item, without [color], has no swatch,
  /// so its name starts where its row's swatch does.
  Widget _buildLegendRow(
    PairXYY entry,
    Color? color, {
    required double share,
    bool highlighted = false,
    VoidCallback? onEnter,
    VoidCallback? onTap,
    bool? opened,
    Widget? badge,
    bool hatched = false,
    required int depth,
    required bool showAmounts,
    required double amountWidth,
  }) {
    final TextStyle? secondary = getSecondaryTextStyle(context);
    final Widget row = Container(
      color: highlighted && color != null ? color.withValues(alpha: _highlightAlpha) : null,
      padding: EdgeInsets.only(
        top: SizeForPadding.nano,
        bottom: SizeForPadding.nano,
        left: SizeForPadding.normal + depth * SizeForPadding.huge,
        right: SizeForPadding.normal,
      ),
      child: Row(
        children: <Widget>[
          if (color != null) ColorSwatchBox(color, gradient: hatched ? ChartHatchGradient(color) : null),
          if (badge != null) ...<Widget>[badge, gapSmall()],
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Text(entry.xText, overflow: TextOverflow.ellipsis, style: color == null ? secondary : null),
                ),
                if (opened != null) Icon(opened ? Icons.expand_less : Icons.expand_more, size: _chevronSize),
              ],
            ),
          ),
          gapNormal(),
          if (showAmounts)
            SizedBox(
              width: amountWidth,
              child: buildFieldWidgetForAmount(value: entry.yValue1, currency: widget.currency),
            ),
          SizedBox(
            width: _percentWidth,
            child: Text(formatPercent(share), textAlign: TextAlign.end, style: secondary),
          ),
        ],
      ),
    );
    if (onEnter == null) {
      return row;
    }
    return MouseRegion(
      onEnter: (PointerEnterEvent _) => onEnter(),
      onExit: (PointerExitEvent _) => _hover(-1),
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              expanded: opened,
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }

  /// Builds the slices of [entries] in [colors], [ring] thick around a hole of radius [hole], growing those
  /// [isHovered] and showing each one's badge of [badges] in the middle of its ring; [onTouch] gets the index of the
  /// slice under the pointer, or -1.
  Widget _buildPie(
    List<PairXYY> entries,
    List<Color> colors, {
    List<Widget?> badges = const <Widget?>[],
    required bool Function(int index) isHovered,
    required double hole,
    required double ring,
    required void Function(int index) onTouch,
  }) {
    return PieChart(
      // A new key when the slice count changes stops fl_chart animating between lists of different lengths.
      key: ValueKey<int>(entries.length),
      PieChartData(
        centerSpaceRadius: hole,
        sectionsSpace: _sliceGap,
        sections: <PieChartSectionData>[
          for (int index = 0; index < entries.length; index++)
            PieChartSectionData(
              value: entries[index].yValue1.abs().toDouble(),
              color: colors[index],
              radius: isHovered(index) ? ring + _hoverGrowth : ring,
              gradient: _isHatched(entries[index]) ? ChartHatchGradient(colors[index]) : null,
              showTitle: false,
              badgeWidget: index < badges.length ? badges[index] : null,
              badgePositionPercentageOffset: _badgeCentered,
            ),
        ],
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, PieTouchResponse? response) => onTouch(
            event.isInterestedForInteractions ? response?.touchedSection?.touchedSectionIndex ?? -1 : -1,
          ),
        ),
      ),
    );
  }

  /// Highlights the slice at [index] or, with [part], the part at that index across all slices' parts; -1 for none.
  void _hover(int index, {int part = -1}) {
    if (index != _hovered || part != _hoveredPart) {
      setState(() {
        _hovered = index;
        _hoveredPart = part;
      });
    }
  }

  /// Whether [entry] shows in stripes: when it is below zero and [DonutChart.belowZeroHatched] asks for it.
  bool _isHatched(PairXYY entry) => widget.belowZeroHatched && entry.yValue1 < 0;

  /// Badge of each slice of [entries] for the ring or, when there are [parts], of each part: its own, or for the
  /// largest part of a slice without one, its slice's.
  List<Widget?> _ringBadges(List<PairXYY> entries, List<List<PairXYY>> parts) {
    if (parts.isEmpty) {
      return <Widget?>[for (final PairXYY entry in entries) widget.badgeOf?.call(entry)];
    }
    final List<Widget?> badges = <Widget?>[];
    for (int index = 0; index < parts.length; index++) {
      final PairXYY? largest = parts[index].fold(
        null,
        (PairXYY? a, PairXYY b) => a == null || breakdownByLargest(a, b) > 0 ? b : a,
      );
      for (final PairXYY part in parts[index]) {
        badges.add(
          widget.badgeOf?.call(part) ?? (identical(part, largest) ? widget.badgeOf?.call(entries[index]) : null),
        );
      }
    }
    return badges;
  }

  /// Width of [text] in the default text style, in the tabular figures amounts use.
  double _textWidth(String text) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.copyWith(fontFeatures: tabularFigures),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// Opens the legend row of [key], or closes it.
  void _toggle(String key) => setState(() => _opened.contains(key) ? _opened.remove(key) : _opened.add(key));
}
