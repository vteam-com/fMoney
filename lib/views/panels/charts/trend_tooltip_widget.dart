import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/panels/charts/trend_tooltip_entry_model.dart';
import 'package:money/widgets/pure/color_swatch_box_widget.dart';

/// Tooltip card for a trend chart bar group: the title, then one row per series
/// with a rounded color square matching that series' bar.
///
/// Drawn in the theme's tooltip colors ([ColorScheme.inverseSurface]); the series color is only on the square,
/// so the text keeps its contrast whatever the series color.
class TrendTooltipWidget extends StatelessWidget {
  /// Creates a tooltip showing [title] above [entries].
  const TrendTooltipWidget({super.key, required this.title, required this.entries});

  /// Rows to show, one per series.
  final List<TrendTooltipEntry> entries;

  /// Heading, for example the year.
  final String title;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle rowStyle = TextStyle(color: colors.onInverseSurface, fontSize: SizeForText.medium);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.inverseSurface,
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
              style: TextStyle(
                color: colors.onInverseSurface,
                fontWeight: FontWeight.bold,
                fontSize: SizeForText.large,
              ),
            ),
            Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: entries.map((TrendTooltipEntry entry) => _buildRow(entry, rowStyle)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the key square, then the label and right-aligned value in [style], for one [entry].
  TableRow _buildRow(TrendTooltipEntry entry, TextStyle style) {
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
