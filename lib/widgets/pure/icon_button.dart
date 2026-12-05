import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's one icon-only button, so every icon button looks and behaves alike. Only this file builds a Material
/// [IconButton]; tool/a11y_lint_helper.dart fails on any other.
///
/// [tooltip] is required: it is the label screen readers announce. [compact] trims the padding and the minimum
/// touch size, for buttons inside a list row or a dense footer.
class MyIconButton extends StatelessWidget {
  const MyIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.hoverColor,
    this.size,
    this.compact = false,
  });

  /// Color of the icon; null uses the theme's.
  final Color? color;

  /// Trims padding and minimum size, for rows and dense footers.
  final bool compact;

  /// Color of the icon while the pointer is over it; null keeps [color].
  final Color? hoverColor;

  /// The glyph shown.
  final IconData icon;

  /// Called on tap; null disables the button.
  final VoidCallback? onPressed;

  /// Icon size; null uses the theme's, or [SizeForIcon.medium] when [compact].
  final double? size;

  /// Label shown on hover and announced by screen readers.
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final Color? hover = hoverColor;
    return IconButton(
      icon: Icon(icon),
      iconSize: size ?? (compact ? SizeForIcon.medium : null),
      color: color,
      padding: compact ? const EdgeInsets.all(SizeForPadding.small) : null,
      constraints: compact ? const BoxConstraints() : null,
      style: ButtonStyle(
        tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
        foregroundColor: hover == null
            ? null
            : WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) => states.contains(WidgetState.hovered) ? hover : color,
              ),
      ),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}

/// The app's one copy-to-clipboard button. [onCopy] does the copy, usually through copyToClipboardAndInformUser so
/// the user sees it worked; [tooltip] defaults to "Copy list to clipboard"; [compact] as in [MyIconButton].
Widget buildCopyButton(VoidCallback onCopy, {Key? key, String? tooltip, bool compact = false}) => MyIconButton(
  key: key,
  icon: Icons.copy_all,
  tooltip: tooltip ?? AppL10n.tr(AppTranslationKeys.copyListToClipboard),
  onPressed: onCopy,
  compact: compact,
);
