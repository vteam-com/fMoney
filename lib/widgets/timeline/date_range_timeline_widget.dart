import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';

const int _inclusiveYearCount = 1;

/// Shows a date range as its start year, its inclusive year count, and its end year.
class DateRangeTimeline extends StatelessWidget {
  /// Creates a timeline spanning [startDate] to [endDate].
  const DateRangeTimeline({
    required this.startDate,
    required this.endDate,
    super.key,
  });

  final DateTime endDate;
  final DateTime startDate;

  @override
  Widget build(BuildContext context) {
    final int numYears = (endDate.year - startDate.year) + _inclusiveYearCount;
    final TextStyle style = getTextTheme(context).labelSmall!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text('${startDate.year}', style: style),
        Text(
          AppL10n.tr(AppTranslationKeys.countYears, params: <String, String>{'count': numYears.toString()}),
          style: style,
        ),
        Text('${endDate.year}', style: style),
      ],
    );
  }
}
