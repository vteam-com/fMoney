import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/pair_xyz_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/transactions_collection.dart';
import 'package:money/widgets/charts/chart_widget.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

const int _lineFeedCodePoint = 10;

/// Digits of a zero-padded month number.
const int _monthDigits = 2;

/// Widget to display a timeline chart of transactions.
class TransactionTimelineChart extends StatefulWidget {
  const TransactionTimelineChart({super.key, required this.transactions});

  final List<Transaction> transactions;

  @override
  State<TransactionTimelineChart> createState() => _TransactionTimelineChartState();
}

enum TimelineScale { daily, weekly, monthly, yearly }

/// Returns the period key of [date] for [scale]; keys sort as text in date order, so months are zero-padded.
String timelineKeyOf(TimelineScale scale, DateTime date) {
  switch (scale) {
    case TimelineScale.daily:
      return dateToString(DateTime(date.year, date.month, date.day));
    case TimelineScale.weekly:
      return dateToString(date.subtract(Duration(days: date.weekday)));
    case TimelineScale.monthly:
      return '${date.year}${String.fromCharCode(_lineFeedCodePoint)}${date.month.toString().padLeft(_monthDigits, '0')}';
    case TimelineScale.yearly:
      return date.year.toString();
  }
}

class _TransactionTimelineChartState extends State<TransactionTimelineChart> {
  TimelineScale _selectedScale = TimelineScale.yearly;

  @override
  Widget build(BuildContext context) {
    if (widget.transactions.isEmpty) {
      return Center(child: Text(AppL10n.tr(AppTranslationKeys.noTransactions)));
    }

    final List<PairXYY> sumByPeriod = _calculateSumByPeriod();

    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            DropdownButton<TimelineScale>(
              value: _selectedScale,
              onChanged: (TimelineScale? newValue) {
                setState(() {
                  _selectedScale = newValue!;
                });
              },
              items: TimelineScale.values.map<DropdownMenuItem<TimelineScale>>((
                TimelineScale value,
              ) {
                return DropdownMenuItem<TimelineScale>(
                  value: value,
                  child: Text(value.name),
                );
              }).toList(),
            ),
            gapMedium(),
            buildCopyButton(() => _copyToClipboard(sumByPeriod), const Key('key_timeline_copy_to_clipboard')),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(SizeForPadding.large),
            child: Chart(list: sumByPeriod),
          ),
        ),
      ],
    );
  }

  /// Aggregates transactions into sums by the currently selected [TimelineScale].
  List<PairXYY> _calculateSumByPeriod() {
    return Transactions.transactionSumBy(
      widget.transactions,
      (DateTime date) => timelineKeyOf(_selectedScale, date),
    );
  }

  /// Copies the aggregated timeline data to the system clipboard and tells the user.
  void _copyToClipboard(List<PairXYY> data) {
    final String clipboardData = data
        .map(
          (PairXYY pair) => '${pair.xText} : ${getAmountAsStringUsingCurrency(pair.yValue1)}',
        )
        .join('\n');
    copyToClipboardAndInformUser(context, clipboardData);
  }
}
