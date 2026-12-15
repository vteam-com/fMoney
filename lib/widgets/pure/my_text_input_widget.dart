import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's one free-text field: an Apple [CupertinoTextField] on a filled rounded background.
///
/// [hintText] is the placeholder and, unless [isDense], also a caption above the field so it stays visible once
/// the field has text.
class MyTextInput extends StatefulWidget {
  const MyTextInput({
    super.key,
    this.initialValue,
    this.isDense = false,
    this.border = true,
    this.icon,
    this.controller,
    this.hintText = '',
    this.onChanged,
    this.onFieldSubmitted,
    this.suffix,
  });

  /// Whether to draw the filled rounded background; false for fields embedded in another frame.
  final bool border;

  /// Owns the text when given; otherwise the field keeps its own, seeded with [initialValue].
  final TextEditingController? controller;

  /// Placeholder, and caption above the field unless [isDense].
  final String hintText;

  /// Glyph shown before the text.
  final IconData? icon;

  /// Text the field starts with when no [controller] is given.
  final String? initialValue;

  /// Trims padding and drops the caption, for toolbars and list rows.
  final bool isDense;

  /// Called on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits (Enter).
  final ValueChanged<String>? onFieldSubmitted;

  /// Shown after the text, inside the field's background, such as a picker's buttons.
  final Widget? suffix;

  @override
  State<MyTextInput> createState() => _MyTextInputState();
}

/// Holds the field's own controller when [MyTextInput.controller] is null.
class _MyTextInputState extends State<MyTextInput> {
  TextEditingController? _ownController;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownController = TextEditingController(text: widget.initialValue);
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final IconData? icon = widget.icon;
    final double padding = widget.isDense ? SizeForPadding.medium : SizeForPadding.normal;
    final Widget field = CupertinoTextField(
      controller: widget.controller ?? _ownController,
      placeholder: widget.hintText.isEmpty ? null : widget.hintText,
      padding: EdgeInsets.all(padding),
      prefix: icon == null
          ? null
          : Padding(
              padding: EdgeInsets.only(left: padding),
              child: Icon(icon, size: SizeForIcon.medium, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
            ),
      decoration: widget.border
          ? BoxDecoration(
              color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
              borderRadius: const BorderRadius.all(Radius.circular(SizeForRadius.normal)),
            )
          : null,
      suffix: widget.suffix,
      onChanged: widget.onChanged,
      onSubmitted: widget.onFieldSubmitted,
    );
    if (widget.isDense || widget.hintText.isEmpty) {
      return field;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: SizeForPadding.small, bottom: SizeForPadding.nano),
          child: Text(
            widget.hintText,
            style: TextStyle(fontSize: SizeForText.small, color: CupertinoColors.secondaryLabel.resolveFrom(context)),
          ),
        ),
        field,
      ],
    );
  }
}
