import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/keyboard_shortcut_helper.dart';
import 'package:money/helpers/misc_helpers.dart';

/// An app-level command, the same wherever it is offered: the toolbar's file and settings menus, the macOS menu bar
/// and its keyboard shortcut.
class AppCommand {
  /// Creates a command captioned by [labelKey] that [run]s.
  const AppCommand({
    required this.labelKey,
    required this.run,
    this.captionBuilder,
    this.icon,
    this.shortcutKey,
    this.isMenuBarShortcutOnly = false,
    this.needsOpenFile = false,
    this.isDesktopOnly = false,
    this.key,
  });

  /// The `AppTranslationKeys` of the command's caption.
  final String labelKey;

  /// Builds the caption instead of [labelKey] when it depends on the platform or the open file (Save or Download).
  final String Function()? captionBuilder;

  /// The icon shown beside the caption in the toolbar's menus.
  final IconData? icon;

  /// The key that runs the command with Ctrl or Cmd; the macOS menu bar shows it with Cmd.
  final LogicalKeyboardKey? shortcutKey;

  /// Whether only the macOS menu bar binds [shortcutKey], so the app binds no Ctrl/Cmd shortcut for it.
  final bool isMenuBarShortcutOnly;

  /// Whether the macOS menu bar disables the command while no file is open.
  final bool needsOpenFile;

  /// Whether the command is offered only on desktop platforms, not on mobile or in a browser.
  final bool isDesktopOnly;

  /// The key of the command's toolbar menu item, so tests can find it.
  final Key? key;

  /// Runs the command.
  final void Function() run;

  /// The command's caption, in the app's language.
  String get label => captionBuilder?.call() ?? AppL10n.tr(labelKey);

  /// Whether the command is offered on this platform.
  bool get isAvailable => !isDesktopOnly || isPlatformDesktop();

  /// Whether the app binds the Ctrl/Cmd shortcut of the command, wherever the focus is.
  bool get hasAppShortcut => shortcutKey != null && !isMenuBarShortcutOnly;

  /// The Cmd shortcut the macOS menu bar shows and binds, or null when the command has none.
  SingleActivator? get menuBarShortcut {
    final LogicalKeyboardKey? key = shortcutKey;
    return key == null ? null : SingleActivator(key, meta: true);
  }

  /// How the app's shortcut of the command reads on this platform, such as "Ctrl+N" or "⌘N"; empty when it has none.
  String get shortcutCaption => hasAppShortcut ? ctrlOrCmdShortcutCaption(shortcutKey!) : '';
}
