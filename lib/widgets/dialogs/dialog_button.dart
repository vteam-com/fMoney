import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

export 'package:material_ui/material_ui.dart';

const double _iconOpacity = 0.5;

/// A dialog action button: outlined by default, filled when [isPrimary] marks the dialog's main action.
class DialogActionButton extends StatelessWidget {
  const DialogActionButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
  });

  final IconData? icon;

  /// Whether this button is the dialog's main action, drawn filled to stand out.
  final bool isPrimary;
  final VoidCallback onPressed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final Widget child = icon == null
        ? Text(text)
        : IntrinsicWidth(
            child: Row(
              children: <Widget>[
                Opacity(opacity: _iconOpacity, child: Icon(icon)),
                gapSmall(),
                Text(text),
              ],
            ),
          );
    return isPrimary
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);
  }
}
