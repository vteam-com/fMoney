import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's one dropdown: an Apple-style pop-up button showing the chosen item, opening the app's popup menu.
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
    super.key,
  });

  /// Whether the field fills the available width (in a form) instead of fitting its content (in a toolbar).
  ///
  /// The field never measures its parent (no LayoutBuilder), so it also works inside IntrinsicWidth and Rows.
  final bool expand;

  /// Text shown while no item is chosen.
  final String? hint;

  /// The choices: each value with the text shown for it, in menu order.
  final Map<T, String> items;

  /// Caption above the field, also the button's tooltip.
  final String? label;

  /// Called with the value the user picks.
  final ValueChanged<T> onChanged;

  /// The chosen item, or `null` to show [hint].
  final T? value;
  @override
  Widget build(BuildContext context) {
    final String? chosen = items[value];
    final Widget field = InputDecorator(
      isEmpty: chosen == null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        border: InputBorder.none,
        suffixIcon: const Icon(CupertinoIcons.chevron_up_chevron_down, size: SizeForIcon.small),
      ),
      child: chosen == null ? null : Text(chosen, overflow: TextOverflow.ellipsis),
    );
    return PopupMenuButton<T>(
      tooltip: label ?? chosen ?? hint,
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (BuildContext _) => <PopupMenuEntry<T>>[
        for (final MapEntry<T, String> item in items.entries)
          PopupMenuItem<T>(value: item.key, child: Text(item.value)),
      ],
      // A text field needs a bounded width: fill it, or take the content's own (which an unbounded Row allows).
      child: expand ? SizedBox(width: double.infinity, child: field) : IntrinsicWidth(child: field),
    );
  }
}
