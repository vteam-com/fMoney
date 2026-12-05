import 'package:material_ui/material_ui.dart';

/// The app's one dropdown: an outlined field showing the chosen item, opening the app's popup menu.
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
    super.key,
  });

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
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) => PopupMenuButton<T>(
        tooltip: label ?? chosen ?? hint,
        initialValue: value,
        position: PopupMenuPosition.under,
        // The menu is at least as wide as the field.
        constraints: constraints.hasBoundedWidth ? BoxConstraints(minWidth: constraints.maxWidth) : null,
        onSelected: onChanged,
        itemBuilder: (BuildContext _) => <PopupMenuEntry<T>>[
          for (final MapEntry<T, String> item in items.entries)
            PopupMenuItem<T>(value: item.key, child: Text(item.value)),
        ],
        child: _sizedToContent(
          !constraints.hasBoundedWidth,
          InputDecorator(
            isEmpty: chosen == null,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: chosen == null ? null : Text(chosen, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    );
  }

  /// Returns [field] as wide as its content when [unbounded] (a field cannot fill an endless width, as in a Row).
  Widget _sizedToContent(bool unbounded, Widget field) => unbounded ? IntrinsicWidth(child: field) : field;
}
