import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Width kept for the chevron at the end of the field.
const double _chevronRoom = 28;

/// The app's one dropdown: an Apple pop-up button on Liquid Glass showing the chosen item, opening the app's popup menu with a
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
    super.key,
  });

  /// Whether the field fills the available width (in a form) instead of fitting its content (in a toolbar).
  ///
  /// The field never measures its parent (no LayoutBuilder), so it also works inside IntrinsicWidth and Rows.
  final bool expand;

  /// Text shown while no item is chosen.
  final String? hint;

  /// Secondary text shown dimmed at the end of an item's menu row, such as its size; none for items missing here.
  final Map<T, String>? itemDetails;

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
      child: chosen == null ? null : Text(chosen, overflow: TextOverflow.ellipsis),
    );
    return PopupMenuButton<T>(
      tooltip: label ?? chosen ?? hint,
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (BuildContext _) => <PopupMenuEntry<T>>[
        for (final MapEntry<T, String> item in items.entries)
          PopupMenuItem<T>(value: item.key, child: _buildMenuRow(context, item.key, item.value)),
      ],
      // A text field needs a bounded width: fill it, or take the content's own (which an unbounded Row allows).
      child: LiquidGlass(
        // A capsule, as Apple's pop-up buttons; a floating label needs the field's squarer corners.
        radius: label == null ? liquidGlassCapsuleRadius : SizeForRadius.normal,
        child: expand ? SizedBox(width: double.infinity, child: field) : IntrinsicWidth(child: field),
      ),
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
        Expanded(child: Text(text)),
        if (detail != null) Text(detail, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
