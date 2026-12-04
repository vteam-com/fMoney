import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/sankey/sankey_colors_model.dart';
import 'package:money/widgets/sankey/sankey_data_model.dart';
import 'package:money/widgets/sankey/sankey_entry_model.dart';
import 'package:money/widgets/sankey/sankey_helper.dart';
import 'package:money/widgets/sankey/sankey_layout_model.dart';
import 'package:money/widgets/sankey/sankey_node_model.dart';

export 'package:money/widgets/sankey/sankey_averaging_model.dart';
export 'package:money/widgets/sankey/sankey_colors_model.dart';
export 'package:money/widgets/sankey/sankey_data_model.dart';
export 'package:money/widgets/sankey/sankey_entry_kind_model.dart';
export 'package:money/widgets/sankey/sankey_entry_model.dart';
export 'package:money/widgets/sankey/sankey_helper.dart';
export 'package:money/widgets/sankey/sankey_layout_model.dart';
export 'package:money/widgets/sankey/sankey_node_model.dart';

const double _tooltipOffset = 16;
const double _highlightStrokeWidth = 2;
const double _halfRatio = 0.5;

/// Interactive Sankey chart: hovering a node shows its tooltip, clicking drills into it,
/// double-clicking opens its transactions.
class SankeyWidget extends StatefulWidget {
  /// Creates a chart of [data] painted with [colors].
  const SankeyWidget({
    super.key,
    required this.data,
    required this.colors,
    required this.compactView,
    required this.tooltipBuilder,
    this.onDrillDown,
    this.onOpenTransactions,
  });

  /// Colors of the nodes and links.
  final SankeyColors colors;

  /// True to shorten the names and the center blocks for small screens.
  final bool compactView;

  /// What to chart.
  final SankeyData data;

  /// Called with a clicked node that has subcategories.
  final void Function(SanKeyEntry entry)? onDrillDown;

  /// Called with a double-clicked node that stands for categories.
  final void Function(SanKeyEntry entry)? onOpenTransactions;

  /// Builds the tooltip of a hovered node drawn in a given color.
  final Widget Function(SanKeyEntry entry, Color color) tooltipBuilder;

  @override
  State<SankeyWidget> createState() => _SankeyWidgetState();
}

class _SankeyWidgetState extends State<SankeyWidget> {
  bool _isHovering = false;
  Offset _pointer = Offset.zero;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final SankeyLayout layout = SankeyLayout.compute(
          data: widget.data,
          width: width,
          colors: widget.colors,
          compact: widget.compactView,
        );
        final SankeyNode? hovered = _isHovering ? layout.nodeAt(_pointer) : null;
        final bool showOnRight = _pointer.dx < width * _halfRatio;

        return SizedBox(
          width: width,
          height: layout.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              MouseRegion(
                cursor: hovered != null && _isClickable(hovered.entry) ? SystemMouseCursors.click : MouseCursor.defer,
                onHover: (PointerHoverEvent event) => setState(() {
                  _isHovering = true;
                  _pointer = event.localPosition;
                }),
                onExit: (PointerExitEvent _) => setState(() => _isHovering = false),
                child: Listener(
                  onPointerDown: (PointerDownEvent event) => _pointer = event.localPosition,
                  child: GestureDetector(
                    onTap: () => _onTap(layout),
                    onDoubleTap: () => _onDoubleTap(layout),
                    child: CustomPaint(
                      size: Size(width, layout.height),
                      painter: _SankeyPainter(layout: layout, highlighted: hovered),
                    ),
                  ),
                ),
              ),
              if (hovered != null)
                Positioned(
                  left: showOnRight ? _pointer.dx + _tooltipOffset : null,
                  right: showOnRight ? null : width - _pointer.dx + _tooltipOffset,
                  top: _pointer.dy + _tooltipOffset,
                  child: IgnorePointer(child: widget.tooltipBuilder(hovered.entry, hovered.color)),
                ),
            ],
          ),
        );
      },
    );
  }

  /// True when clicking or double-clicking [entry] does something.
  bool _isClickable(SanKeyEntry entry) =>
      (entry.canDrillDown && widget.onDrillDown != null) ||
      (entry.categoryNames.isNotEmpty && widget.onOpenTransactions != null);

  /// Opens the transactions of the node under the last pointer position, when it stands for categories.
  void _onDoubleTap(SankeyLayout layout) {
    final SanKeyEntry? entry = layout.nodeAt(_pointer)?.entry;
    if (entry != null && entry.categoryNames.isNotEmpty) {
      widget.onOpenTransactions?.call(entry);
    }
  }

  /// Drills into the node under the last pointer position, when it has subcategories.
  void _onTap(SankeyLayout layout) {
    final SanKeyEntry? entry = layout.nodeAt(_pointer)?.entry;
    if (entry != null && entry.canDrillDown) {
      widget.onDrillDown?.call(entry);
    }
  }
}

/// Paints a computed [SankeyLayout], outlining the [highlighted] node.
class _SankeyPainter extends CustomPainter {
  /// Creates a painter for [layout].
  _SankeyPainter({required this.layout, required this.highlighted});

  final SankeyNode? highlighted;
  final SankeyLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    for (final SankeyLink link in layout.links) {
      drawChanel(canvas: canvas, start: link.start, end: link.end, color: link.color);
    }
    for (final SankeyNode node in layout.nodes) {
      canvas.drawRect(node.rect, Paint()..color = node.color);
      drawTextInRect(canvas, node.label, node.rect, color: layout.colors.textColor, textAlign: TextAlign.center);
      if (identical(node, highlighted)) {
        canvas.drawRect(
          node.rect,
          Paint()
            ..color = layout.colors.textColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = _highlightStrokeWidth,
        );
      }
    }
  }

  @override
  bool shouldRebuildSemantics(_SankeyPainter oldDelegate) => false;

  @override
  bool shouldRepaint(_SankeyPainter oldDelegate) => true;
}
