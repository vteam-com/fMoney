import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';

const double _titleFontSize = 20.0;
const double _bodyFontSize = 16.0;
const double _swatchSize = 12.0;
const double _valueGap = 16.0;
const int _opaqueAlpha = 255;

/// Tooltip card for a trend chart bar group: the title, then one row per series
/// with a rounded color square matching that series' bar.
class TrendTooltipWidget extends StatelessWidget {
  /// Creates a tooltip showing [title] above [entries].
  const TrendTooltipWidget({super.key, required this.title, required this.entries});

  /// Rows to show, one per series.
  final List<TrendTooltipEntry> entries;

  /// Heading, for example the year.
  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(SizeForRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.normal),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: _titleFontSize,
              ),
            ),
            Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: entries.map(_buildRow).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the key square, label and right-aligned value for one [entry].
  TableRow _buildRow(TrendTooltipEntry entry) {
    final TextStyle style = TextStyle(
      color: entry.color.withAlpha(_opaqueAlpha),
      fontSize: _bodyFontSize,
    );
    return TableRow(
      children: <Widget>[
        Container(
          width: _swatchSize,
          height: _swatchSize,
          margin: const EdgeInsets.only(right: SizeForPadding.normal),
          decoration: BoxDecoration(
            color: entry.color,
            borderRadius: BorderRadius.circular(SizeForRadius.small),
          ),
        ),
        Text(entry.label, style: style),
        Padding(
          padding: const EdgeInsets.only(left: _valueGap),
          child: Text(entry.value, style: style, textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
