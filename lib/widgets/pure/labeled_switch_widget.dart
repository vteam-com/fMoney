import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_switch_widget.dart';

/// The app's one on/off option with its text: the [label], then an Apple switch at the end, as in Apple's settings.
///
/// Tapping the label flips the switch too, and screen readers announce both as one control.
class LabeledSwitch extends StatelessWidget {
  /// Creates a switch showing [value], captioned [label], that reports a flip to [onChanged].
  const LabeledSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    this.expand = false,
    super.key,
  });

  /// Whether the label fills the free width, pushing the switch to the far end; otherwise both hug their content.
  final bool expand;

  /// The text describing what the switch turns on.
  final String label;

  /// Called with the new value when the user flips the switch or taps its label.
  final ValueChanged<bool> onChanged;

  /// Whether the option is on.
  final bool value;

  @override
  Widget build(BuildContext context) {
    final Widget text = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Text(label),
    );
    return MergeSemantics(
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: <Widget>[
          if (expand) Expanded(child: text) else Flexible(child: text),
          gapMedium(),
          MySwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
