import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Width kept for the chevron at the end of the face.
const double _chevronRoom = 28;

/// The face of an Apple pop-up button on Liquid Glass: the current [text] (or [hint] while there is none) and the
/// up-down chevron, under an optional floating [label]. Every pop-up menu shows it as its button ([MyDropdown], the
/// Assistant's accounts menu), so they all look alike.
class PopUpButtonFace extends StatelessWidget {
  /// Creates a face showing [text], or [hint] while [text] is null.
  const PopUpButtonFace({super.key, required this.text, this.label, this.hint, this.expand = false});

  /// Whether the face fills the available width (in a form) instead of fitting its content (in a toolbar).
  ///
  /// The face never measures its parent (no LayoutBuilder), so it also works inside IntrinsicWidth and Rows.
  final bool expand;

  /// Text shown while [text] is null.
  final String? hint;

  /// Caption above the text.
  final String? label;

  /// The current choice, or null to show [hint].
  final String? text;

  @override
  Widget build(BuildContext context) {
    final String? text = this.text;
    final Widget field = InputDecorator(
      isEmpty: text == null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        // The glass is the field's fill.
        filled: false,
        border: InputBorder.none,
        // Apple's pop-up button is as tall as its text: no room kept for a 48-pixel touch target around the chevron.
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SizeForPadding.large,
          vertical: SizeForPadding.medium,
        ),
        suffixIcon: const Icon(CupertinoIcons.chevron_up_chevron_down, size: SizeForIcon.small),
        suffixIconConstraints: const BoxConstraints(minWidth: _chevronRoom),
      ),
      child: text == null ? null : Text(text, overflow: TextOverflow.ellipsis),
    );
    // A text field needs a bounded width: fill it, or take the content's own (which an unbounded Row allows).
    return LiquidGlass(
      // A capsule, as Apple's pop-up buttons; a floating label needs the field's squarer corners.
      radius: label == null ? liquidGlassCapsuleRadius : SizeForRadius.normal,
      child: expand ? SizedBox(width: double.infinity, child: field) : IntrinsicWidth(child: field),
    );
  }
}
