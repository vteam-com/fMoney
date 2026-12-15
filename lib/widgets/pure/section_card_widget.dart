import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's padded card holding a column of content, such as an About section or a preview.
///
/// With a [title] and [separated] rows it is Apple's inset grouped list, as in Settings: the heading above the
/// card in the secondary label color, and a hairline between rows.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.spacing = 0,
    this.title,
    this.separated = false,
    this.trailing,
    this.filled = true,
    super.key,
  });

  /// The content, top to bottom.
  final List<Widget> children;

  /// How [children] are aligned across the card.
  final CrossAxisAlignment crossAxisAlignment;

  /// Whether the card paints its own fill. False lets the host's background show through, for content whose colors
  /// keep their contrast on every surface, such as a list of names and values.
  final bool filled;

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
    final Widget content = Padding(
      // List rows bring their own height, so a grouped list only needs a thin margin above and below them
      padding: separated
          ? const EdgeInsets.symmetric(horizontal: SizeForPadding.large, vertical: SizeForPadding.small)
          : const EdgeInsets.all(SizeForPadding.large),
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        spacing: spacing,
        children: separated ? _withSeparators(children) : children,
      ),
    );
    final Widget card = filled ? Card(child: content) : content;
    final String? heading = title;
    if (heading == null) {
      return card;
    }
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(SizeForPadding.large, 0, SizeForPadding.large, SizeForPadding.normal),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    heading,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: colors.onSurfaceVariant),
                  ),
                ),
              ),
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
