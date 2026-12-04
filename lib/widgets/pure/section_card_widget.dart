import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's padded card holding a column of content, such as an About section or a preview.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.spacing = 0,
    super.key,
  });

  /// The content, top to bottom.
  final List<Widget> children;

  /// How [children] are aligned across the card.
  final CrossAxisAlignment crossAxisAlignment;

  /// The vertical gap between [children]; use a [SizeForPadding] value.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.large),
        child: Column(
          crossAxisAlignment: crossAxisAlignment,
          spacing: spacing,
          children: children,
        ),
      ),
    );
  }
}
