import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/form_field_widget.dart';

/// The app's one free-text field, as Apple draws text entry: an Apple [CupertinoTextField] on a filled background
/// (the system's tertiary fill), as tall as the pop-up buttons beside it. A single-line field is a capsule, to match
/// the glass controls next to it; a multi-line one has the card's corners.
///
/// [hintText] is the placeholder and, unless [isDense], also the caption above the field ([myFormField]) so it stays
/// visible once the field has text.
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
    this.minLines,
    this.maxLines = 1,
    this.expands = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
  });

  /// Apple's search field: a magnifier before the text and [hintText] as its placeholder only, no caption.
  const MyTextInput.search({
    super.key,
    required this.hintText,
    this.initialValue,
    this.border = true,
    this.onChanged,
    this.onFieldSubmitted,
  }) : icon = CupertinoIcons.search,
       isDense = true,
       controller = null,
       suffix = null,
       minLines = null,
       maxLines = 1,
       expands = false,
       keyboardType = null,
       textInputAction = null,
       inputFormatters = null;

  /// Whether to draw the filled background; false for fields embedded in another frame, such as a glass capsule.
  final bool border;

  /// Owns the text when given; otherwise the field keeps its own, seeded with [initialValue].
  final TextEditingController? controller;

  /// Whether the field fills the height its parent gives it, for a multi-line field in a fixed box.
  final bool expands;

  /// Placeholder, and caption above the field unless [isDense].
  final String hintText;

  /// Glyph shown before the text.
  final IconData? icon;

  /// Text the field starts with when no [controller] is given.
  final String? initialValue;

  /// Edits the text as it is typed, such as dropping empty lines.
  final List<TextInputFormatter>? inputFormatters;

  /// Drops the caption, for toolbars and list rows.
  final bool isDense;

  /// Which keyboard a touch device shows; null for the platform's default.
  final TextInputType? keyboardType;

  /// Most lines the field grows to before it scrolls: 1 for a single-line field, null for no limit.
  final int? maxLines;

  /// Fewest lines the field shows; null for one.
  final int? minLines;

  /// Called on every edit.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits (Enter).
  final ValueChanged<String>? onFieldSubmitted;

  /// Shown after the text, inside the field's background, such as a picker's buttons.
  final Widget? suffix;

  /// What the keyboard's action key does, such as start a new line.
  final TextInputAction? textInputAction;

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
    final bool isSingleLine = widget.maxLines == 1;
    final Widget field = CupertinoTextField(
      controller: widget.controller ?? _ownController,
      placeholder: widget.hintText.isEmpty ? null : widget.hintText,
      padding: formControlPadding,
      prefix: icon == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: SizeForPadding.normal),
              child: Icon(icon, size: SizeForIcon.medium, color: getColorTheme(context).onSurfaceVariant),
            ),
      decoration: widget.border
          ? BoxDecoration(
              color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
              borderRadius: BorderRadius.all(
                Radius.circular(isSingleLine ? SizeForRadius.capsule : SizeForRadius.card),
              ),
            )
          : null,
      suffix: widget.suffix,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      expands: widget.expands,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onFieldSubmitted,
    );
    if (widget.isDense || widget.hintText.isEmpty) {
      return field;
    }
    return myFormField(title: widget.hintText, child: field);
  }
}
