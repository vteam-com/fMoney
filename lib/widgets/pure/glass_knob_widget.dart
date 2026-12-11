import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// How long the knob takes to turn to glass and back.
const Duration _morph = Duration(milliseconds: 200);

/// Opacity of the knob's shadow while it is solid.
const double _shadowAlpha = 0.2;

/// Blur of the knob's shadow while it is solid.
const double _shadowBlur = 4;

/// Offset of the knob's shadow while it is solid.
const Offset _shadowOffset = Offset(0, 1);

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
          ? const LiquidGlass(key: ValueKey<bool>(true), radius: liquidGlassCapsuleRadius, child: SizedBox.expand())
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
