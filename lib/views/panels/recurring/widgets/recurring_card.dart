import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/amount_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/models/pairs_model.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/panels/charts/distribution_bar_chart.dart';
import 'package:money/views/panels/recurring/widgets/recurring_payment_widget.dart';
import 'package:money/widgets/components/label_and_value_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/section_card_widget.dart';
import 'package:money/widgets/timeline/date_range_timeline_widget.dart';
import 'package:money/widgets/timeline/mini_timeline_daily_widget.dart';
import 'package:money/widgets/timeline/mini_timeline_twelve_months_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const double _cardWidth = 400.0;
const double _averagesChartHeight = 55.0;
const double _timelineHeight = 50.0;
const double _dividerHeight = 1.0;
const double _dateRangePadding = 100.0;
const double _indexOpacity = 0.5;

/// A stateless widget for recurring card.
class RecurringCard extends StatelessWidget {
  const RecurringCard({
    required this.index,
    required this.dateRangeSearch,
    required this.dateRangeSelected,
    required this.payment,
    required this.forIncomeTransaction,
    super.key,
  });
  final DateRange dateRangeSearch;
  final DateRange dateRangeSelected;
  final bool forIncomeTransaction;
  final int index;
  final RecurringPayment payment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SizeForPadding.huge),
      child: SectionCard(
        maxWidth: _cardWidth,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SizeForPadding.huge,
        children: <Widget>[
          // Header
          _buildHeader(context),

          // Time line
          _buildBoxTimelinePerDayOverYears(),

          // break down the numbers
          _buildBoxAverages(context),

          // Category Distributions
          _buildBoxDistribution(context),
        ],
      ),
    );
  }

  /// Builds the averages box showing yearly, monthly, and daily averages.
  Widget _buildBoxAverages(BuildContext context) {
    return _buildSection(
      AppL10n.tr(AppTranslationKeys.averages),
      <Widget>[
        Container(
          height: _averagesChartHeight,
          margin: const EdgeInsets.symmetric(vertical: SizeForPadding.medium),
          child: MiniTimelineTwelveMonths(
            values: payment.averagePerMonths,
            color: getColorTheme(context).primary,
          ),
        ),

        // Average per year
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.year),
          amount: payment.total / (payment.dateRangeFound.durationInYears),
        ),
        // Average per month
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.month),
          amount: payment.total / (payment.dateRangeFound.durationInMonths),
        ),
        // Average per day
        LabelAndValue.amount(
          caption: AppL10n.tr(AppTranslationKeys.day),
          amount: payment.total / (payment.dateRangeFound.durationInDays),
        ),
      ],
    );
  }

  /// Builds the category distribution box for the payment's category breakdown.
  Widget _buildBoxDistribution(BuildContext _) {
    return _buildSection(AppL10n.tr(AppTranslationKeys.categories), <Widget>[
      DistributionBar(segments: payment.categoryDistribution),
    ]);
  }

  /// Builds the timeline box showing daily sums over the searched date range.
  Widget _buildBoxTimelinePerDayOverYears() {
    final List<Pair<int, double>> sumByDays = Transactions.transactionSumByTime(
      payment.transactions,
    );

    return _buildSection(
      AppL10n.tr(AppTranslationKeys.timeline),
      <Widget>[
        SizedBox(
          height: _timelineHeight,
          child: MiniTimelineDaily(
            values: sumByDays,
            yearStart: dateRangeSearch.min!.year,
            yearEnd: dateRangeSearch.max!.year,
            offsetStartingDay: dateRangeSearch.min!.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay,
          ),
        ),
        const Divider(height: _dividerHeight, thickness: _dividerHeight),
        _buildDateRangeRow(payment.dateRangeFound),
        gapHuge(),
        LabelAndValue.amount(
          caption: AppL10n.tr(
            AppTranslationKeys.transactionsAveraging,
            params: <String, String>{
              'count': getIntAsText(payment.frequency),
            },
          ),
          amount: payment.total / payment.frequency,
        ),
      ],
    );
  }

  /// Builds a date range timeline row for the given [dateRange].
  Widget _buildDateRangeRow(DateRange dateRange) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _dateRangePadding),
      child: DateRangeTimeline(startDate: dateRange.min!, endDate: dateRange.max!),
    );
  }

  /// Builds the card header with payee name and total amount.
  Widget _buildHeader(BuildContext context) {
    final TextTheme textTheme = getTextTheme(context);
    final String payeeName = Data().payees.getNameFromId(payment.payeeId);
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Opacity(opacity: _indexOpacity, child: Text('#$index ')),
        Expanded(
          child: Row(
            children: <Widget>[
              SelectableText(
                payeeName,
                maxLines: 1,
                style: textTheme.titleMedium,
              ),
              MyIconButton(
                onPressed: () {
                  final Payee? payee = Data().payees.get(payment.payeeId);
                  if (payee != null) {
                    MenuEntry.toTransactionsOfPayee(payee: payee).onPressed();
                  }
                },
                tooltip: AppL10n.tr(AppTranslationKeys.showPayeeTransactions),
                icon: CupertinoIcons.arrow_up_right_square,
                compact: true,
              ),
            ],
          ),
        ),
        gapHuge(),
        WidgetFromData(amountModel: AmountModel(amount: payment.total)),
      ],
    );
  }

  /// Builds a part of the card titled [title]: its heading above [children], on the card's own fill.
  Widget _buildSection(String title, List<Widget> children) {
    return SectionCard(
      title: title,
      filled: false,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
