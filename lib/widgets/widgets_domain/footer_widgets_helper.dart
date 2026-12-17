import 'package:money/data/helpers/accumulator_helper.dart';
import 'package:money/data/models/field_type_enum.dart';
import 'package:money/data/models/ranges_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/widgets/pure/display_date.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const double _dateFooterMinWidth = 80;
const int _dateDurationPadWidth = 10;
const int _dateDurationMaxLines = 2;
const double _numericFooterMinWidth = 60;
const int _numericFooterMaxLines = 1;
const num _smallValueThreshold = 10000;

/// Builds a footer widget for a [DateRange] (min/max plus duration).
Widget getFooterForDateRange(DateRange dateRange) {
  return _buildFooterRange(
    minWidthForDetails: _dateFooterMinWidth,
    buildChildren: (bool showDates) => <Widget>[
      if (showDates) DisplayDate(date: dateRange.min),
      if (showDates) DisplayDate(date: dateRange.max),
      Text(
        dateRange.toStringDuration().padLeft(_dateDurationPadWidth),
        softWrap: true,
        maxLines: _dateDurationMaxLines,
      ),
    ],
  );
}

/// Builds a footer widget for a numeric [value] after [prefix], formatted as [fieldType] (an amount in the
/// [iso4217code] currency, a quantity keeping its decimals), colored by its sign unless [applyColorBasedOnValue]
/// is false.
Widget getFooterForValue(
  num value, {
  FieldType fieldType = FieldType.numeric,
  bool applyColorBasedOnValue = true,
  String prefix = '',
  String iso4217code = Constants.defaultCurrency,
}) {
  return buildColoredValueText(
    prefix + _formatValue(value.toDouble(), fieldType, iso4217code: iso4217code),
    value,
    colored: applyColorBasedOnValue,
  );
}

/// Builds a footer widget that displays min/avg/max for a numeric [range]; amounts use the [iso4217code] currency.
Widget getFooterForNumericRange(
  RunningAverage range,
  FieldType fieldType, {
  String iso4217code = Constants.defaultCurrency,
}) {
  final List<(String, double)> rows = <(String, double)>[
    (AppL10n.tr(AppTranslationKeys.minLabel), range.range.min.toDouble()),
    (AppL10n.tr(AppTranslationKeys.avgLabel), range.getAverage()),
    (AppL10n.tr(AppTranslationKeys.maxLabel), range.range.max.toDouble()),
  ];
  return _buildFooterRange(
    minWidthForDetails: _numericFooterMinWidth,
    buildChildren: (bool showLabels) {
      final List<(String, String)> texts = <(String, String)>[
        for (final (String label, double value) in rows)
          (label, _formatValue(value, fieldType, iso4217code: iso4217code)),
      ];
      if (showLabels) {
        return <Widget>[
          Table(
            columnWidths: const <int, TableColumnWidth>{
              0: IntrinsicColumnWidth(),
              1: IntrinsicColumnWidth(),
            },
            children: <TableRow>[
              for (final (String label, String value) in texts)
                TableRow(
                  children: <Widget>[
                    Text(label),
                    Text(value, textAlign: TextAlign.right),
                  ],
                ),
            ],
          ),
        ];
      }
      return <Widget>[
        for (final (String _, String value) in texts)
          Text(value, maxLines: _numericFooterMaxLines, overflow: TextOverflow.ellipsis),
      ];
    },
  );
}

/// Frames a range footer: [buildChildren] stacked in tiny secondary tabular text, told whether the footer is wider
/// than [minWidthForDetails] and so has room for the details.
Widget _buildFooterRange({
  required double minWidthForDetails,
  required List<Widget> Function(bool showDetails) buildChildren,
}) {
  return LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) {
      return DefaultTextStyle(
        style: TextStyle(
          fontSize: SizeForText.tiny,
          color: getColorTheme(context).onSurfaceVariant,
          fontFeatures: tabularFigures,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: buildChildren(constraints.maxWidth > minWidthForDetails),
        ),
      );
    },
  );
}

/// Formats a footer [value] for [fieldType]: in full when small, as shorthand (e.g. "€12K") otherwise.
///
/// Amounts use the [iso4217code] currency.
String _formatValue(
  double value,
  FieldType fieldType, {
  String iso4217code = Constants.defaultCurrency,
}) {
  if (!isNumber(value)) {
    return '---';
  }
  switch (fieldType) {
    case FieldType.amount:
      return isSmallValue(value)
          ? getAmountAsStringUsingCurrency(value, iso4217code: iso4217code)
          : getAmountAsShortHandStringUsingCurrency(value, iso4217code: iso4217code);
    case FieldType.quantity:
      return formatDoubleUpToFiveZero(value);
    case FieldType.numeric:
    case FieldType.text:
    case FieldType.numericShorthand:
    case FieldType.percentage:
    case FieldType.amountShorthand:
    case FieldType.date:
    case FieldType.dateRange:
    case FieldType.toggle:
    case FieldType.widget:
      return isSmallValue(value) ? getIntAsText(value.toInt()) : getNumberShorthandText(value);
  }
}

/// Returns true if [value] is small enough to display without shorthand formatting.
bool isSmallValue(num value) {
  return isBetween(value, -_smallValueThreshold, _smallValueThreshold);
}
