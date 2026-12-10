import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

export 'package:material_ui/material_ui.dart';

const double _iconOpacity = 0.5;

/// The app's one text button for actions, in dialogs and on screens alike: an Apple tinted button by default, filled
/// when [isPrimary] marks the main action, borderless when [isPlain] marks an inline link such as "Read more". Only this file builds a button of this kind; tool/a11y_lint_helper.dart
/// fails on a Material [OutlinedButton], [FilledButton] or [ElevatedButton] anywhere else.
class MyButton extends StatelessWidget {
  const MyButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDestructive = false,
    this.isPlain = false,
  }) : assert(!(isPrimary && isPlain));

  final IconData? icon;

  /// Whether this button deletes or discards something, drawn in red like Apple's destructive actions.
  final bool isDestructive;

  /// Whether this button is an inline link, drawn as tinted text without a background, like Apple's plain buttons.
  final bool isPlain;

  /// Whether this button is the main action, drawn filled to stand out.
  final bool isPrimary;

  /// Called on tap; null disables the button.
  final VoidCallback? onPressed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final Widget child = icon == null
        ? Text(text)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Opacity(opacity: _iconOpacity, child: Icon(icon)),
              gapMedium(),
              Flexible(child: Text(text)),
            ],
          );
    final Color? destructiveColor = isDestructive
        ? CupertinoDynamicColor.resolve(CupertinoColors.destructiveRed, context)
        : null;
    if (isPlain) {
      return CupertinoButton(
        sizeStyle: CupertinoButtonSize.small,
        foregroundColor: destructiveColor,
        onPressed: onPressed,
        child: child,
      );
    }
    return isPrimary
        ? CupertinoButton.filled(
            sizeStyle: CupertinoButtonSize.medium,
            color: destructiveColor,
            onPressed: onPressed,
            child: child,
          )
        : CupertinoButton.tinted(
            sizeStyle: CupertinoButtonSize.medium,
            foregroundColor: destructiveColor,
            onPressed: onPressed,
            child: child,
          );
  }
}
