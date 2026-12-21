import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/pop_up_button_face_widget.dart';

/// Widest the menu grows to fit its items, as an Apple menu does, rather than Material's 280 that wraps them.
const double _menuMaxWidth = 600;

/// The app's one dropdown: an Apple pop-up button ([PopUpButtonFace]) showing the chosen item, opening the app's popup menu with a
/// checkmark on the chosen item.
///
/// Flutter's [DropdownButton] paints its menu in the page color with no border, so in dark mode it blends into the
/// page; this menu is a [PopupMenuButton], which has the theme's floating-surface border and closes on Escape like
/// every other popup.
class MyDropdown<T> extends StatelessWidget {
  /// Creates a dropdown offering [items] (value to label, in menu order), showing [value].
  const MyDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.hint,
    this.expand = false,
    this.itemDetails,
    this.itemCaptions,
    this.tooltip,
    this.child,
    super.key,
  });

  /// The button shown in place of the pop-up button face, such as a window's title; the face when null.
  final Widget? child;

  /// Whether the field fills the available width (in a form) instead of fitting its content (in a toolbar).
  ///
  /// The field never measures its parent (no LayoutBuilder), so it also works inside IntrinsicWidth and Rows.
  final bool expand;

  /// Text shown while no item is chosen.
  final String? hint;

  /// Small dimmed text shown above an item's text in its menu row, such as the folder of a file; none for items
  /// missing here.
  final Map<T, String>? itemCaptions;

  /// Secondary text shown dimmed at the end of an item's menu row, such as its size; none for items missing here.
  final Map<T, String>? itemDetails;

  /// The choices: each value with the text shown for it, in menu order.
  final Map<T, String> items;

  /// Caption above the field, also the button's tooltip.
  final String? label;

  /// Called with the value the user picks.
  final ValueChanged<T> onChanged;

  /// The button's tooltip, in place of [label] or the chosen item's text.
  final String? tooltip;

  /// The chosen item, or `null` to show [hint].
  final T? value;
  @override
  Widget build(BuildContext context) {
    final String? chosen = items[value];
    return PopupMenuButton<T>(
      tooltip: tooltip ?? label ?? chosen ?? hint,
      initialValue: value,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(maxWidth: _menuMaxWidth),
      onSelected: onChanged,
      itemBuilder: (BuildContext _) => <PopupMenuEntry<T>>[
        for (final MapEntry<T, String> item in items.entries)
          PopupMenuItem<T>(value: item.key, child: _buildMenuRow(context, item.key, item.value)),
      ],
      child: child ?? PopUpButtonFace(text: chosen, label: label, hint: hint, expand: expand),
    );
  }

  /// Builds the text of the item [itemValue] on one line, under its small dimmed caption if any.
  Widget _buildItemText(BuildContext context, T itemValue, String text) {
    final Widget itemText = Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
    final String? caption = itemCaptions?[itemValue];
    if (caption == null) {
      return itemText;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _secondaryStyle(context).copyWith(fontSize: SizeForText.tiny),
        ),
        itemText,
      ],
    );
  }

  /// Builds the menu row of the item [itemValue] shown as [text]: a checkmark when it is the chosen one, the text,
  /// then its dimmed detail if any.
  Widget _buildMenuRow(BuildContext context, T itemValue, String text) {
    final String? detail = itemDetails?[itemValue];
    return Row(
      spacing: SizeForPadding.normal,
      children: <Widget>[
        SizedBox(
          width: SizeForIcon.small,
          child: itemValue == value ? const Icon(CupertinoIcons.checkmark, size: SizeForIcon.small) : null,
        ),
        // one line per item, as in an Apple menu: a name too long for the widest menu is cut short
        Expanded(child: _buildItemText(context, itemValue, text)),
        if (detail != null) Text(detail, maxLines: 1, style: _secondaryStyle(context)),
      ],
    );
  }

  /// The dimmed style of an item's caption and detail.
  static TextStyle _secondaryStyle(BuildContext context) =>
      TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant);
}
