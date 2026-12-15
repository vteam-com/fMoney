import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';

/// How many times its label's width a value gets in a one-column row.
const int _inlineValueFlex = 2;

/// The height a one-column row is reckoned to take, its hairline included, when an editor is its value.
const double _inlineRowExtent = 48;

/// The height a grid row is reckoned to take, its hairline included, when editors are its values.
const double _stackedRowExtent = 68;

/// One labelled value shown by [NameValueFlow]: a value to read, or an editor for it.
typedef NameValueEntry = ({String label, Widget value});

/// Lays out labelled values to fill the room it gets, reading left to right, then down.
///
/// It takes as few columns as show every entry in its [visibleHeight], so a tall dialog reads as one column and a wide,
/// short panel spreads into several; a column is never wider than [maxColumnWidth] nor narrower than
/// [minColumnWidth]. In one column each entry is a row of Apple's grouped list: its label at the start and its value
/// at the end. In more, the entries flow into a grid of equal columns, each cell its label as a caption above its
/// value. A hairline separates the rows.
///
/// A value may be an editor: the label captions it, so it needs no label of its own. Each entry is one semantics
/// node named by its label, so a screen reader announces a value, or an editor, with what it is.
///
/// It paints no background of its own: labels in the secondary label color and values in the label color keep their
/// contrast on every surface of the theme, so the flow sits on its host's background.
class NameValueFlow extends StatelessWidget {
  /// Creates a flow of [entries], in their order, fitting [visibleHeight] when it can.
  const NameValueFlow({required this.entries, this.visibleHeight = double.infinity, super.key});

  /// The labelled values, in reading order.
  final List<NameValueEntry> entries;

  /// The widest a column gets: beyond it, the flow adds a column, however tall the room.
  static const double maxColumnWidth = 4 * minColumnWidth;

  /// The narrowest a column gets: below it, the flow drops a column.
  static const double minColumnWidth = 240;

  /// The height its host shows without scrolling: the flow adds columns, as the width allows, until its rows fit it.
  /// Unlimited by default, which takes the fewest columns.
  final double visibleHeight;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = _columnCountFor(constraints.maxWidth, visibleHeight, entries.length);
        final List<Widget> rows = <Widget>[
          for (int start = 0; start < entries.length; start += columns)
            columns == 1
                ? _buildInlineRow(context, entries[start])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: SizeForPadding.huge,
                    children: <Widget>[
                      for (int index = start; index < start + columns; index++)
                        Expanded(
                          child: index < entries.length
                              ? _buildStackedCell(context, entries[index])
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int index = 0; index < rows.length; index++) ...<Widget>[
              if (index > 0) const Divider(),
              rows[index],
            ],
          ],
        );
      },
    );
  }

  /// Builds [entry] as a grouped-list row: the label at the start, the value end-aligned after it.
  static Widget _buildInlineRow(BuildContext context, NameValueEntry entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SizeForPadding.medium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: SizeForPadding.normal),
              child: ExcludeSemantics(
                child: Text(entry.label, style: TextStyle(color: getColorTheme(context).onSurfaceVariant)),
              ),
            ),
          ),
          Expanded(
            flex: _inlineValueFlex,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _buildLabelledValue(entry, TextAlign.end),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds [entry]'s value, its text aligned by [align], as one semantics node named by the entry's label; the
  /// visible label is left out of the semantics, so it is not announced twice.
  static Widget _buildLabelledValue(NameValueEntry entry, TextAlign align) {
    return Semantics(
      container: true,
      label: entry.label,
      child: DefaultTextStyle.merge(textAlign: align, child: entry.value),
    );
  }

  /// Builds [entry] as a grid cell: the label as a caption, the value start-aligned below it.
  static Widget _buildStackedCell(BuildContext context, NameValueEntry entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SizeForPadding.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: SizeForPadding.nano,
        children: <Widget>[
          ExcludeSemantics(
            child: Text(
              entry.label,
              style: getSecondaryTextStyle(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _buildLabelledValue(entry, TextAlign.start),
          ),
        ],
      ),
    );
  }

  /// Returns the fewest columns, between [maxColumnWidth] and [minColumnWidth] wide in [width], whose rows of [count]
  /// entries fit [height], or the most that fit [width] when none do; evened out so the last row is as full as the others
  /// can make it: 16 entries that need 7 columns become 3 rows of 6, 6 and 4.
  static int _columnCountFor(double width, double height, int count) {
    if (count == 0) {
      return 1;
    }
    final int most = (width / minColumnWidth).floor().clamp(1, count);
    int columns = (width / maxColumnWidth).ceil().clamp(1, most);
    while (columns < most && _estimatedHeight(columns, count) > height) {
      columns++;
    }
    final int rows = (count / columns).ceil();
    return (count / rows).ceil();
  }

  /// Returns the height [count] entries are reckoned to take in [columns] columns.
  static double _estimatedHeight(int columns, int count) {
    return (count / columns).ceil() * (columns == 1 ? _inlineRowExtent : _stackedRowExtent);
  }
}
