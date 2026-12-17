import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';

/// What a [GroupedRow] controls, which decides what it shows at its ends.
enum _GroupedRowKind {
  /// A row of content or an action: its own leading and trailing widgets.
  plain,

  /// A row flipping a setting: a switch at its end.
  toggle,

  /// A row ticking an item among others: a checkbox at its start.
  checkbox,

  /// A row picking one option of several: a checkmark at its end when picked.
  choice,
}

/// One row of Apple's grouped list, the rows of a [SectionCard] with `separated: true` as in Settings: a [leading]
/// glyph, the [title] over an optional [subtitle], then its [detail] in secondary text (such as a count) and a
/// [trailing] control. Every list of settings, choices or checked items in the app is made of these rows, so they all
/// look alike: [GroupedRow.toggle] ends with a switch, [GroupedRow.checkbox] starts with Apple's checkbox and
/// [GroupedRow.choice] marks the picked option with a checkmark, as Apple's lists do instead of radio buttons.
class GroupedRow extends StatelessWidget {
  /// Creates a row of content, or an action run by [onTap]; [chevron] marks one that opens something else.
  const GroupedRow({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.detail,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.titleAlign = TextAlign.start,
  }) : _kind = _GroupedRowKind.plain,
       _value = false,
       _onChecked = null;

  /// Creates a row flipping a setting that is [value], with a switch at its end; tapping anywhere flips it.
  GroupedRow.toggle({
    super.key,
    required this.title,
    required bool value,
    required ValueChanged<bool> onChanged,
    this.leading,
    this.subtitle,
    this.titleAlign = TextAlign.start,
  }) : _kind = _GroupedRowKind.toggle,
       _value = value,
       detail = null,
       trailing = MySwitch(value: value, onChanged: onChanged),
       onTap = (() => onChanged(!value)),
       chevron = false,
       _onChecked = null;

  /// Creates a row ticking an item, checked when [value], with Apple's checkbox at its start; tapping anywhere
  /// flips it.
  GroupedRow.checkbox({
    super.key,
    required this.title,
    required bool value,
    required ValueChanged<bool> onChanged,
    this.subtitle,
    this.detail,
    this.titleAlign = TextAlign.start,
  }) : _kind = _GroupedRowKind.checkbox,
       _value = value,
       leading = null,
       trailing = null,
       onTap = (() => onChanged(!value)),
       chevron = false,
       _onChecked = onChanged;

  /// Creates a row offering one option among others, with a checkmark at its end when [isSelected]; tapping it
  /// runs [onSelected].
  const GroupedRow.choice({
    super.key,
    required this.title,
    required bool isSelected,
    required VoidCallback onSelected,
    this.subtitle,
    this.detail,
    this.titleAlign = TextAlign.start,
  }) : _kind = _GroupedRowKind.choice,
       _value = isSelected,
       leading = null,
       trailing = null,
       onTap = onSelected,
       chevron = false,
       _onChecked = null;

  /// What the row controls.
  final _GroupedRowKind _kind;

  /// Called with the new state when the checkbox of a [GroupedRow.checkbox] is ticked; null for other rows.
  final ValueChanged<bool>? _onChecked;

  /// Whether the setting is on, the item checked or the option picked; unused by a plain row.
  final bool _value;

  /// Whether a chevron ends the row, as Apple marks a row that opens something else.
  final bool chevron;

  /// Secondary text before [trailing], such as a count.
  final String? detail;

  /// Shown at the start of the row, such as an icon.
  final Widget? leading;

  /// Called when the row is tapped; null for a row that does nothing.
  final VoidCallback? onTap;

  /// Shown below the [title], such as a description.
  final Widget? subtitle;

  /// The row's main text.
  final String title;

  /// How the [title] lines up across the row, such as to the right for amounts.
  final TextAlign titleAlign;

  /// Shown at the end of the row, such as a control.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final String? detail = this.detail;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color accent = colors.primary;
    final ValueChanged<bool>? onChecked = _onChecked;
    final Widget? start = onChecked == null
        ? leading
        : CupertinoCheckbox(
            value: _value,
            activeColor: accent,
            checkColor: colors.onPrimary,
            onChanged: (bool? checked) => onChecked(checked ?? false),
          );
    final Widget? end = switch (_kind) {
      _GroupedRowKind.choice when _value => Icon(CupertinoIcons.checkmark_alt, color: accent),
      _GroupedRowKind.plain when chevron => Icon(
        CupertinoIcons.chevron_forward,
        color: CupertinoColors.tertiaryLabel.resolveFrom(context),
      ),
      _ => trailing,
    };
    final Widget? ends = detail == null
        ? end
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: SizeForPadding.normal,
            children: <Widget>[
              Text(detail, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ?end,
            ],
          );
    final Widget tile = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: start,
      title: Text(title, textAlign: titleAlign),
      subtitle: subtitle,
      trailing: ends,
      onTap: onTap,
    );
    return switch (_kind) {
      _GroupedRowKind.choice => MergeSemantics(
        child: Semantics(selected: _value, inMutuallyExclusiveGroup: true, child: tile),
      ),
      _GroupedRowKind.checkbox => MergeSemantics(child: tile),
      _ => tile,
    };
  }
}
