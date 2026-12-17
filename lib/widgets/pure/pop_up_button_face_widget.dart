import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/form_field_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Room kept at the end of the face for the chevron: its width and the gap before it.
const double _chevronRoom = SizeForIcon.small + SizeForPadding.normal;

/// The face of an Apple pop-up button on a Liquid Glass capsule: the current [text] (or [hint] while there is none)
/// and the up-down chevron, under an optional caption [label] ([myFormField], as every form control). Every pop-up
/// menu shows it as its button ([MyDropdown], the Assistant's accounts menu, the recent files), so they all look alike.
class PopUpButtonFace extends StatelessWidget {
  /// Creates a face showing [text], or [hint] while [text] is null.
  const PopUpButtonFace({
    super.key,
    required this.text,
    this.label,
    this.hint,
    this.expand = false,
    this.content,
  });

  /// Shown in place of [text], for a caption richer than plain text, such as a file path's styled parts.
  final Widget? content;

  /// Whether the face fills the available width (in a form) instead of fitting its content (in a toolbar).
  ///
  /// The face never measures its parent (no LayoutBuilder), so it also works inside IntrinsicWidth and Rows.
  final bool expand;

  /// Text shown while [text] is null.
  final String? hint;

  /// Caption above the button.
  final String? label;

  /// The current choice, or null to show [hint].
  final String? text;

  @override
  Widget build(BuildContext context) {
    final String? text = this.text;
    final Widget caption =
        content ??
        (text == null
            ? Text(hint ?? '', overflow: TextOverflow.ellipsis, style: _hintStyle(context))
            : Text(text, overflow: TextOverflow.ellipsis));
    final Widget face = LiquidGlass(
      radius: SizeForRadius.capsule,
      child: DefaultTextStyle(
        style: CupertinoTheme.of(context).textTheme.textStyle,
        // The chevron sits in room kept at the end, outside the layout of the text: squeezed narrower than its chevron
        // (a crowded toolbar), the face is cut off by its glass rather than overflow.
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: <Widget>[
            Padding(
              // as tall as a text field (MyTextInput) and a button, in the same type, its text lined up with its caption
              padding: formControlPadding.copyWith(right: formControlPadding.right + _chevronRoom),
              child: expand ? SizedBox(width: double.infinity, child: caption) : caption,
            ),
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: formControlPadding.right,
              child: const Icon(CupertinoIcons.chevron_up_chevron_down, size: SizeForIcon.small),
            ),
          ],
        ),
      ),
    );
    final String? label = this.label;
    return label == null ? face : myFormField(title: label, child: face);
  }

  /// The style of the [hint]: the placeholder color, as in a text field.
  static TextStyle _hintStyle(BuildContext context) =>
      TextStyle(color: CupertinoColors.placeholderText.resolveFrom(context));
}
