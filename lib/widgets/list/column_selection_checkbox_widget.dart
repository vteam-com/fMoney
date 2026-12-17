import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';

/// The multi-selection check box at the start of a list's header, rows and footer, in Apple's style; without
/// [onChanged] it only keeps the room, unseen, so the footer lines up with the rows.
class ColumnSelectionCheckbox extends StatelessWidget {
  /// Creates a check box showing [value] that reports each change to [onChanged].
  const ColumnSelectionCheckbox({super.key, this.value = false, this.onChanged});

  /// Receives the new value when tapped; null for an unseen spacer.
  final ValueChanged<bool>? onChanged;

  /// Whether the box is checked.
  final bool value;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<bool>? changed = onChanged;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
      child: Visibility(
        visible: changed != null,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: CupertinoCheckbox(
          value: value,
          onChanged: changed == null ? null : (bool? selected) => changed(selected == true),
        ),
      ),
    );
  }
}
