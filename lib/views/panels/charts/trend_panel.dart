import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/transaction_type_helper.dart';
import 'package:money/data/models/field_filter_model.dart';
import 'package:money/data/models/field_filters_model.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/views/panels/charts/trend_tooltip_widget.dart';
import 'package:money/views/panels/models/recurring_expenses_model.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const int _unsetId = -1;
const int _oneInt = 1;
const double _zeroDouble = 0.0;
const double _tooltipMargin = 16.0;
const double _profitScale = 1.1;
const double _axisLabelFontSize = 10.0;
const double _axisReservedWidth = 120.0;
const double _axisReservedBottom = 30.0;
const double _barWidthWide = 20.0;
const double _barWidthNarrow = 10.0;
const double _barRadius = 8.0;
const int _barAlpha = 120;

/// Widget that displays recurring cashflow trends over time as a bar chart.
/// Shows income, expenses and profit/loss for each time period.
class PanelTrend extends StatefulWidget {
  const PanelTrend({
    super.key,
    required this.dateRangeSearch,
    required this.minYear,
    required this.maxYear,
    required this.viewRecurringAs,
    required this.includeAssetAccounts,
  });

  final DateRange dateRangeSearch;
  final bool includeAssetAccounts;
  final int maxYear;
  final int minYear;
  final CashflowViewAs viewRecurringAs;

  @override
  State<PanelTrend> createState() => _PanelTrendState();
}

/// State management for the PanelTrend widget.
/// Handles data preparation and chart rendering.
class _PanelTrendState extends State<PanelTrend> {
  /// Pointer position in the chart, where the tooltip is anchored.
  Offset? _hoverPosition;

  /// Bar group under the pointer, or null when no tooltip is shown.
  int? _hoveredGroupIndex;
  double maxY = _zeroDouble;
  double minY = _zeroDouble;
  Map<int, RecurringExpenses> yearCategoryIncomeExpenseSums = <int, RecurringExpenses>{};
  List<int> years = <int>[];
  @override
  void initState() {
    super.initState();
    _generateList();
  }

  @override
  void didUpdateWidget(covariant PanelTrend oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.minYear != oldWidget.minYear ||
        widget.maxYear != oldWidget.maxYear ||
        widget.includeAssetAccounts != oldWidget.includeAssetAccounts) {
      setState(() {
        _generateList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? hoveredIndex = _hoveredGroupIndex;
    final Offset? hoverPosition = _hoverPosition;
    return Stack(
      children: <Widget>[
        _buildChart(),
        if (hoveredIndex != null && hoverPosition != null && hoveredIndex < years.length)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomSingleChildLayout(
                delegate: _TooltipLayoutDelegate(hoverPosition),
                child: _buildTooltip(years[hoveredIndex]),
              ),
            ),
          ),
      ],
    );
  }

  /// Color of the income or expense bar for [amount].
  Color _amountBarColor(double amount) => context.colorTheme.getTextColorToUse(amount)!.withAlpha(_barAlpha);

