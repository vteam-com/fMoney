import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

const double _padding = 8.0;

/// Chart of amounts by name (accounts, categories, payees…) that the user can view as bars, donuts or a Sankey;
/// the choice is remembered for every panel.
class BreakdownChart extends StatelessWidget {
  /// Creates the chart of [list], with amounts in [currency]; [barChart], when given, replaces the bars of [list].
  const BreakdownChart({super.key, required this.list, this.currency = Constants.defaultCurrency, this.barChart});

  /// Chart shown for the Bar view instead of bars of [list], for example the amounts of one item over time.
  final Widget? barChart;

  /// ISO 4217 code of the amounts.
  final String currency;

  /// One amount per name.
  final List<PairXYY> list;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PreferenceController.to,
      builder: (BuildContext context, Widget? _) {
        final ChartViewAs viewAs = PreferenceController.to.chartViewAs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(_padding),
              child: mySegmentSelector(
                context: context,
                segments: <ButtonSegment<int>>[
                  ButtonSegment<int>(
                    value: ChartViewAs.bar.index,
                    label: Text(AppL10n.tr(AppTranslationKeys.chartViewBar)),
                  ),
                  ButtonSegment<int>(
                    value: ChartViewAs.pie.index,
                    label: Text(AppL10n.tr(AppTranslationKeys.chartViewPie)),
                  ),
                  ButtonSegment<int>(
                    value: ChartViewAs.sankey.index,
                    label: Text(AppL10n.tr(AppTranslationKeys.sankey)),
                  ),
                ],
                selectedId: viewAs.index,
                onSelectionChanged: (int index) => PreferenceController.to.setChartViewAs(ChartViewAs.values[index]),
              ),
            ),
            Expanded(child: _buildView(context, viewAs)),
          ],
        );
      },
    );
  }

  /// Builds one donut per sign, side by side; each is titled only when there are both.
  Widget _buildDonuts() {
    final List<BreakdownSide> sides = <BreakdownSide>[
      breakdownSide(list, 1),
      breakdownSide(list, -1),
    ].where((BreakdownSide side) => side.entries.isNotEmpty).toList();
    final List<String> titles = <String>[
      AppL10n.tr(AppTranslationKeys.sankeyMoneyIn),
      AppL10n.tr(AppTranslationKeys.sankeyMoneyOut),
    ];
    return Padding(
      padding: const EdgeInsets.all(_padding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int index = 0; index < sides.length; index++) ...<Widget>[
            if (index > 0) gapHuge(),
            Expanded(
              child: DonutChart(
                side: sides[index],
                currency: currency,
                title: sides.length > 1 ? titles[index] : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds the tooltip of a Sankey node: its amount and its share of its side.
  Widget _buildSankeyTooltip(SanKeyEntry entry, Color color) {
    return TrendTooltipWidget(
      title: entry.name,
      entries: <TrendTooltipEntry>[
        TrendTooltipEntry(
          color: color,
          label: AppL10n.tr(AppTranslationKeys.amount),
          value: getAmountAsStringUsingCurrency(entry.value, iso4217code: currency),
        ),
        if (entry.share != 0)
          TrendTooltipEntry(
            color: color,
            label: AppL10n.tr(AppTranslationKeys.sankeyShare),
            value: formatSankeyPercent(entry.share),
          ),
      ],
    );
  }

  /// Builds the chart drawn as [viewAs].
  Widget _buildView(BuildContext context, ChartViewAs viewAs) {
    if (viewAs == ChartViewAs.bar) {
      return barChart ?? Chart(list: list, currency: currency);
    }
    if (list.isEmpty) {
      return CenterMessage(message: AppL10n.tr(AppTranslationKeys.noChartToDisplay));
    }
    switch (viewAs) {
      case ChartViewAs.bar:
      case ChartViewAs.pie:
        return _buildDonuts();
      case ChartViewAs.sankey:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(_padding),
          child: SankeyWidget(
            data: breakdownSankeyData(list),
            colors: SankeyColors(darkTheme: Theme.of(context).brightness == Brightness.dark),
            compactView: context.isWidthSmall,
            tooltipBuilder: _buildSankeyTooltip,
          ),
        );
    }
  }
}
