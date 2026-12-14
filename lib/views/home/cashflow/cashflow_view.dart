import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/event_entity.dart';
import 'package:money/views/imports/import_wizard_view.dart';
import 'package:money/views/panels/charts/net_worth_chart.dart';
import 'package:money/views/panels/charts/net_worth_distribution_panel.dart';
import 'package:money/views/panels/charts/sankey_panel.dart';
import 'package:money/views/panels/charts/trend_panel.dart';
import 'package:money/views/panels/recurring/views/budget_panel.dart';
import 'package:money/widgets/components/my_segment_widget.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/list/view_header_widget.dart';
import 'package:money/widgets/pickers/number_picker_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/labeled_switch_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/timeline/years_range_selector.dart';

const double _zeroDouble = 0.0;
const int _eventToleranceMin = 0;
const int _eventToleranceMax = 12;

/// Fixed height of the header's control row, so switching views never shifts the header or the slider below it.
const double _headerRowHeight = 40;

/// Represents view cash flow.
class ViewCashFlow extends StatefulWidget {
  const ViewCashFlow({super.key});

  @override
  State<ViewCashFlow> createState() => _ViewCashFlowState();
}

class _ViewCashFlowState extends State<ViewCashFlow> {
  _ViewCashFlowState();
  final Debouncer _debouncer = Debouncer();
  List<Account> accountsOpened = Data().accounts.getOpenAccounts();
  late DateRange dateRangeTransactions;
  Map<Category, double> mapOfExpenses = <Category, double>{};
  Map<Category, double> mapOfIncomes = <Category, double>{};
  double padding = SizeForPadding.normal;
  late int selectedYearEnd;
  late int selectedYearStart;
  double totalExpenses = _zeroDouble;
  double totalHeight = _zeroDouble;
  double totalIncomes = _zeroDouble;
  double totalInvestments = _zeroDouble;
  double totalNones = _zeroDouble;
  double totalSavings = _zeroDouble;
  @override
  void initState() {
    super.initState();
    dateRangeTransactions = DateRange.fromStarEndYears(
      Data().transactions.dateRangeActiveAccount.min?.year ?? DateTime.now().year,
      Data().transactions.dateRangeActiveAccount.max?.year ?? DateTime.now().year,
    );

    for (final Event event in Data().events.iterableList()) {
      dateRangeTransactions.inflate(event.fieldDateBegin.value);
      dateRangeTransactions.inflate(event.fieldDateEnd.value);
    }

    this.selectedYearStart = dateRangeTransactions.min!.year;
    this.selectedYearEnd = dateRangeTransactions.max!.year;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PreferenceController.to,
      builder: (BuildContext context, Widget? _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header
            ViewHeader.buildViewHeaderContainer(context, _buildHeaderContent()),
            // View
            Expanded(
              child: Container(
                key: Key(
                  PreferenceController.to.cashflowViewAs.toString() +
                      selectedYearStart.toString() +
                      selectedYearEnd.toString(),
                ),
                // rebuild if the date changes
                color: getColorTheme(context).surface,
                child: _buildView(),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Builds the selector of what one slice of the Distribution view stands for: an account type, a currency or both.
  Widget _buildDistributionGroupBy() {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(
          value: DistributionGroupBy.type.index,
          label: Text(AppL10n.tr(AppTranslationKeys.fieldType)),
        ),
        ButtonSegment<int>(
          value: DistributionGroupBy.currency.index,
          label: Text(AppL10n.tr(AppTranslationKeys.fieldCurrency)),
        ),
        ButtonSegment<int>(
          value: DistributionGroupBy.both.index,
          label: Text(AppL10n.tr(AppTranslationKeys.distributionBoth)),
        ),
      ],
      selectedId: PreferenceController.to.distributionGroupBy.index,
      onSelectionChanged: (int newSelection) {
        PreferenceController.to.setDistributionGroupBy(DistributionGroupBy.values[newSelection]);
      },
    );
  }

  /// Builds the cashflow view header including view selector and year range controls.
  Widget _buildHeaderContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: SizeForPadding.medium,
          spacing: SizeForPadding.large,
          children: <Widget>[
            _headerSlot(TextTitle.section(AppL10n.tr(AppTranslationKeys.cashFlow))),

            //
            // Select a view
            //
            _headerSlot(_buildSelectView()),

            //
            // Optional settings for NetWorth
            //
            if (CashflowViewAs.netWorthOverTime == PreferenceController.to.cashflowViewAs)
              _headerSlot(
                NumberPicker(
                  title: AppL10n.tr(AppTranslationKeys.eventTolerances),
                  minValue: _eventToleranceMin,
                  maxValue: _eventToleranceMax,
                  selectedNumber: PreferenceController.to.netWorthEventThreshold,
                  onChanged: (int value) {
                    PreferenceController.to.setNetWorthEventThreshold(value);
                  },
                ),
              ),
            if (CashflowViewAs.trend == PreferenceController.to.cashflowViewAs)
              _headerSlot(_buildIncludeAssetAccountsToggle()),
            if (CashflowViewAs.distribution == PreferenceController.to.cashflowViewAs)
              _headerSlot(_buildDistributionGroupBy()),
          ],
        ),
        // The distribution is of today's balances, so it has no years to pick
        if (Data().transactions.isNotEmpty && CashflowViewAs.distribution != PreferenceController.to.cashflowViewAs)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
            child: YearRangeSlider(
              yearRange: NumRange(
                min: dateRangeTransactions.min!.year,
                max: dateRangeTransactions.max!.year,
              ),
              initialRange: NumRange(
                min: dateRangeTransactions.min!.year,
                max: dateRangeTransactions.max!.year,
              ),
              onChanged: (NumRange updateRange) {
                _debouncer.run(() {
                  if (mounted) {
                    setState(() {
                      this.selectedYearStart = updateRange.min.toInt();
                      this.selectedYearEnd = updateRange.max.toInt();
                    });
                  }
                });
              },
            ),
          ),
      ],
    );
  }

  /// Builds the trend asset-account toggle.
  Widget _buildIncludeAssetAccountsToggle() {
    return LabeledSwitch(
      label: AppL10n.tr(AppTranslationKeys.includeAssetAccounts),
      value: PreferenceController.to.trendIncludeAssetAccounts,
      onChanged: PreferenceController.to.setTrendIncludeAssetAccounts,
    );
  }

  /// Builds the segmented selector used to choose the cashflow visualization.
  Widget _buildSelectView() {
    return mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        ButtonSegment<int>(
          value: CashflowViewAs.sankey.index,
          label: Text(AppL10n.tr(AppTranslationKeys.sankey)),
        ),
        ButtonSegment<int>(
          value: CashflowViewAs.netWorthOverTime.index,
          label: Text(AppL10n.tr(AppTranslationKeys.networth)),
        ),
        ButtonSegment<int>(
          value: CashflowViewAs.trend.index,
          label: Text(AppL10n.tr(AppTranslationKeys.trend)),
        ),
        ButtonSegment<int>(
          value: CashflowViewAs.budget.index,
          label: Text(AppL10n.tr(AppTranslationKeys.budget)),
        ),
        ButtonSegment<int>(
          value: CashflowViewAs.distribution.index,
          label: Text(AppL10n.tr(AppTranslationKeys.distribution)),
        ),
      ],
      selectedId: PreferenceController.to.cashflowViewAs.index,
      onSelectionChanged: (int newSelection) {
        PreferenceController.to.setCashflowViewAs(CashflowViewAs.values[newSelection]);
      },
    );
  }

  /// Builds the selected cashflow view for the current year range.
  Widget _buildView() {
    if (Data().transactions.isEmpty) {
      return CenterMessage.noTransaction(
        hint: AppL10n.tr(AppTranslationKeys.emptyStateHintNoTransactions),
        child: MyButton(
          text: AppL10n.tr(AppTranslationKeys.addTransactionsMenuItem),
          icon: CupertinoIcons.doc_on_clipboard,
          isPrimary: true,
          onPressed: () => showImportTransactionsWizard(Data()),
        ),
      );
    }

    switch (PreferenceController.to.cashflowViewAs) {
      case CashflowViewAs.sankey:
        return SankeyPanel(
          minYear: this.selectedYearStart,
          maxYear: this.selectedYearEnd,
        );

      case CashflowViewAs.netWorthOverTime:
        return NetWorthChart(
          minYear: this.selectedYearStart,
          maxYear: this.selectedYearEnd,
        );

      case CashflowViewAs.budget:
        return Column(
          children: <Widget>[
            Expanded(
              child: PanelBudget(
                title: AppL10n.tr(AppTranslationKeys.incomes),
                categoryTypes: <CategoryType>[
                  CategoryType.income,
                  CategoryType.investment,
                  CategoryType.saving,
                ],
                dateRangeSearch: dateRangeTransactions,
                minYear: this.selectedYearStart,
                maxYear: this.selectedYearEnd,
              ),
            ),
            Expanded(
              child: PanelBudget(
                title: AppL10n.tr(AppTranslationKeys.expenses),
                categoryTypes: <CategoryType>[
                  CategoryType.expense,
                  CategoryType.recurringExpense,
                ],
                dateRangeSearch: dateRangeTransactions,
                minYear: this.selectedYearStart,
                maxYear: this.selectedYearEnd,
              ),
            ),
          ],
        );
      case CashflowViewAs.trend:
        return PanelTrend(
          dateRangeSearch: dateRangeTransactions,
          minYear: this.selectedYearStart,
          maxYear: this.selectedYearEnd,
          viewRecurringAs: PreferenceController.to.cashflowViewAs,
          includeAssetAccounts: PreferenceController.to.trendIncludeAssetAccounts,
        );
      case CashflowViewAs.distribution:
        return NetWorthDistributionPanel(groupBy: PreferenceController.to.distributionGroupBy);
    }
  }

  /// Wraps a header control in a fixed-height slot, vertically centered and sized to its own width.
  Widget _headerSlot(Widget child) {
    return SizedBox(
      height: _headerRowHeight,
      child: Center(widthFactor: 1, child: child),
    );
  }
}
