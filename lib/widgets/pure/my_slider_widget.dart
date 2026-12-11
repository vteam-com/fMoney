import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/glass_knob_widget.dart';

/// Height the slider takes, unless its parent makes it shorter: Apple's minimum touch target.
const double _height = 48;

/// Gap between each end of the track and the slider's edge, so a knob at either end stays whole.
const double sliderTrackInset = SizeForPadding.huge;

/// Thickness of the track.
const double _trackHeight = 6;

/// Width of a knob at rest: a pill, wider than tall, as in Apple's sliders.
const double _knobWidth = 32;

/// Height of a knob at rest.
const double _knobHeight = 20;

/// How much a knob swells while dragged, when it turns to glass.
const double _pressedGrowth = 12;

/// How long a knob takes to swell or settle.
const Duration _motion = Duration(milliseconds: 180);

/// Opacity of a slider that cannot be used.
const double _disabledOpacity = 0.4;

/// Width of the ring drawn around the active knob while the slider has keyboard focus.
const double _focusRingWidth = 3;

/// Opacity of the focus ring's accent color.
const double _focusRingAlpha = 0.5;

/// Share of the range one arrow key moves a knob when the slider has no divisions.
const double _keyboardStepShare = 0.05;

/// Half of a length.
const double _half = 2;

/// Put between a range's two values when a screen reader announces it.
const String _rangeSeparator = ' – ';

/// The app's one slider, Apple's Liquid Glass slider: a capsule track filled with the accent color up to the knob, and
/// a white pill knob that swells into clear glass while dragged. With [MySlider.range] it has two knobs and fills
/// between them. Drag a knob, or tap the track to move the nearest knob there; with keyboard focus, the arrow keys
/// move it. [divisions] snaps the values to that many equal steps. [showsTrack] off leaves the track to what is
/// painted behind the slider, such as a color gradient. A null callback shows it disabled.
///
/// The track starts and ends [sliderTrackInset] from the slider's edges.
class MySlider extends StatefulWidget {
  /// A slider choosing one [value] between [min] and [max]; [onChanged] gets each new value while dragging.
  const MySlider({
    super.key,
    required double value,
    required ValueChanged<double>? onChanged,
    required this.min,
    required this.max,
    this.divisions,
    this.showsTrack = true,
  }) : start = value,
       end = null,
       onValueChanged = onChanged,
       onRangeChanged = null;

  /// A slider choosing a range, [values], between [min] and [max]; [onChanged] gets each new range while dragging.
  MySlider.range({
    super.key,
    required RangeValues values,
    required ValueChanged<RangeValues>? onChanged,
    required this.min,
    required this.max,
    this.divisions,
  }) : start = values.start,
       end = values.end,
       onValueChanged = null,
       onRangeChanged = onChanged,
       showsTrack = true;

  /// Number of equal steps the values snap to; null lets them take any value.
  final int? divisions;

  /// The range's end, or null for a one-value slider.
  final double? end;

  /// The largest value.
  final double max;

  /// The smallest value.
  final double min;

  /// Called with each new range of a range slider.
  final ValueChanged<RangeValues>? onRangeChanged;

  /// Called with each new value of a one-value slider.
  final ValueChanged<double>? onValueChanged;

  /// Whether the slider draws its track; off where a gradient behind it is the track.
  final bool showsTrack;

  /// The value of a one-value slider, or the range's start.
  final double start;

  @override
  State<MySlider> createState() => _MySliderState();
}

/// Tracks which knob is dragged and the keyboard focus of a [MySlider].
class _MySliderState extends State<MySlider> {
  /// The knob being dragged or moved by the keyboard: 0, or 1 for a range's end.
  int _activeKnob = 0;

  /// Whether the slider has keyboard focus.
  bool _isFocused = false;

