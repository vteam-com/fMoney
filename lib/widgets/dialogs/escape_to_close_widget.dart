import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Closes the dialog holding [child] when Escape is pressed, as its Close or Cancel button would.
///
/// Flutter closes a dialog on Escape only when a tap outside also closes it; the app's dialogs ignore taps outside,
/// so typed input is not lost by a stray click, and get Escape here instead. It listens to the keyboard directly,
/// so it works whatever has focus, and acts only while its dialog is the top route (an open dropdown handles
/// its own Escape). A dialog that must stay open blocks it with `PopScope(canPop: false)`.
class EscapeToClose extends StatefulWidget {
  /// Wraps [child], the content of a dialog route.
  const EscapeToClose({required this.child, super.key});

  /// The dialog.
  final Widget child;

  @override
  State<EscapeToClose> createState() => _EscapeToCloseState();
}

/// Registers the keyboard handler for as long as the dialog is shown.
class _EscapeToCloseState extends State<EscapeToClose> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;

  /// Closes the dialog on an Escape press while it is the top route; returns whether the key was handled.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) {
      return false;
    }
    Navigator.of(context).maybePop();
    return true;
  }
}