  /// Builds grouped bar chart data for each year using income, expense, and profit rods.
  List<BarChartGroupData> _buildBarGroups() {
    return List<BarChartGroupData>.generate(years.length, (int index) {
      final int year = years[index];
      final RecurringExpenses yearData = yearCategoryIncomeExpenseSums[year]!;
      final double profit = yearData.sumIncome + yearData.sumExpense;
      return BarChartGroupData(
        groupVertically: true,
        x: index,
        barRods: <BarChartRodData>[
          // Negative Bar
          BarChartRodData(
            fromY: _zeroDouble,
            toY: yearData.sumIncome,
            color: _amountBarColor(yearData.sumIncome),
            width: _barWidthWide,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(_barRadius),
              topRight: Radius.circular(_barRadius),
            ),
          ),
          BarChartRodData(
            fromY: _zeroDouble,
            toY: yearData.sumExpense,
            color: _amountBarColor(yearData.sumExpense),
            width: _barWidthWide,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(_barRadius),
              bottomRight: Radius.circular(_barRadius),
            ),
          ),
          BarChartRodData(
            fromY: _zeroDouble,
            toY: profit,
            color: _profitBarColor(profit),
            width: _barWidthNarrow,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(_zeroDouble)),
          ),
        ],
        barsSpace: _zeroDouble,
      );
    });
  }

  /// Builds the bar chart; its tooltip is drawn by [build] instead of fl_chart.
  Widget _buildChart() {
    // A new key when the bar count changes stops fl_chart animating between lists of different lengths.
    return BarChart(
      key: ValueKey<int>(years.length),
      BarChartData(
        barTouchData: BarTouchData(
          touchCallback: (FlTouchEvent event, BarTouchResponse? response) {
            _trackHover(event, response);
            if (event is FlTapUpEvent && response != null && response.spot != null) {
              final int year = years[response.spot!.touchedBarGroupIndex];

              final FieldFilter fieldFilterToUseForYear = FieldFilter(
                fieldName: columnIdDate,
                strings: Data().transactions
                    .getAllTransactionDatesForYear(year)
                    .map((DateTime date) => dateToString(date))
                    .toList(),
              );

              // Filter by Category Expense and Income
              final Set<String> categoryNames = <String>{};
              {
                for (final Category category in Data().categories.getAllExpenseCategories()) {
                  categoryNames.add(category.name);
                }
                for (final Category category in Data().categories.getAllIncomeCategories()) {
                  categoryNames.add(category.name);
                }
              }
              final List<String> sortedCategoryList = categoryNames.toList();
              sortedCategoryList.sort();

              final FieldFilter fieldFilterToUseForCategories = transactionsOfCategoriesFilter(sortedCategoryList);

              PreferenceController.to.jumpToView(
                viewId: ViewId.viewTransactions,
                selectedId: _unsetId,
                columnFilters: FieldFilters(<FieldFilter>[
                  fieldFilterToUseForYear,
                  fieldFilterToUseForCategories,
                ]),
                textFilter: '',
              );
            }
          },
          handleBuiltInTouches: false,
        ),
        barGroups: _buildBarGroups(),
        alignment: BarChartAlignment.spaceEvenly,
        maxY: maxY * _profitScale, // add 10%
        minY: minY * _profitScale, // add 10%
        backgroundColor: Colors.transparent,
        borderData: getBorders(minY, maxY),
        titlesData: _buildTitlesData(),
        gridData: Chart.getChartGridData(),
      ),
    );
  }

  /// Builds axis title configuration for the bar chart.
  FlTitlesData _buildTitlesData() {
    return FlTitlesData(
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: _axisReservedWidth,
          getTitlesWidget: (double value, TitleMeta _) {
            return WidgetFromData.fromDouble(value);
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: _axisReservedBottom,
          getTitlesWidget: (double value, TitleMeta _) {
            final int index = value.toInt();
            if (index < 0 || index >= years.length) {
              return const Text('');
            }
            return Text(
              years[index].toString(),
              style: const TextStyle(fontSize: _axisLabelFontSize),
            );
          },
          interval: _oneInt.toDouble(),
        ),
      ),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  /// Builds the tooltip for [year], with a color key matching each of its bars.
  Widget _buildTooltip(int year) {
    final RecurringExpenses yearData = yearCategoryIncomeExpenseSums[year]!;
    final double profit = yearData.sumIncome + yearData.sumExpense;
    return TrendTooltipWidget(
      title: year.toString(),
      entries: <TrendTooltipEntry>[
        TrendTooltipEntry(
          color: _amountBarColor(yearData.sumIncome),
          label: AppL10n.tr(AppTranslationKeys.incomeLabel),
          value: AmountModel(amount: yearData.sumIncome).toShortHand(),
        ),
        TrendTooltipEntry(
          color: _amountBarColor(yearData.sumExpense),
          label: AppL10n.tr(AppTranslationKeys.expenseLabel),
          value: AmountModel(amount: yearData.sumExpense).toShortHand(),
        ),
        TrendTooltipEntry(
          color: _profitBarColor(profit),
          label: profit > _zeroDouble ? AppL10n.tr(AppTranslationKeys.profit) : AppL10n.tr(AppTranslationKeys.loss),
          value: AmountModel(amount: profit).toShortHand(),
        ),
      ],
    );
  }

  /// Generates yearly aggregates and chart bounds for the current configuration.
  void _generateList() {
    yearCategoryIncomeExpenseSums = RecurringExpenses.getSumByIncomeExpenseByYears(
      widget.minYear,
      widget.maxYear,
      widget.includeAssetAccounts,
      _oneInt.toDouble(),
    );
    years = yearCategoryIncomeExpenseSums.keys.toList()..sort();

    maxY = _zeroDouble;
    minY = _zeroDouble;

    for (final RecurringExpenses yearData in yearCategoryIncomeExpenseSums.values) {
      maxY = max(max(maxY, yearData.sumExpense), yearData.sumIncome);
      minY = min(min(minY, yearData.sumExpense), yearData.sumIncome);
    }
  }

  /// Color of the profit/loss bar for [profit].
  Color _profitBarColor(double profit) =>
      profit > _zeroDouble ? context.colorTheme.quantityPositive : context.colorTheme.quantityNegative;

  /// Tracks which bar group the pointer is over so [build] can show its tooltip.
  void _trackHover(FlTouchEvent event, BarTouchResponse? response) {
    final int? groupIndex = event.isInterestedForInteractions ? response?.spot?.touchedBarGroupIndex : null;
    final Offset? position = groupIndex == null ? null : event.localPosition;
    if (groupIndex != _hoveredGroupIndex || position != _hoverPosition) {
      setState(() {
        _hoveredGroupIndex = groupIndex;
        _hoverPosition = position;
      });
    }
  }
}

/// Places the trend tooltip beside the pointer, flipping sides so it stays inside the chart.
class _TooltipLayoutDelegate extends SingleChildLayoutDelegate {
  /// Creates a delegate anchoring the tooltip at [anchor].
  _TooltipLayoutDelegate(this.anchor);

  /// Pointer position in the chart.
  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double dx = anchor.dx + _tooltipMargin;
    if (dx + childSize.width > size.width) {
      dx = anchor.dx - _tooltipMargin - childSize.width;
    }
    double dy = anchor.dy - _tooltipMargin - childSize.height;
    if (dy < _zeroDouble) {
      dy = anchor.dy + _tooltipMargin;
    }
    return Offset(
      dx.clamp(_zeroDouble, max(_zeroDouble, size.width - childSize.width)),
      dy.clamp(_zeroDouble, max(_zeroDouble, size.height - childSize.height)),
    );
  }

  @override
  bool shouldRelayout(_TooltipLayoutDelegate oldDelegate) => oldDelegate.anchor != anchor;
}
