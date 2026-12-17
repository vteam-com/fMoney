import 'package:money/helpers/color_helper.dart';

/// Width of the Apple grabber capsule.
const double _grabberWidth = 36;

/// Height of the Apple grabber capsule.
const double _grabberHeight = 5;

/// Room between the top of the sheet and the capsule, as on Apple's sheets.
const double _grabberTopInset = 5;

/// Height of the strip a [Grabber] takes at the top of its sheet: the room the sheet keeps free for it.
const double grabberStripHeight = 14;

/// The capsule's fully rounded ends.
const BorderRadius _grabberCorners = BorderRadius.all(Radius.circular(_grabberHeight));

/// Opacity of the grabber at rest, like Apple's tertiary label color.
const double _grabberAlpha = 0.3;

/// Opacity of the grabber while hovered or dragged.
const double _grabberHighlightedAlpha = 0.6;

/// The Apple grabber: a small capsule centered at the top of a resizable sheet that says "drag or tap me", in a strip
/// [grabberStripHeight] tall, which is also its touch target.
class Grabber extends StatelessWidget {
  /// Creates a grabber, darker when [highlighted] (hovered or dragged).
  const Grabber({super.key, this.highlighted = false});

  /// True while the pointer hovers or drags it.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: grabberStripHeight,
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.only(top: _grabberTopInset),
      child: Container(
        width: _grabberWidth,
        height: _grabberHeight,
        decoration: BoxDecoration(
          color: getColorTheme(context).onSurface.withValues(
            alpha: highlighted ? _grabberHighlightedAlpha : _grabberAlpha,
          ),
          borderRadius: _grabberCorners,
        ),
      ),
    );
  }
}
