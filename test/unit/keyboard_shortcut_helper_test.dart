import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/keyboard_shortcut_helper.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('ctrlOrCmdActivators binds the key with Ctrl and with Cmd', () {
    final List<SingleActivator> activators = ctrlOrCmdActivators(LogicalKeyboardKey.keyC, shift: true);

    expect(activators.map((SingleActivator a) => (a.trigger, a.control, a.meta, a.shift)), <Object>[
      (LogicalKeyboardKey.keyC, true, false, true),
      (LogicalKeyboardKey.keyC, false, true, true),
    ]);
  });

  test('ctrlOrCmdShortcutCaption writes the shortcut as Apple platforms do', () {
    for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.macOS, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(ctrlOrCmdShortcutCaption(LogicalKeyboardKey.keyN), '⌘N');
      expect(ctrlOrCmdShortcutCaption(LogicalKeyboardKey.keyC, shift: true), '⇧⌘C');
    }
  });

  test('ctrlOrCmdShortcutCaption writes the shortcut with Ctrl elsewhere', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(ctrlOrCmdShortcutCaption(LogicalKeyboardKey.equal), 'Ctrl+=');
    expect(ctrlOrCmdShortcutCaption(LogicalKeyboardKey.keyC, shift: true), 'Ctrl+Shift+C');
  });
}
