import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/widgets/charts/chart_palette_helper.dart';
import 'package:money/widgets/pure/color_swatch_box_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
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

/// Narrower than this, the legend goes under the donut instead of beside it.
const double _sideBySideMinWidth = 440;

/// Width a legend row needs besides its amount: padding, swatch, gaps, the shortest useful name and the share.
const double _legendRowWidthWithoutAmount = 140;
const double _highlightAlpha = 0.12;

/// Donut of one side of a breakdown, with a legend giving each slice its name, amount and share.
///
/// Hovering a slice or its legend row highlights both. With [parts], the ring shows the parts instead, each in a shade
/// of its slice's color, and the legend lists each slice with its parts under it.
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
    this.partBadge,
  });

  /// Shown in the hole of the donut, such as a total, scaled down to fit it.
  final Widget? center;

  /// ISO 4217 code of the amounts.
  final String currency;

  /// Breakdown of each slice of [side], in the same order; the parts of a slice add up to it and take its place on
  /// the ring.
  final List<List<PairXYY>>? parts;

  /// Builds the badge of a part, such as a flag, or null for none; it shows on the part's arc when the arc has room
  /// for it, and before the part's name in the legend.
  final Widget? Function(PairXYY part)? partBadge;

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
  @override
  Widget build(BuildContext context) {
    final bool darkTheme = Theme.of(context).brightness == Brightness.dark;
    final List<PairXYY> entries = widget.side.entries;
    final double total = breakdownTotal(entries);
    final List<Color> colors = <Color>[
      for (int index = 0; index < entries.length; index++)
        widget.side.folded && index == entries.length - 1
            ? chartOtherColor(darkTheme: darkTheme)
            : chartSeriesColor(index, darkTheme: darkTheme),
    ];
    final List<List<PairXYY>> parts = widget.parts ?? const <List<PairXYY>>[];
    final Color background = getColorTheme(context).surface;
    final List<List<Color>> partColors = <List<Color>>[
      for (int index = 0; index < parts.length; index++)
        <Color>[
          for (int part = 0; part < parts[index].length; part++)
            chartShadeColor(colors[index], part, parts[index].length, background: background),
        ],
    ];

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
              final Widget donut = Expanded(child: _buildDonut(entries, colors, parts, partColors));
              final Widget legend = Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _legendMaxWidth),
                  child: _buildLegend(entries, colors, parts, partColors, total),
                ),
              );
              // The legend goes beside the donut when both fit, else under it
              return constraints.maxWidth >= _sideBySideMinWidth
                  ? Row(children: <Widget>[donut, gapHuge(), legend])
                  : Column(children: <Widget>[donut, gapNormal(), legend]);
            },
          ),
        ),
      ],
    );
  }

  /// Builds the badge of [part] to show on its arc, fitted in a square [side] wide, or null when it has none.
  Widget? _arcBadge(PairXYY part, double side) {
    final Widget? badge = widget.partBadge?.call(part);
    return badge == null
        ? null
        : SizedBox.square(
            dimension: side,
            child: FittedBox(child: badge),
          );
  }

  /// Builds the ring, sized to fit its box: the slices of [entries] in [colors] or, when there are [parts], those
  /// parts in [partColors], each with its badge when its arc has room for it.
  Widget _buildDonut(
    List<PairXYY> entries,
    List<Color> colors,
    List<List<PairXYY>> parts,
    List<List<Color>> partColors,
  ) {
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double side = min(constraints.maxWidth, constraints.maxHeight);
        final double outer = side / 2 - _hoverGrowth;
        if (outer <= 0) {
          return const SizedBox.shrink();
        }
        final double ring = outer * _ringRatio;
        // The largest square inside the hole holds the center content
        final double centerSide = (outer - ring) * sqrt2;
        // Sized to the ring, else the stack would take the center's size and miss touches on the ring around it
        return SizedBox.square(
          dimension: side,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                child: parts.isEmpty
                    ? _buildPie(
                        entries,
                        colors,
                        isHovered: (int index) => index == _hovered,
                        hole: outer - ring,
                        ring: ring,
                        onTouch: _hover,
                      )
                    : _buildPartsPie(parts, partColors, outer: outer, ring: ring),
              ),
              if (widget.center != null)
                SizedBox.square(
                  dimension: centerSide,
                  child: FittedBox(fit: BoxFit.scaleDown, child: widget.center),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Builds one row per slice, followed by one indented row per part of it: color swatch, name, amount and share, in
  /// aligned columns; a narrow legend leaves out the amounts.
  Widget _buildLegend(
    List<PairXYY> entries,
    List<Color> colors,
    List<List<PairXYY>> parts,
    List<List<Color>> partColors,
    double total,
  ) {
    final List<String> amounts = <String>[
      for (final PairXYY entry in <PairXYY>[...entries, for (final List<PairXYY> list in parts) ...list])
        getAmountAsStringUsingCurrency(entry.yValue1, iso4217code: widget.currency),
    ];
    final double amountWidth = amounts.map(_textWidth).fold(0.0, max);
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final bool showAmounts = constraints.maxWidth >= amountWidth + _legendRowWidthWithoutAmount;
        final List<Widget> rows = <Widget>[];
        int part = 0;
        for (int index = 0; index < entries.length; index++) {
          final int slice = index;
          rows.add(
            _buildLegendRow(
              entries[index],
              colors[index],
              total,
              highlighted: index == _hovered,
              onEnter: () => _hover(slice),
              indented: false,
              showAmounts: showAmounts,
              amountWidth: amountWidth,
            ),
          );
          for (int i = 0; i < (index < parts.length ? parts[index].length : 0); i++) {
            final int flat = part++;
            rows.add(
              _buildLegendRow(
                parts[index][i],
                partColors[index][i],
                total,
                highlighted: flat == _hoveredPart,
                onEnter: () => _hover(-1, part: flat),
                badge: widget.partBadge?.call(parts[index][i]),
                indented: true,
                showAmounts: showAmounts,
                amountWidth: amountWidth,
              ),
            );
          }
        }
        return ListView(shrinkWrap: true, children: rows);
      },
    );
  }

  /// Builds the legend row of [entry] in [color], with its share of [total], tinted when [highlighted], indented when
  /// it is a part of a slice, with its [badge] before its name, and with a column [amountWidth] wide for its amount
  /// when [showAmounts]; pointing at it calls [onEnter].
  Widget _buildLegendRow(
    PairXYY entry,
    Color color,
    double total, {
    required bool highlighted,
    required VoidCallback onEnter,
    Widget? badge,
    required bool indented,
    required bool showAmounts,
    required double amountWidth,
  }) {
    final TextStyle? secondary = getTextTheme(
      context,
    ).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant);
    return MouseRegion(
      onEnter: (PointerEnterEvent _) => onEnter(),
      onExit: (PointerExitEvent _) => _hover(-1),
      child: Container(
        color: highlighted ? color.withValues(alpha: _highlightAlpha) : null,
        padding: EdgeInsets.only(
          top: SizeForPadding.nano,
          bottom: SizeForPadding.nano,
          left: indented ? SizeForPadding.huge : SizeForPadding.normal,
          right: SizeForPadding.normal,
        ),
        child: Row(
          children: <Widget>[
            ColorSwatchBox(color),
            if (badge != null) ...<Widget>[badge, gapSmall()],
            Expanded(child: Text(entry.xText, overflow: TextOverflow.ellipsis)),
            gapNormal(),
            if (showAmounts)
              SizedBox(
                width: amountWidth,
                child: buildFieldWidgetForAmount(value: entry.yValue1, currency: widget.currency),
              ),
            SizedBox(
              width: _percentWidth,
              child: Text(
                formatSankeyPercent(total == 0 ? 0 : entry.yValue1 / total),
                textAlign: TextAlign.end,
                style: secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the ring of [parts] in [partColors], [ring] thick inside a radius of [outer]; a part grows when it or its
  /// slice is hovered, and shows its badge when its arc has room for it.
  Widget _buildPartsPie(
    List<List<PairXYY>> parts,
    List<List<Color>> partColors, {
    required double outer,
    required double ring,
  }) {
    final List<PairXYY> flatParts = <PairXYY>[for (final List<PairXYY> list in parts) ...list];
    final List<int> sliceOf = <int>[
      for (int index = 0; index < parts.length; index++) ...List<int>.filled(parts[index].length, index),
    ];
    final double badgeSide = min(ring * _badgeRatio, _badgeMaxSide);
    // Each part's arc length, through the middle of the ring, is its share of the circumference there
    final double arcPerUnit = 2 * pi * (outer - ring / 2) / breakdownTotal(flatParts);
    return _buildPie(
      flatParts,
      <Color>[for (final List<Color> list in partColors) ...list],
      badges: <Widget?>[
        for (final PairXYY part in flatParts)
          if (part.yValue1.abs() * arcPerUnit < badgeSide * _badgeRoom) null else _arcBadge(part, badgeSide),
      ],
      isHovered: (int index) => index == _hoveredPart || sliceOf[index] == _hovered,
      hole: outer - ring,
      ring: ring,
      onTouch: (int index) => _hover(-1, part: index),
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
}
