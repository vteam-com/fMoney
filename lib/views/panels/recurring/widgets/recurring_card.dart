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
import 'package:money/widgets/pure/box_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/timeline/date_range_timeline_widget.dart';
import 'package:money/widgets/timeline/mini_timeline_daily_widget.dart';
import 'package:money/widgets/timeline/mini_timeline_twelve_months_widget.dart';
import 'package:money/widgets/widgets_domain/widget_from_data.dart';

const double _cardElevation = 4.0;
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
    return Card(
      color: getColorTheme(context).surface,
      margin: const EdgeInsets.only(bottom: SizeForPadding.huge),
      elevation: _cardElevation,
      child: Container(
        width: _cardWidth,
        padding: const EdgeInsets.all(SizeForPadding.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header
            _buildHeader(context),

            Wrap(
              alignment: WrapAlignment.center,
              spacing: SizeForPadding.huge,
              runSpacing: SizeForPadding.huge,
              children: <Widget>[
                // Time line
                _buildBoxTimelinePerDayOverYears(context),

                // break down the numbers
                _buildBoxAverages(context),

                // Category Distributions
                _buildBoxDistribution(context),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the averages box showing yearly, monthly, and daily averages.
  Widget _buildBoxAverages(BuildContext context) {
    return Box(
      title: AppL10n.tr(AppTranslationKeys.averages),
      padding: SizeForPadding.huge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: _averagesChartHeight,
            margin: const EdgeInsets.symmetric(vertical: SizeForPadding.medium),
            child: MiniTimelineTwelveMonths(
              values: payment.averagePerMonths,
              color: getColorTheme(context).primary,
            ),
          ),

          // Average per yearS
          _buildTextAmountRow(
            context,
            AppL10n.tr(AppTranslationKeys.year),
            payment.total / (payment.dateRangeFound.durationInYears),
          ),
          // Average per month
          _buildTextAmountRow(
            context,
            AppL10n.tr(AppTranslationKeys.month),
            payment.total / (payment.dateRangeFound.durationInMonths),
          ),
          // Average per day
          _buildTextAmountRow(
            context,
            AppL10n.tr(AppTranslationKeys.day),
            payment.total / (payment.dateRangeFound.durationInDays),
          ),
        ],
      ),
    );
  }

  /// Builds the category distribution box for the payment's category breakdown.
  Widget _buildBoxDistribution(BuildContext _) {
    return Box(
      title: AppL10n.tr(AppTranslationKeys.categories),
      padding: SizeForPadding.huge,
      child: DistributionBar(segments: payment.categoryDistribution),
    );
  }

  /// Builds the timeline box showing daily sums over the searched date range.
  Widget _buildBoxTimelinePerDayOverYears(BuildContext context) {
    final List<Pair<int, double>> sumByDays = Transactions.transactionSumByTime(
      payment.transactions,
    );

    return Box(
      title: AppL10n.tr(AppTranslationKeys.timeline),
      padding: SizeForPadding.huge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: _timelineHeight,
            child: MiniTimelineDaily(
              values: sumByDays,
              yearStart: dateRangeSearch.min!.year,
              yearEnd: dateRangeSearch.max!.year,
              offsetStartingDay: dateRangeSearch.min!.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay,
              color: getColorTheme(context).primary,
            ),
          ),
          const Divider(height: _dividerHeight, thickness: _dividerHeight),
          _buildDateRangeRow(payment.dateRangeFound, _dateRangePadding, _dateRangePadding, false),
          gapLarge(),
          _buildTextAmountRow(
            context,
            AppL10n.tr(
              AppTranslationKeys.transactionsAveraging,
              params: <String, String>{
                'count': getIntAsText(payment.frequency),
              },
            ),
            payment.total / payment.frequency,
          ),
        ],
      ),
    );
  }

  /// Builds a date range timeline row for the given [dateRange].
  Widget _buildDateRangeRow(
    DateRange dateRange,
    double paddingLeft,
    double paddingRight,
    bool showTicks,
  ) {
    return Padding(
      padding: EdgeInsets.only(left: paddingLeft, right: paddingRight),
      child: DateRangeTimeline(
        startDate: dateRange.min!,
        endDate: dateRange.max!,
        showTicks: showTicks,
      ),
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
              ),
            ],
          ),
        ),
        gapLarge(),
        WidgetFromData(amountModel: AmountModel(amount: payment.total)),
      ],
    );
  }
}

/// Builds a label/value row for an amount.
Widget _buildTextAmountRow(
  BuildContext context,
  String title,
  double amount,
) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
      Text(title, style: getTextTheme(context).labelMedium),
      WidgetFromData(amountModel: AmountModel(amount: amount)),
    ],
  );
}
