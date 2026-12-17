import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';

/// The app's one icon-only button, so every icon button looks and behaves alike: an Apple [CupertinoButton] on a
/// Liquid Glass circle, under a [Tooltip] (Cupertino has none). tool/a11y_lint_helper.dart fails on a Material
/// [IconButton] anywhere.
///
/// [tooltip] is required: it is the label screen readers announce. [compact] marks a button inside content (a text
/// field, a list row, a dense footer): it trims the padding and the minimum touch size and is drawn plain, as Apple's
/// apps draw inline icons. Inside a [GlassGroup] it shares the group's glass.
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
    final double padding = compact ? SizeForPadding.small : SizeForPadding.normal;
    final Widget button = _HoverTint(
      color: color,
      hoverColor: hoverColor,
      builder: (Color? tint) => CupertinoButton(
        padding: EdgeInsets.all(padding),
        minimumSize: Size.zero,
        foregroundColor: tint,
        onPressed: onPressed,
        child: Icon(icon, size: size ?? (compact ? SizeForIcon.medium : null), semanticLabel: tooltip),
      ),
    );
    return Tooltip(message: tooltip, child: compact ? button : glassUnlessGrouped(context, button));
  }
}

/// Swaps [color] for [hoverColor] while the pointer is over the child; CupertinoButton has no hover color.
class _HoverTint extends StatefulWidget {
  const _HoverTint({required this.color, required this.hoverColor, required this.builder});

  /// Builds the child with the tint to use now.
  final Widget Function(Color? tint) builder;

  /// Tint at rest; null uses the theme's.
  final Color? color;

  /// Tint under the pointer; null keeps [color].
  final Color? hoverColor;

  @override
  State<_HoverTint> createState() => _HoverTintState();
}

/// Tracks whether the pointer is over a [_HoverTint].
class _HoverTintState extends State<_HoverTint> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final Widget child = widget.builder(_isHovered ? widget.hoverColor ?? widget.color : widget.color);
    if (widget.hoverColor == null) {
      return child;
    }
    return MouseRegion(
      onEnter: (PointerEnterEvent _) => setState(() => _isHovered = true),
      onExit: (PointerExitEvent _) => setState(() => _isHovered = false),
      child: child,
    );
  }
}

/// The app's one copy-to-clipboard button. [onCopy] does the copy, usually through copyToClipboardAndInformUser so
/// the user sees it worked; [tooltip] defaults to "Copy list to clipboard"; [compact] as in [MyIconButton].
Widget buildCopyButton(VoidCallback onCopy, {Key? key, String? tooltip, bool compact = false}) => MyIconButton(
  key: key,
  icon: CupertinoIcons.doc_on_doc,
  tooltip: tooltip ?? AppL10n.tr(AppTranslationKeys.copyListToClipboard),
  onPressed: onCopy,
  compact: compact,
);
