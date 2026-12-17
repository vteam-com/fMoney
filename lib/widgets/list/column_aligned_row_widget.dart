import 'package:cupertino_ui/cupertino_ui.dart';

/// A list row lined up with the list's header, body and footer: an optional [selection] slot (the
/// multi-selection check box), then [child] taking the rest of the width.
class ColumnAlignedRow extends StatelessWidget {
  /// Creates a row of [selection] then [child], inside [padding] over [decoration].
  const ColumnAlignedRow({
    required this.child,
    super.key,
    this.selection,
    this.padding = EdgeInsets.zero,
    this.decoration,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  /// The row's content, after the selection slot.
  final Widget child;

  /// How [selection] and [child] line up vertically.
  final CrossAxisAlignment crossAxisAlignment;

  /// What the row is drawn over.
  final Decoration? decoration;

  /// Room around the row.
  final EdgeInsetsGeometry padding;

  /// The selection slot, or null for none.
  final Widget? selection;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: decoration,
      child: Row(
        crossAxisAlignment: crossAxisAlignment,
        children: <Widget>[
          ?selection,
          Expanded(child: child),
        ],
      ),
    );
  }
}
