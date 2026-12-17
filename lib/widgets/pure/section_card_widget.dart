import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's one card: a padded card holding a column of content, such as an About section, a preview or a side
/// panel's summary, with the card corner radius of the theme ([SizeForRadius.card]).
///
/// With a [title] it is Apple's inset grouped list, as in Settings: the heading above the card in the secondary label
/// color, followed by its [detail] (such as a count, in secondary text as Apple shows counts) and its [trailing]
/// actions; with [separated] rows, a hairline between them.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.spacing = 0,
    this.title,
    this.separated = false,
    this.trailing,
    this.filled = true,
    this.detail,
    this.footer,
    this.maxWidth,
    this.height,
    super.key,
  });

  /// The content, top to bottom.
  final List<Widget> children;

  /// How [children] are aligned across the card.
  final CrossAxisAlignment crossAxisAlignment;

  /// Secondary text at the end of the [title] row, such as how many rows the card lists; ignored without a [title].
  final String? detail;

  /// Whether the card paints its own fill. False lets the host's background show through, for content whose colors
  /// keep their contrast on every surface, such as a list of names and values.
  final bool filled;

  /// Shown at the bottom of the card below a hairline, kept in view while the content scrolls, such as a total.
  final Widget? footer;

  /// The card's height (infinity fills its parent's), its content scrolling within it unless a child in an [Expanded]
  /// takes the room left, such as a long list of its own; null fits the content.
  final double? height;

  /// The widest the section gets, as a card among others in a row; null fills the width it gets.
  final double? maxWidth;

  /// Whether a hairline separates each child from the next, as between the rows of a grouped list.
  final bool separated;

  /// The vertical gap between [children]; use a [SizeForPadding] value.
  final double spacing;

  /// The section's heading, shown above the card; none when null.
  final String? title;

  /// Shown at the end of the [title] row, such as the section's action buttons; ignored without a [title].
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final double? height = this.height;
    final Widget? footer = this.footer;
    final Widget column = Column(
      crossAxisAlignment: crossAxisAlignment,
      spacing: spacing,
      children: separated ? _withSeparators(children) : children,
    );
    final Widget body = Padding(
      // List rows bring their own height, so a grouped list only needs a thin margin above and below them
      padding: separated
          ? const EdgeInsets.symmetric(horizontal: SizeForPadding.large, vertical: SizeForPadding.small)
          : const EdgeInsets.all(SizeForPadding.large),
      // In a set height, a child in an Expanded takes the room left (such as its own list); else the content scrolls
      child: height == null || children.any((Widget child) => child is Flexible)
          ? column
          : SingleChildScrollView(child: column),
    );
    final Widget content = height == null && footer == null
        ? body
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (height == null) body else Expanded(child: body),
              if (footer != null) ...<Widget>[
                const Divider(),
                Padding(padding: const EdgeInsets.all(SizeForPadding.large), child: footer),
              ],
            ],
          );
    final Widget filledCard = filled ? Card(child: content) : content;
    final Widget card = height == null ? filledCard : SizedBox(height: height, child: filledCard);
    final String? heading = title;
    final Widget section = heading == null
        ? card
        // filling its parent's height, the card takes what the heading leaves
        : _withHeading(context, heading, height == double.infinity ? Expanded(child: filledCard) : card);
    final double? maxWidth = this.maxWidth;
    return maxWidth == null
        ? section
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: section,
          );
  }

  /// Returns [card] under the [heading] row: the heading, the [detail] and the [trailing] widget; [card] may be an
  /// [Expanded] filling the height left.
  Widget _withHeading(BuildContext context, String heading, Widget card) {
    final ThemeData theme = Theme.of(context);
    final Color secondary = theme.colorScheme.onSurfaceVariant;
    final String? detail = this.detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(SizeForPadding.large, 0, SizeForPadding.large, SizeForPadding.normal),
          child: Row(
            spacing: SizeForPadding.normal,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    heading,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: secondary),
                  ),
                ),
              ),
              if (detail != null) Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: secondary)),
              ?trailing,
            ],
          ),
        ),
        card,
      ],
    );
  }

  /// Returns [rows] with a hairline [Divider] between each pair.
  static List<Widget> _withSeparators(List<Widget> rows) {
    return <Widget>[
      for (int index = 0; index < rows.length; index++) ...<Widget>[
        if (index > 0) const Divider(),
        rows[index],
      ],
    ];
  }
}
