import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/screen_width_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/views/panels/charts/breakdown_chart_helper.dart';
import 'package:money/views/panels/charts/donut_chart.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Chart of amounts by name (accounts, categories, payees…) drawn as bars, donuts or a Sankey, as picked in the
/// side panel header; the choice is remembered for every panel.
class BreakdownChart extends StatelessWidget {
  /// Creates the chart of [list], with amounts in [currency]; [barChart], when given, replaces the bars of [list].
  const BreakdownChart({
    super.key,
    required this.list,
    this.currency = Constants.defaultCurrency,
    this.barChart,
    this.maxBars,
  });

  /// Chart shown for the Bar view instead of bars of [list], for example the amounts of one item over time.
  final Widget? barChart;

  /// ISO 4217 code of the amounts.
  final String currency;

  /// One amount per name.
  final List<PairXYY> list;

  /// When given, the Bar view shows only this many of the largest amounts, largest first; the donuts and the
  /// Sankey still show every amount, folding the smallest into one "Other" entry.
  final int? maxBars;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PreferenceController.to,
      builder: (BuildContext context, Widget? _) {
        return _buildView(context, PreferenceController.to.chartViewAs);
      },
    );
  }

  /// Entries of the Bar view: all of [list], or its [maxBars] largest amounts, largest first.
  List<PairXYY> _bars() {
    final int? limit = maxBars;
    if (limit == null) {
      return list;
    }
    return (<PairXYY>[...list]..sort(breakdownByLargest)).take(limit).toList();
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
      padding: const EdgeInsets.all(SizeForPadding.normal),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int index = 0; index < sides.length; index++) ...<Widget>[
            if (index > 0) gapGiant(),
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
            value: formatPercent(entry.share),
          ),
      ],
    );
  }

  /// Builds the chart drawn as [viewAs].
  Widget _buildView(BuildContext context, ChartViewAs viewAs) {
    if (viewAs == ChartViewAs.bar) {
      return barChart ?? Chart(list: _bars(), currency: currency);
    }
    if (list.isEmpty) {
      return CenterMessage.noData();
    }
    switch (viewAs) {
      case ChartViewAs.bar:
      case ChartViewAs.pie:
        return _buildDonuts();
      case ChartViewAs.sankey:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(SizeForPadding.normal),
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
