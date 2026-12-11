import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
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
const Duration _slide = Duration(milliseconds: 260);

/// Half of a length.
const double _half = 2;

/// Apple's Liquid Glass segmented control: the segments on a capsule of glass, the picked one under a capsule thumb
/// in [thumbColor] with its label in the theme's onPrimary. Tap a segment to pick it, or drag across: the thumb
/// turns to clear glass and follows the finger, then settles on the segment it is let go over.
///
/// The segments are as wide as the widest one, or each as wide as its own label when [proportionalWidth].
class MySegmentedControl extends StatefulWidget {
  const MySegmentedControl({
    super.key,
    required this.children,
    required this.groupValue,
    required this.onValueChanged,
    required this.thumbColor,
    this.proportionalWidth = false,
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
    final Widget row = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final int value in values)
          widget.proportionalWidth ? _buildSegment(context, value) : Expanded(child: _buildSegment(context, value)),
      ],
    );
    final Rect? thumb = _thumbRect();
    final Widget track = Padding(
      padding: const EdgeInsets.all(_trackInset),
      child: GestureDetector(
        onHorizontalDragStart: (DragStartDetails details) => setState(() => _dragX = details.localPosition.dx),
        onHorizontalDragUpdate: (DragUpdateDetails details) => setState(() => _dragX = details.localPosition.dx),
        onHorizontalDragEnd: (DragEndDetails _) => _endDrag(),
        onHorizontalDragCancel: () => setState(() => _dragX = null),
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
            if (widget.proportionalWidth) row else IntrinsicWidth(child: row),
          ],
        ),
      ),
    );
    // Already on glass (a glass panel): a plain filled track, as Apple never stacks glass on glass.
    if (LiquidGlass.isOnGlass(context)) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: CupertinoDynamicColor.resolve(CupertinoColors.tertiarySystemFill, context),
        ),
        child: track,
      );
    }
    return LiquidGlass(radius: liquidGlassCapsuleRadius, child: track);
  }

  /// Builds the segment of [value]: its label, on the accent color when it is the picked one at rest.
  Widget _buildSegment(BuildContext context, int value) {
    final bool isPicked = value == widget.groupValue;
    final Widget label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _segmentHorizontalPadding, vertical: _segmentVerticalPadding),
      child: Center(
        child: DefaultTextStyle.merge(
          style: TextStyle(fontWeight: isPicked ? FontWeight.w600 : FontWeight.w500),
          textAlign: TextAlign.center,
          child: widget.children[value]!,
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: isPicked,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        key: _segmentKeys.putIfAbsent(value, GlobalKey.new),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onValueChanged(value),
        // While dragging, the thumb is clear glass, so the labels keep their own color.
        child: isPicked && _dragX == null ? onAccentColors(context, label) : label,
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
    final double left = (dragX - under.width / _half).clamp(0, right - under.width);
    return Rect.fromLTWH(left, under.top, under.width, under.height).inflate(_draggedGrowth);
  }
}

/// Returns whether [a] and [b] place the same segments at the same areas.
bool _sameRects(Map<int, Rect> a, Map<int, Rect> b) =>
    a.length == b.length && a.entries.every((MapEntry<int, Rect> entry) => b[entry.key] == entry.value);

/// Draws the text and icons of [child] in the onPrimary color, for content sitting on the accent color. The theme's
/// text styles are recolored too, so a label styled from the text theme stays readable; images (a currency flag)
/// keep their own colors. A label that sets an explicit color must drop it when its segment is picked.
Widget onAccentColors(BuildContext context, Widget child) {
  final ThemeData theme = Theme.of(context);
  final Color onAccent = theme.colorScheme.onPrimary;
  return Theme(
    data: theme.copyWith(
      textTheme: theme.textTheme.apply(bodyColor: onAccent, displayColor: onAccent),
      iconTheme: theme.iconTheme.copyWith(color: onAccent),
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: onAccent),
      child: child,
    ),
  );
}
