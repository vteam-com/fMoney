import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

export 'package:material_ui/material_ui.dart';

const double _iconOpacity = 0.5;

/// Opacity of a disabled primary button's accent glass.
const double _disabledPrimaryTintAlpha = 0.12;

/// The app's one text button for actions, in dialogs and on screens alike: a Liquid Glass capsule by default,
/// accent-tinted glass when [isPrimary] marks the main action, borderless when [isPlain] marks an inline link such as
/// "Read more". Inside a [GlassGroup] it shares the group's glass: bare like the group's icon buttons, or an
/// accent-tinted capsule (the same tint and caption color as on its own glass) when primary.
/// A toggle or a choice among several sets [isSelected]: on, it takes the [selectedItemColors], as the segmented control
/// and the navigation do, so every selection in the app looks alike and none passes for the main action.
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

  /// Whether this button is the main action, tinted with the accent to stand out.
  final bool isPrimary;

  /// Whether this toggle or choice is on, or null when the button is neither: on, it is a flat capsule in the
  /// [selectedItemColors]; off, the same button bare, so toggling never changes its size; screen readers hear it as selected
  /// or not.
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
    // A toggle keeps its size: on, the selection's capsule; off, the same button bare.
    return Semantics(
      selected: isSelected,
      child: _buildButton(context, primary: false, plain: false, selected: isSelected),
    );
  }

  /// Builds the button: the main action when [primary], an inline link when [plain], a toggle that is on or off when
  /// [selected] is set.
  Widget _buildButton(BuildContext context, {required bool primary, required bool plain, bool? selected}) {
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
    final bool isGrouped = GlassGroup.isIn(context);
    if (primary) {
      // Apple's prominent glass: the main action is tinted with the accent, on its own glass or on its group's
      final Color accent = destructiveColor ?? CupertinoTheme.of(context).primaryColor;
      final Color tint = accent.withValues(alpha: onPressed == null ? _disabledPrimaryTintAlpha : accentGlassTintAlpha);
      final Widget button = CupertinoButton(
        sizeStyle: size,
        // the label color (black or white) reads on the light tint, where the accent's contrasting color does not;
        // disabled, the button dims its caption itself, as it does the other buttons'
        foregroundColor: onPressed == null ? null : CupertinoDynamicColor.resolve(CupertinoColors.label, context),
        onPressed: onPressed,
        child: child,
      );
      if (isGrouped) {
        return DecoratedBox(
          decoration: ShapeDecoration(shape: const StadiumBorder(), color: tint),
          child: button,
        );
      }
      return LiquidGlass(radius: SizeForRadius.capsule, tint: tint, child: button);
    }
    final bool isOn = selected ?? false;
    final ({Color background, Color foreground}) selection = selectedItemColors(context);
    final Widget button = CupertinoButton(
      sizeStyle: size,
      // disabled, the button dims its caption itself
      foregroundColor: isOn && onPressed != null ? selection.foreground : destructiveColor,
      onPressed: onPressed,
      child: child,
    );
    if (isOn) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: onPressed == null
              ? selection.background.withValues(alpha: _disabledPrimaryTintAlpha)
              : selection.background,
        ),
        child: button,
      );
    }
    // In a toolbar group, which is the glass, it sits bare like the group's icon buttons, as Apple's toolbar items do.
    if (isGrouped || selected != null) {
      return button;
    }
    return LiquidGlass(radius: SizeForRadius.capsule, child: button);
  }
}
