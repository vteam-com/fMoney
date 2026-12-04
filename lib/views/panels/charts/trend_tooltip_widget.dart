import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/widgets/pure/color_swatch_box_widget.dart';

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
                fontSize: SizeForText.large,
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
      fontSize: SizeForText.medium,
    );
    return TableRow(
      children: <Widget>[
        ColorSwatchBox(entry.color),
        Text(entry.label, style: style),
        Padding(
          padding: const EdgeInsets.only(left: SizeForPadding.large),
          child: Text(entry.value, style: style, textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
