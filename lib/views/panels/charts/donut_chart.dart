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
/// Hovering a slice or its legend row highlights both.
class DonutChart extends StatefulWidget {
  /// Creates the donut of [side], with amounts in [currency], an optional [title] above it and an optional [center]
  /// in its hole.
  const DonutChart({super.key, required this.side, required this.currency, this.title, this.center});

  /// Shown in the hole of the donut, such as a total, scaled down to fit it.
  final Widget? center;

  /// ISO 4217 code of the amounts.
  final String currency;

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
              final Widget donut = Expanded(child: _buildDonut(entries, colors));
              final Widget legend = Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _legendMaxWidth),
                  child: _buildLegend(entries, colors, total),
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

  /// Builds the ring of slices, sized to fit its box.
  Widget _buildDonut(List<PairXYY> entries, List<Color> colors) {
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double outer = min(constraints.maxWidth, constraints.maxHeight) / 2 - _hoverGrowth;
        if (outer <= 0) {
          return const SizedBox.shrink();
        }
        final double ring = outer * _ringRatio;
        // The largest square inside the hole holds the center content
        final double centerSide = (outer - ring) * sqrt2;
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned.fill(
              child: _buildPie(entries, colors, outer: outer, ring: ring),
            ),
            if (widget.center != null)
              SizedBox.square(
                dimension: centerSide,
                child: FittedBox(fit: BoxFit.scaleDown, child: widget.center),
              ),
          ],
        );
      },
    );
  }

  /// Builds one row per slice: color swatch, name, amount and share, in aligned columns; a narrow legend leaves out
  /// the amounts.
  Widget _buildLegend(List<PairXYY> entries, List<Color> colors, double total) {
    final List<String> amounts = <String>[
      for (final PairXYY entry in entries) getAmountAsStringUsingCurrency(entry.yValue1, iso4217code: widget.currency),
    ];
    final double amountWidth = amounts.map(_textWidth).fold(0.0, max);
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) => _buildLegendRows(
        entries,
        colors,
        total,
        showAmounts: constraints.maxWidth >= amountWidth + _legendRowWidthWithoutAmount,
        amountWidth: amountWidth,
      ),
    );
  }

  /// Builds the rows of [_buildLegend], with a column [amountWidth] wide for the amounts when [showAmounts].
  Widget _buildLegendRows(
    List<PairXYY> entries,
    List<Color> colors,
    double total, {
    required bool showAmounts,
    required double amountWidth,
  }) {
    final TextStyle? secondary = getTextTheme(
      context,
    ).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant);
    return ListView(
      shrinkWrap: true,
      children: <Widget>[
        for (int index = 0; index < entries.length; index++)
          MouseRegion(
            onEnter: (PointerEnterEvent _) => _hover(index),
            onExit: (PointerExitEvent _) => _hover(-1),
            child: Container(
              color: index == _hovered ? colors[index].withValues(alpha: _highlightAlpha) : null,
              padding: const EdgeInsets.symmetric(
                vertical: SizeForPadding.nano,
                horizontal: SizeForPadding.normal,
              ),
              child: Row(
                children: <Widget>[
                  ColorSwatchBox(colors[index]),
                  Expanded(child: Text(entries[index].xText, overflow: TextOverflow.ellipsis)),
                  gapNormal(),
                  if (showAmounts)
                    SizedBox(
                      width: amountWidth,
                      child: buildFieldWidgetForAmount(value: entries[index].yValue1, currency: widget.currency),
                    ),
                  SizedBox(
                    width: _percentWidth,
                    child: Text(
                      formatSankeyPercent(total == 0 ? 0 : entries[index].yValue1 / total),
                      textAlign: TextAlign.end,
                      style: secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Builds the slices of [entries] in [colors], [ring] thick around a hole of radius [outer] minus [ring].
  Widget _buildPie(List<PairXYY> entries, List<Color> colors, {required double outer, required double ring}) {
    return PieChart(
      // A new key when the slice count changes stops fl_chart animating between lists of different lengths.
      key: ValueKey<int>(entries.length),
      PieChartData(
        centerSpaceRadius: outer - ring,
        sectionsSpace: _sliceGap,
        sections: <PieChartSectionData>[
          for (int index = 0; index < entries.length; index++)
            PieChartSectionData(
              value: entries[index].yValue1.abs().toDouble(),
              color: colors[index],
              radius: index == _hovered ? ring + _hoverGrowth : ring,
              showTitle: false,
            ),
        ],
        pieTouchData: PieTouchData(
          touchCallback: (FlTouchEvent event, PieTouchResponse? response) {
            final int index = event.isInterestedForInteractions
                ? response?.touchedSection?.touchedSectionIndex ?? -1
                : -1;
            _hover(index);
          },
        ),
      ),
    );
  }

  /// Highlights the slice at [index], or none for -1.
  void _hover(int index) {
    if (index != _hovered) {
      setState(() => _hovered = index);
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
