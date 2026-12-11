import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/pure/glass_knob_widget.dart';

/// Width of the switch's track, as Apple's.
const double _trackWidth = 64;

/// Height of the switch's track, as Apple's.
const double _trackHeight = 28;

/// Gap between the knob and the track's edge.
const double _knobInset = 2;

/// Width of the knob at rest: a pill, wider than tall.
const double _knobWidth = 38;

/// Height of the knob at rest.
const double _knobHeight = _trackHeight - _knobInset * 2;

/// How much the knob swells while pressed, when it turns to glass.
const double _pressedGrowth = 10;

/// How long the knob takes to slide, swell or settle.
const Duration _motion = Duration(milliseconds: 220);

/// Opacity of a switch that cannot be used.
const double _disabledOpacity = 0.4;

/// Width of the ring drawn around the switch while it has keyboard focus.
const double _focusRingWidth = 3;

/// Opacity of the focus ring's accent color.
const double _focusRingAlpha = 0.5;

/// Half of a length: the middle of the track.
const double _half = 2;

/// The app's one on/off switch, Apple's Liquid Glass switch: a capsule track, accent-colored when on, and a white
/// pill knob that swells into clear glass while pressed or dragged, bending the track behind it. Tap it to flip it,
/// or drag the knob across; Space or Enter flip it from the keyboard. [onChanged] null shows it disabled.
class MySwitch extends StatefulWidget {
  const MySwitch({super.key, required this.value, required this.onChanged});

  /// Called with the new value when the user flips it; null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Whether the switch is on.
  final bool value;

  @override
  State<MySwitch> createState() => _MySwitchState();
}

/// Tracks the press, the drag and the keyboard focus of a [MySwitch].
class _MySwitchState extends State<MySwitch> {
  /// Where the dragged knob is, from 0 (off) to 1 (on); null when it is not being dragged.
  double? _dragPosition;

  /// Whether the keyboard focus ring shows.
  bool _isFocused = false;

  /// Whether a finger or the pointer is down on the switch, or its knob is still sliding after a flip.
  bool _isPressed = false;

  /// Turns the knob back to white once it has slid across after a flip.
  Timer? _settleTimer;
  @override
  void dispose() {
    _settleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final double position = _dragPosition ?? (widget.value ? 1 : 0);
    final bool isOn = position >= 1 / _half;
    final double knobWidth = _knobWidth + (_isPressed ? _pressedGrowth : 0);
    final double knobHeight = _knobHeight + (_isPressed ? _pressedGrowth : 0);
    final double travel = _trackWidth - _knobInset * _half - _knobWidth;
    final double knobCenterX = _knobInset + _knobWidth / _half + travel * position;
    return Semantics(
      toggled: widget.value,
      enabled: _isEnabled,
      onTap: _isEnabled ? _flip : null,
      child: FocusableActionDetector(
        enabled: _isEnabled,
        mouseCursor: _isEnabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (bool isFocused) => setState(() => _isFocused = isFocused),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (ActivateIntent _) => _flip()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _isEnabled ? (TapDownDetails _) => setState(() => _isPressed = true) : null,
          onTapUp: _isEnabled ? (TapUpDetails _) => _flip() : null,
          onTapCancel: _isEnabled ? () => setState(() => _isPressed = false) : null,
          onHorizontalDragStart: _isEnabled ? (DragStartDetails _) => setState(() => _isPressed = true) : null,
          onHorizontalDragUpdate: _isEnabled ? (DragUpdateDetails details) => _drag(details, travel) : null,
          onHorizontalDragEnd: _isEnabled ? (DragEndDetails _) => _endDrag() : null,
          onHorizontalDragCancel: _isEnabled
              ? () => setState(() {
                  _isPressed = false;
                  _dragPosition = null;
                })
              : null,
          child: Opacity(
            opacity: _isEnabled ? 1 : _disabledOpacity,
            child: SizedBox(
              width: _trackWidth,
              height: _trackHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned.fill(
                    child: AnimatedContainer(
                      duration: _motion,
                      decoration: ShapeDecoration(
                        shape: StadiumBorder(
                          side: _isFocused
                              ? BorderSide(
                                  color: colors.primary.withValues(alpha: _focusRingAlpha),
                                  width: _focusRingWidth,
                                  strokeAlign: BorderSide.strokeAlignOutside,
                                )
                              : BorderSide.none,
                        ),
                        color: isOn ? colors.primary : CupertinoColors.systemFill.resolveFrom(context),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: _dragPosition == null ? _motion : Duration.zero,
                    curve: Curves.easeOutBack,
                    left: knobCenterX - knobWidth / _half,
                    top: (_trackHeight - knobHeight) / _half,
                    width: knobWidth,
                    height: knobHeight,
                    child: GlassKnob(isGlass: _isPressed),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Moves the dragged knob by [details], over [travel] pixels from off to on.
  void _drag(DragUpdateDetails details, double travel) {
    final double start = _dragPosition ?? (widget.value ? 1 : 0);
    final double delta = details.primaryDelta ?? 0;
    final double signed = Directionality.of(context) == TextDirection.rtl ? -delta : delta;
    setState(() => _dragPosition = (start + signed / travel).clamp(0, 1));
  }

  /// Ends a drag: the switch takes the side the knob was let go on.
  void _endDrag() {
    final bool newValue = (_dragPosition ?? (widget.value ? 1 : 0)) >= 1 / _half;
    setState(() {
      _isPressed = false;
      _dragPosition = null;
    });
    if (newValue != widget.value) {
      widget.onChanged?.call(newValue);
    }
  }

  /// Flips the switch, from a tap, a screen reader or the keyboard. The knob stays glass while it slides across, as
  /// Apple's does, then settles back to white.
  void _flip() {
    setState(() => _isPressed = true);
    widget.onChanged?.call(!widget.value);
    _settleTimer?.cancel();
    _settleTimer = Timer(_motion, () => setState(() => _isPressed = false));
  }

  /// Whether the switch can be used.
  bool get _isEnabled => widget.onChanged != null;
}
