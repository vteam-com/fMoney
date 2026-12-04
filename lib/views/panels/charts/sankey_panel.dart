import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/charts/sankey_data_helper.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';
import 'package:money/widgets/sankey/sankey_painter_widget.dart';
import 'package:money/widgets/state/theme_controller.dart';

const double _containerPadding = 8.0;
const double _swatchSize = 12.0;
const double _tooltipTextLightening = 0.5;
const int _maxTooltipBreakdown = 8;
const String _pathSeparator = ':';
const String _yearStart = '-01-01';
const String _yearEnd = '-12-31';

/// Cash flow Sankey for a range of years: incomes flow into expenses and savings, savings flow to accounts.
///
/// Amounts can be shown as totals or yearly/monthly averages; clicking a category shows its subcategories.
class SankeyPanel extends StatefulWidget {
  /// Creates the panel for the years [minYear] to [maxYear].
  const SankeyPanel({required this.minYear, required this.maxYear, super.key});

  /// Last year shown.
  final int maxYear;

  /// First year shown.
  final int minYear;

  @override
  State<SankeyPanel> createState() => _SankeyPanelState();
}

class _SankeyPanelState extends State<SankeyPanel> {
  SankeyAveraging _averaging = SankeyAveraging.total;

  /// Category branch drilled into; null for all categories.
  String? _drillPath;

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = AppScope.of(context).themeController;
    final SankeyColors colors = SankeyColors(darkTheme: themeController.isDarkTheme);
    final SankeyData data = buildSankeyData(
      minYear: widget.minYear,
      maxYear: widget.maxYear,
      drillPath: _drillPath,
      averaging: _averaging,
    );
    final bool isEmpty = data.incomes.isEmpty && data.expenses.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(_containerPadding),
          child: Wrap(
            spacing: SizeForPadding.huge,
            runSpacing: SizeForPadding.normal,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _buildAveragingSelector(),
              if (_drillPath != null) _buildBreadcrumb(_drillPath!),
              _buildLegendItem(colors.colorIncome, AppL10n.tr(AppTranslationKeys.sankeyEarnedIncome)),
              _buildLegendItem(colors.colorInvestment, AppL10n.tr(AppTranslationKeys.sankeyInvestmentIncome)),
              _buildLegendItem(colors.colorExpense, AppL10n.tr(AppTranslationKeys.expenses)),
              _buildLegendItem(colors.colorNet, AppL10n.tr(AppTranslationKeys.sankeySaved)),
              _buildLegendItem(colors.colorUncategorized, AppL10n.tr(AppTranslationKeys.sankeyUncategorized)),
              if (_drillPath == null && !isEmpty)
                Text(
                  AppL10n.tr(
                    AppTranslationKeys.sankeyCoverage,
                    params: <String, String>{'percent': formatSankeyPercent(data.categorizedRatio)},
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _containerPadding),
          child: Text(AppL10n.tr(AppTranslationKeys.sankeyHint), style: getTextTheme(context).bodySmall),
        ),
        Expanded(
          child: isEmpty
              ? CenterMessage.noTransaction()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(_containerPadding),
                  child: SankeyWidget(
                    data: data,
                    colors: colors,
                    compactView: context.isWidthSmall,
                    tooltipBuilder: _buildTooltip,
                    onDrillDown: (SanKeyEntry entry) => setState(() => _drillPath = entry.path),
                    onOpenTransactions: _openTransactions,
                  ),
                ),
        ),
      ],
    );
  }

  /// Builds the Total / Per year / Per month selector.
  Widget _buildAveragingSelector() {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(value: SankeyAveraging.total.index, label: Text(AppL10n.tr(AppTranslationKeys.total))),
        ButtonSegment<int>(
          value: SankeyAveraging.perYear.index,
          label: Text(AppL10n.tr(AppTranslationKeys.sankeyAveragePerYear)),
        ),
        ButtonSegment<int>(
          value: SankeyAveraging.perMonth.index,
          label: Text(AppL10n.tr(AppTranslationKeys.sankeyAveragePerMonth)),
        ),
      ],
      selectedId: _averaging.index,
      onSelectionChanged: (int index) => setState(() => _averaging = SankeyAveraging.values[index]),
    );
  }

  /// Builds the links back to "All categories" and to each level above [drillPath].
  Widget _buildBreadcrumb(String drillPath) {
    final List<String> levels = drillPath.split(_pathSeparator);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        TextButton(
          onPressed: () => setState(() => _drillPath = null),
          child: Text(AppL10n.tr(AppTranslationKeys.sankeyAllCategories)),
        ),
        for (int depth = 1; depth <= levels.length; depth++) ...<Widget>[
          const Icon(Icons.chevron_right),
          TextButton(
            onPressed: depth == levels.length
                ? null
                : () => setState(() => _drillPath = levels.take(depth).join(_pathSeparator)),
            child: Text(levels[depth - 1]),
          ),
        ],
      ],
    );
  }

  /// Builds a legend entry: a [color] square followed by [label].
  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: _swatchSize,
          height: _swatchSize,
          margin: const EdgeInsets.only(right: SizeForPadding.medium),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(SizeForRadius.small)),
        ),
        Text(label),
      ],
    );
  }

  /// Builds the tooltip of a node for [entry] drawn in [color]: amount, share, count, change, gross flows and parts.
  Widget _buildTooltip(SanKeyEntry entry, Color color) {
    final Color textColor = Color.lerp(color, Colors.white, _tooltipTextLightening)!;
    final double? change = entry.change;

    /// Builds one tooltip row.
    TrendTooltipEntry row(String label, String value) =>
        TrendTooltipEntry(color: textColor, label: label, value: value);

    return TrendTooltipWidget(
      title: entry.name,
      entries: <TrendTooltipEntry>[
        row(AppL10n.tr(AppTranslationKeys.amount), getAmountAsShorthandText(entry.value)),
        if (entry.share != 0)
          row(
            AppL10n.tr(AppTranslationKeys.sankeyShare),
            entry.kind == SankeyEntryKind.total
                ? AppL10n.tr(
                    AppTranslationKeys.sankeyOfIncome,
                    params: <String, String>{'percent': formatSankeyPercent(entry.share.abs())},
                  )
                : formatSankeyPercent(entry.share),
          ),
        if (entry.transactionCount > 0) row(AppL10n.tr(AppTranslationKeys.transactions), '${entry.transactionCount}'),
        if (change != null) row(AppL10n.tr(AppTranslationKeys.sankeyChangeVsPrevious), formatSankeyChange(change)),
        if (entry.moneyIn != 0 && entry.moneyOut != 0) ...<TrendTooltipEntry>[
          row(AppL10n.tr(AppTranslationKeys.sankeyMoneyIn), getAmountAsShorthandText(entry.moneyIn)),
          row(AppL10n.tr(AppTranslationKeys.sankeyMoneyOut), getAmountAsShorthandText(entry.moneyOut)),
        ],
        for (final SanKeyEntry part in entry.breakdown.take(_maxTooltipBreakdown))
          row(part.name, getAmountAsShorthandText(part.value)),
      ],
    );
  }

  /// Opens the Transactions view on the categories of [entry] within the selected years.
  void _openTransactions(SanKeyEntry entry) {
    MenuEntry.toTransactions(
      transactionId: -1,
      filters: FieldFilters(<FieldFilter>[
        transactionsOfCategoriesFilter(entry.categoryNames),
        FieldFilter(
          fieldName: columnIdDate,
          byDateRange: true,
          strings: <String>['${widget.minYear}$_yearStart', '${widget.maxYear}$_yearEnd'],
        ),
      ]),
    ).onPressed();
  }
}