  /// Whether a knob is being dragged.
  bool _isPressed = false;
  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    return Semantics(
      slider: true,
      enabled: _isEnabled,
      value: _values.map(_describe).join(_rangeSeparator),
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _nudge(-1),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _nudge(-1),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => _nudge(1),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _nudge(1),
        },
        child: Focus(
          canRequestFocus: _isEnabled,
          onFocusChange: (bool isFocused) => setState(() => _isFocused = isFocused),
          child: Opacity(
            opacity: _isEnabled ? 1 : _disabledOpacity,
            child: SizedBox(
              height: _height,
              child: LayoutBuilder(
                builder: (BuildContext _, BoxConstraints constraints) =>
                    _buildSlider(colors, constraints.maxWidth - sliderTrackInset * _half, constraints.maxHeight),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds knob [index] centered on [centerX] in a slider [height] tall: clear glass while dragged, a white pill at
  /// rest.
  Widget _buildKnob(ColorScheme colors, int index, double centerX, double height) {
    final bool isActive = index == _activeKnob;
    final bool isGlass = isActive && _isPressed;
    const double roomWidth = _knobWidth + _pressedGrowth;
    const double roomHeight = _knobHeight + _pressedGrowth;
    // The knob follows the finger exactly; only its swelling into glass is animated.
    return Positioned(
      left: centerX - roomWidth / _half,
      top: (height - roomHeight) / _half,
      width: roomWidth,
      height: roomHeight,
      child: Center(
        child: AnimatedContainer(
          duration: _motion,
          curve: Curves.easeOut,
          width: isGlass ? roomWidth : _knobWidth,
          height: isGlass ? roomHeight : _knobHeight,
          child: GlassKnob(
            isGlass: isGlass,
            side: _isFocused && isActive
                ? BorderSide(
                    color: colors.primary.withValues(alpha: _focusRingAlpha),
                    width: _focusRingWidth,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  )
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  /// Builds the track and the knobs over a track [trackWidth] wide in a slider [height] tall, and takes the drags and
  /// taps.
  Widget _buildSlider(ColorScheme colors, double trackWidth, double height) {
    final List<double> values = _values;
    final double trackTop = (height - _trackHeight) / _half;
    final double fillStart = values.length == 1 ? 0 : _offsetOf(values.first, trackWidth);
    final double fillEnd = _offsetOf(values.last, trackWidth);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: _isEnabled ? (TapUpDetails details) => _tapAt(details.localPosition.dx, trackWidth) : null,
      onHorizontalDragStart: _isEnabled
          ? (DragStartDetails details) => _startDrag(details.localPosition.dx, trackWidth)
          : null,
      onHorizontalDragUpdate: _isEnabled
          ? (DragUpdateDetails details) => _moveActiveKnob(details.localPosition.dx, trackWidth)
          : null,
      onHorizontalDragEnd: _isEnabled ? (DragEndDetails _) => setState(() => _isPressed = false) : null,
      onHorizontalDragCancel: _isEnabled ? () => setState(() => _isPressed = false) : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          if (widget.showsTrack) ...<Widget>[
            Positioned(
              left: sliderTrackInset,
              top: trackTop,
              width: trackWidth,
              height: _trackHeight,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: CupertinoColors.systemFill.resolveFrom(context),
                ),
              ),
            ),
            Positioned(
              left: sliderTrackInset + fillStart,
              top: trackTop,
              width: fillEnd - fillStart,
              height: _trackHeight,
              child: DecoratedBox(
                decoration: ShapeDecoration(shape: const StadiumBorder(), color: colors.primary),
              ),
            ),
          ],
          for (int index = 0; index < values.length; index++)
            _buildKnob(colors, index, sliderTrackInset + _offsetOf(values[index], trackWidth), height),
        ],
      ),
    );
  }

  /// Returns [value] as screen readers announce it: whole numbers when it snaps to whole steps.
  String _describe(double value) => _step >= 1 ? value.round().toString() : value.toStringAsFixed(_half.toInt());

  /// Whether the slider can be used.
  bool get _isEnabled => widget.onValueChanged != null || widget.onRangeChanged != null;

  /// Moves the active knob to [x].
  void _moveActiveKnob(double x, double trackWidth) => _setActiveKnob(_valueAt(x, trackWidth));

  /// Returns the knob closest to [value]: the end knob when it is past both, so a range can still grow.
  int _nearestKnob(double value) {
    final List<double> values = _values;
    if (values.length == 1) {
      return 0;
    }
    final double toStart = (value - values.first).abs();
    final double toEnd = (value - values.last).abs();
    return toEnd < toStart || (toEnd == toStart && value > values.last) ? 1 : 0;
  }

  /// Moves the active knob by [steps] steps, from the keyboard.
  void _nudge(int steps) => _setActiveKnob(_snap(_values[_activeKnob] + steps * _step));

  /// Returns the offset of [value] from the track's start, on a track [trackWidth] wide.
  double _offsetOf(double value, double trackWidth) {
    final double span = widget.max - widget.min;
    return span <= 0 ? 0 : (value - widget.min) / span * trackWidth;
  }

  /// Sets the active knob to [value], keeping a range's start at or before its end, and reports the change.
  void _setActiveKnob(double value) {
    final double? end = widget.end;
    if (end == null) {
      if (value != widget.start) {
        widget.onValueChanged?.call(value);
      }
      return;
    }
    final RangeValues range = _activeKnob == 0
        ? RangeValues(value.clamp(widget.min, end), end)
        : RangeValues(widget.start, value.clamp(widget.start, widget.max));
    if (range.start != widget.start || range.end != end) {
      widget.onRangeChanged?.call(range);
    }
  }

  /// Returns [value] snapped to the nearest division, within [MySlider.min] and [MySlider.max].
  double _snap(double value) {
    final int? divisions = widget.divisions;
    final double clamped = value.clamp(widget.min, widget.max);
    if (divisions == null || divisions <= 0) {
      return clamped;
    }
    return widget.min + ((clamped - widget.min) / _step).round() * _step;
  }

  /// Starts dragging the knob nearest [x].
  void _startDrag(double x, double trackWidth) {
    setState(() {
      _activeKnob = _nearestKnob(_valueAt(x, trackWidth));
      _isPressed = true;
    });
    _moveActiveKnob(x, trackWidth);
  }

  /// How far one division, or one arrow key press without divisions, moves a knob.
  double get _step {
    final double span = widget.max - widget.min;
    final int? divisions = widget.divisions;
    return divisions == null || divisions <= 0 ? span * _keyboardStepShare : span / divisions;
  }

  /// Moves the knob nearest a tap at [x] there.
  void _tapAt(double x, double trackWidth) {
    setState(() => _activeKnob = _nearestKnob(_valueAt(x, trackWidth)));
    _moveActiveKnob(x, trackWidth);
  }

  /// Returns the value at [x], the pointer's offset from the slider's start, snapped to the divisions.
  double _valueAt(double x, double trackWidth) {
    final double share = trackWidth <= 0 ? 0 : ((x - sliderTrackInset) / trackWidth).clamp(0, 1);
    return _snap(widget.min + share * (widget.max - widget.min));
  }

  /// The knobs' values, in order.
  List<double> get _values => <double>[widget.start, ?widget.end];
}
