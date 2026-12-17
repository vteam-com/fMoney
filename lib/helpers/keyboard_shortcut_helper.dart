import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Apple platforms show the Command key as this symbol.
const String _appleCommandSymbol = '⌘';

/// Apple platforms show the Shift key as this symbol.
const String _appleShiftSymbol = '⇧';

/// Other platforms prefix shortcuts with this.
const String _controlPrefix = 'Ctrl+';

/// Other platforms show Shift with this.
const String _shiftPrefix = 'Shift+';

/// Nothing, for a shortcut without Shift.
const String _noModifier = '';

/// The two activators of the Ctrl/Cmd + [key] shortcut, with Shift when [shift]: one with Ctrl, one with Cmd, so it
/// works with either on every platform.
List<SingleActivator> ctrlOrCmdActivators(LogicalKeyboardKey key, {bool shift = false}) => <SingleActivator>[
  SingleActivator(key, control: true, shift: shift),
  SingleActivator(key, meta: true, shift: shift),
];

/// Returns how the Ctrl/Cmd + [key] shortcut, with Shift when [shift], reads on this platform, such as "⇧⌘C" on
/// Apple platforms or "Ctrl+Shift+C" elsewhere.
String ctrlOrCmdShortcutCaption(LogicalKeyboardKey key, {bool shift = false}) {
  final bool isApple = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
  if (isApple) {
    return '${shift ? _appleShiftSymbol : _noModifier}$_appleCommandSymbol${key.keyLabel}';
  }
  return '$_controlPrefix${shift ? _shiftPrefix : _noModifier}${key.keyLabel}';
}
