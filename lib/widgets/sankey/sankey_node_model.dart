import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/sankey/sankey_entry_model.dart';

/// A placed Sankey node: where it is drawn, how it reads and the entry it stands for.
class SankeyNode {
  /// Creates a node drawn in [rect] with [color], showing [label], for [entry].
  const SankeyNode({required this.rect, required this.label, required this.color, required this.entry});

  /// Fill color.
  final Color color;

  /// Entry the node stands for, used by its tooltip and clicks.
  final SanKeyEntry entry;

  /// Text drawn centered on the node.
  final String label;

  /// Area the node covers.
  final Rect rect;
}
