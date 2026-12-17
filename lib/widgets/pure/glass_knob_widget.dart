import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// How long the knob takes to turn to glass and back.
const Duration _morph = Duration(milliseconds: DurationInMs.glassControl);

/// Opacity of the knob's shadow while it is solid.
const double _shadowAlpha = 0.2;

/// Blur of the knob's shadow while it is solid.
const double _shadowBlur = 4;

/// Offset of the knob's shadow while it is solid.
const Offset _shadowOffset = Offset(0, 1);

/// Width of the ring drawn around a glass control while it has keyboard focus.
const double _focusRingWidth = 3;

/// Opacity of the focus ring's accent color.
const double _focusRingAlpha = 0.5;

/// Opacity of a glass control (switch, slider) that cannot be used.
const double glassControlDisabledOpacity = 0.4;

/// Half of a length, to center the knobs and thumbs of the glass controls.
const double glassControlHalf = 2;

/// Returns the keyboard focus ring of a glass control: the [accent] color, faded, drawn outside the shape.
BorderSide glassControlFocusRing(Color accent) => BorderSide(
  color: accent.withValues(alpha: _focusRingAlpha),
  width: _focusRingWidth,
  strokeAlign: BorderSide.strokeAlignOutside,
);

/// Returns the capsule track of a glass control, in [color] or Apple's system fill, outlined by [side].
ShapeDecoration glassControlTrack(BuildContext context, {Color? color, BorderSide side = BorderSide.none}) =>
    ShapeDecoration(
      shape: StadiumBorder(side: side),
      color: color ?? CupertinoColors.systemFill.resolveFrom(context),
    );

/// The pill knob of Apple's Liquid Glass controls (switch, slider, segmented control): a solid [color] capsule with a
/// soft shadow at rest, that turns to clear glass while [isGlass] (while pressed or dragged). It fills the size it
/// is given; [side] draws an outline around it, such as a keyboard focus ring.
class GlassKnob extends StatelessWidget {
  const GlassKnob({
    super.key,
    required this.isGlass,
    this.color = CupertinoColors.white,
    this.side = BorderSide.none,
  });

  /// Color of the solid knob.
  final Color color;

  /// Whether the knob is clear glass, else solid.
  final bool isGlass;

  /// Outline around the solid knob.
  final BorderSide side;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _morph,
      child: isGlass
          ? const LiquidGlass(
              key: ValueKey<bool>(true),
              radius: SizeForRadius.capsule,
              // It lenses the track and the labels it slides over.
              floatsOverContent: true,
              child: SizedBox.expand(),
            )
          : DecoratedBox(
              key: const ValueKey<bool>(false),
              decoration: ShapeDecoration(
                shape: StadiumBorder(side: side),
                color: color,
                shadows: const <BoxShadow>[
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, _shadowAlpha),
                    blurRadius: _shadowBlur,
                    offset: _shadowOffset,
                  ),
                ],
              ),
              child: const SizedBox.expand(),
            ),
    );
  }
}
