import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

export 'package:material_ui/material_ui.dart';

const double _iconOpacity = 0.5;

/// Opacity of a primary button's accent glass: light enough for the glass's sheen and rim to show, and for its
/// label-colored caption to reach 4.5:1 over the shell with every theme color (test/widgets/my_button_widget_test).
const double _primaryTintAlpha = 0.3;

/// Opacity of a disabled primary button's accent glass.
const double _disabledPrimaryTintAlpha = 0.12;

/// The app's one text button for actions, in dialogs and on screens alike: a Liquid Glass capsule by default,
/// accent-tinted glass when [isPrimary] marks the main action, borderless when [isPlain] marks an inline link such as
/// "Read more". Inside a [GlassGroup] it shares the group's glass: a tinted capsule, accent-filled when primary.
/// A toggle or a choice among several sets [isSelected], so every selection in the app looks alike.
/// Only this file builds a button of this kind; tool/a11y_lint_helper.dart fails on a Material [OutlinedButton],
/// [FilledButton] or [ElevatedButton] anywhere else.
class MyButton extends StatelessWidget {
  const MyButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDestructive = false,
    this.isPlain = false,
    this.isSmall = false,
    this.content,
    this.isSelected,
  }) : assert(!(isPrimary && isPlain)),
       assert(isSelected == null || (!isPrimary && !isPlain));

  /// Shown in place of [text] and [icon], for a caption richer than text (counters in colors); [text] still names
  /// the button for screen readers.
  final Widget? content;

  final IconData? icon;

  /// Whether this button deletes or discards something, drawn in red like Apple's destructive actions.
  final bool isDestructive;

  /// Whether this button is an inline link, drawn as tinted text without a background, like Apple's plain buttons.
  final bool isPlain;

  /// Whether this button is the main action, drawn filled to stand out.
  final bool isPrimary;

  /// Whether this toggle or choice is on, or null when the button is neither: on, it is drawn as [isPrimary] (the
  /// accent); off, as [isPlain]; screen readers hear it as selected or not.
  final bool? isSelected;

  /// Whether this button is smaller, to sit on a line of text such as the toolbar's title.
  final bool isSmall;

  /// Called on tap; null disables the button.
  final VoidCallback? onPressed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final bool? isSelected = this.isSelected;
    if (isSelected == null) {
      return _buildButton(context, primary: isPrimary, plain: isPlain);
    }
    return Semantics(
      selected: isSelected,
      child: _buildButton(context, primary: isSelected, plain: !isSelected),
    );
  }

  /// Builds the button, drawn as the main action when [primary] or as an inline link when [plain].
  Widget _buildButton(BuildContext context, {required bool primary, required bool plain}) {
    final Widget? content = this.content;
    final CupertinoButtonSize size = isSmall ? CupertinoButtonSize.small : CupertinoButtonSize.medium;
    final Widget child = content != null
        ? Semantics(label: text, excludeSemantics: true, child: content)
        : icon == null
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
    if (plain) {
      return CupertinoButton(
        sizeStyle: CupertinoButtonSize.small,
        foregroundColor: destructiveColor,
        onPressed: onPressed,
        child: child,
      );
    }
    const BorderRadius capsule = BorderRadius.all(Radius.circular(liquidGlassCapsuleRadius));
    final bool isGrouped = GlassGroup.isIn(context);
    if (primary && !isGrouped) {
      // Apple's prominent glass: the main action is glass tinted with the accent, like the other buttons' glass
      final Color accent = destructiveColor ?? CupertinoTheme.of(context).primaryColor;
      return LiquidGlass(
        radius: liquidGlassCapsuleRadius,
        tint: accent.withValues(alpha: onPressed == null ? _disabledPrimaryTintAlpha : _primaryTintAlpha),
        child: CupertinoButton(
          sizeStyle: size,
          // the label color (black or white) reads on the light tint, where the accent's contrasting color does not;
          // disabled, the button dims its caption itself, as it does the other buttons'
          foregroundColor: onPressed == null ? null : CupertinoDynamicColor.resolve(CupertinoColors.label, context),
          onPressed: onPressed,
          child: child,
        ),
      );
    }
    if (primary) {
      return CupertinoButton.filled(
        sizeStyle: size,
        color: destructiveColor,
        borderRadius: capsule,
        onPressed: onPressed,
        child: child,
      );
    }
    // In a toolbar group, which is the glass: a tinted capsule, as Apple's toolbar buttons share their group's glass.
    if (isGrouped) {
      return CupertinoButton.tinted(
        sizeStyle: size,
        foregroundColor: destructiveColor,
        borderRadius: capsule,
        onPressed: onPressed,
        child: child,
      );
    }
    return LiquidGlass(
      radius: liquidGlassCapsuleRadius,
      child: CupertinoButton(
        sizeStyle: size,
        foregroundColor: destructiveColor,
        onPressed: onPressed,
        child: child,
      ),
    );
  }
}
