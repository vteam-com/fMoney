import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/glass_knob_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Gap between the glass track's rim and the segments.
const double _trackInset = 2;

/// Room on each side of a segment's label.
const double _segmentHorizontalPadding = 10;

/// Room above and below a segment's label.
const double _segmentVerticalPadding = 3;

/// How much the thumb swells past its segment while dragged, when it turns to glass.
const double _draggedGrowth = 2;

/// How long the thumb takes to slide to a newly picked segment.
const Duration _slide = Duration(milliseconds: DurationInMs.glassControl);

/// Apple's Liquid Glass segmented control: the segments on a capsule of glass, the picked one under a capsule thumb
/// in [thumbColor] with its label in bold. Tap a segment to pick it, or drag across: the thumb
/// turns to clear glass and follows the finger, then settles on the segment it is let go over.
///
/// The segments are as wide as the widest one, or each as wide as its own label when [proportionalWidth].
/// With [wraps], each is as wide as its own label and they flow onto as many lines as the room needs, picked by a tap.
class MySegmentedControl extends StatefulWidget {
  const MySegmentedControl({
    super.key,
    required this.children,
    required this.groupValue,
    required this.onValueChanged,
    required this.thumbColor,
    this.proportionalWidth = false,
    this.wraps = false,
  });

  /// The segments' contents, by value, in order.
  final Map<int, Widget> children;

  /// The value of the picked segment.
  final int groupValue;

  /// Called with the value of the segment the user picks.
  final ValueChanged<int> onValueChanged;

  /// Whether each segment is as wide as its own label, instead of all as wide as the widest.
  final bool proportionalWidth;

  /// Color of the thumb under the picked segment.
  final Color thumbColor;

  /// Whether the segments flow onto more lines when they do not fit on one, for many segments such as one per table.
  final bool wraps;

  @override
  State<MySegmentedControl> createState() => _MySegmentedControlState();
}

/// Measures the segments of a [MySegmentedControl] and tracks a drag across them.
class _MySegmentedControlState extends State<MySegmentedControl> {
  /// Key of the area the segments are measured in.
  final GlobalKey _areaKey = GlobalKey();

  /// Where the finger is while dragging across the segments; null otherwise.
  double? _dragX;

  /// Keys of the segments, by value, to measure them.
  final Map<int, GlobalKey> _segmentKeys = <int, GlobalKey>{};

