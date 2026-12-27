import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';

/// Width of a letter strip, Apple's section index.
const double indexLetterWidth = 20;

/// Opacity of a letter that has nothing to go to.
const double _unavailableLetterAlpha = 0.3;

/// One letter of Apple's section index, the A–Z strip beside a list: plain accent text, dimmed when [onTap] is null
/// as it has nothing to go to, and in the app's [selectedItemColors] while [isSelected] (a letter
/// filtering a list). Every letter strip in the app ([ListJumpBar], [PickerLetters]) is made of these, so they look
/// alike.
class IndexLetter extends StatelessWidget {
  const IndexLetter({super.key, required this.letter, required this.onTap, this.isSelected = false});

  /// Whether the letter is the one in use, such as the letter a list is filtered on.
  final bool isSelected;

  /// The letter shown.
  final String letter;

  /// Called when the letter is tapped; null dims it and ignores taps.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final VoidCallback? onTap = this.onTap;
    final ({Color background, Color foreground}) selection = selectedItemColors(context);
    final Color color = isSelected
        ? selection.foreground
        : onTap == null
        ? colors.onSurface.withValues(alpha: _unavailableLetterAlpha)
        : colors.primary;
    final Widget label = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          letter,
          style: TextStyle(fontSize: SizeForText.tiny, fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
    final Widget face = isSelected
        ? DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: selection.background,
            ),
            child: label,
          )
        : label;
    if (onTap == null) {
      return face;
    }
    return Semantics(
      button: true,
      selected: isSelected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: face),
      ),
    );
  }
}