  /// Each segment's area in the control, by value; empty until the first layout is measured.
  Map<int, Rect> _segmentRects = <int, Rect>{};
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _measure());
    final List<int> values = widget.children.keys.toList();
    final bool wraps = widget.wraps;
    final Widget row = wraps
        ? Wrap(children: <Widget>[for (final int value in values) _buildSegment(value)])
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final int value in values)
                widget.proportionalWidth ? _buildSegment(value) : Expanded(child: _buildSegment(value)),
            ],
          );
    final Rect? thumb = _thumbRect();
    final Widget track = Padding(
      padding: const EdgeInsets.all(_trackInset),
      // a drag slides along one line, so segments on several lines are only tapped
      child: GestureDetector(
        onHorizontalDragStart: wraps
            ? null
            : (DragStartDetails details) => setState(() => _dragX = details.localPosition.dx),
        onHorizontalDragUpdate: wraps
            ? null
            : (DragUpdateDetails details) => setState(() => _dragX = details.localPosition.dx),
        onHorizontalDragEnd: wraps ? null : (DragEndDetails _) => _endDrag(),
        onHorizontalDragCancel: wraps ? null : () => setState(() => _dragX = null),
        child: Stack(
          key: _areaKey,
          clipBehavior: Clip.none,
          children: <Widget>[
            if (thumb != null)
              AnimatedPositioned.fromRect(
                duration: _dragX == null ? _slide : Duration.zero,
                curve: Curves.easeOutCubic,
                rect: thumb,
                child: GlassKnob(isGlass: _dragX != null, color: widget.thumbColor),
              ),
            // A regular control: every segment as wide as the widest.
            if (widget.proportionalWidth || wraps) row else IntrinsicWidth(child: row),
          ],
        ),
      ),
    );
    // Its own glass everywhere, a glass dialog included, like the buttons beside it; a capsule around one line,
    // a card around several, which a capsule would round away.
    return LiquidGlass(radius: _isOnSeveralLines ? SizeForRadius.card : SizeForRadius.capsule, child: track);
  }

  /// Builds the segment of [value]: its label, in bold when it is the picked one.
  Widget _buildSegment(int value) {
    final bool isPicked = value == widget.groupValue;
    final Widget text = DefaultTextStyle.merge(
      style: TextStyle(fontWeight: isPicked ? FontWeight.w600 : FontWeight.w500),
      textAlign: TextAlign.center,
      child: widget.children[value]!,
    );
    final Widget label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _segmentHorizontalPadding, vertical: _segmentVerticalPadding),
      // centered in a segment widened to the widest; a wrapped segment is as wide as its label, as a line needs
      child: widget.wraps ? text : Center(child: text),
    );
    return Semantics(
      button: true,
      selected: isPicked,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        key: _segmentKeys.putIfAbsent(value, GlobalKey.new),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onValueChanged(value),
        // The thumb is a light accent tint (clear glass while dragged), so the labels keep their own color.
        child: label,
      ),
    );
  }

  /// Ends a drag: picks the segment the finger was let go over.
  void _endDrag() {
    final double? dragX = _dragX;
    setState(() => _dragX = null);
    if (dragX != null) {
      final int value = _segmentAt(dragX);
      if (value != widget.groupValue) {
        widget.onValueChanged(value);
      }
    }
  }

  /// True once the segments are measured on more than one line.
  bool get _isOnSeveralLines => _segmentRects.values.map((Rect rect) => rect.top).toSet().length > 1;

  /// Measures where each segment sits, for the thumb, and rebuilds when that changed.
  void _measure() {
    if (!mounted) {
      return;
    }
    final RenderObject? area = _areaKey.currentContext?.findRenderObject();
    if (area is! RenderBox) {
      return;
    }
    final Map<int, Rect> rects = <int, Rect>{};
    for (final int value in widget.children.keys) {
      final RenderObject? segment = _segmentKeys[value]?.currentContext?.findRenderObject();
      if (segment is RenderBox && segment.hasSize) {
        rects[value] = segment.localToGlobal(Offset.zero, ancestor: area) & segment.size;
      }
    }
    if (!_sameRects(rects, _segmentRects)) {
      setState(() => _segmentRects = rects);
    }
  }

  /// Returns the value of the segment whose center is nearest [x].
  int _segmentAt(double x) {
    int nearest = widget.groupValue;
    double nearestDistance = double.infinity;
    for (final MapEntry<int, Rect> entry in _segmentRects.entries) {
      final double distance = (entry.value.center.dx - x).abs();
      if (distance < nearestDistance) {
        nearest = entry.key;
        nearestDistance = distance;
      }
    }
    return nearest;
  }

  /// Returns where the thumb is: under the finger while dragging, else under the picked segment; null before the
  /// segments are measured.
  Rect? _thumbRect() {
    final double? dragX = _dragX;
    if (dragX == null) {
      return _segmentRects[widget.groupValue];
    }
    final Rect? under = _segmentRects[_segmentAt(dragX)];
    if (under == null) {
      return null;
    }
    final double right = _segmentRects.values
        .map((Rect rect) => rect.right)
        .fold(0, (double a, double b) => a > b ? a : b);
    final double left = (dragX - under.width / glassControlHalf).clamp(0, right - under.width);
    return Rect.fromLTWH(left, under.top, under.width, under.height).inflate(_draggedGrowth);
  }
}

/// Returns whether [a] and [b] place the same segments at the same areas.
bool _sameRects(Map<int, Rect> a, Map<int, Rect> b) =>
    a.length == b.length && a.entries.every((MapEntry<int, Rect> entry) => b[entry.key] == entry.value);
