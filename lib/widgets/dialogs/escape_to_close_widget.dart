import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Closes the dialog holding [child] when Escape is pressed, as its Close or Cancel button would.
///
/// Flutter closes a dialog on Escape only when a tap outside also closes it; the app's dialogs ignore taps outside,
/// so typed input is not lost by a stray click, and get Escape here instead. It listens to the keyboard directly,
/// so it works whatever has focus, and acts only while its dialog is the top route (an open dropdown handles
/// its own Escape). A dialog that must stay open blocks it with `PopScope(canPop: false)`.
///
/// Return runs [onReturn], the dialog's default button, as in Apple's apps; it is left to the field when a text field has
/// focus, so typing never confirms a dialog.
class EscapeToClose extends StatefulWidget {
  /// Wraps [child], the content of a dialog route; Return runs [onReturn] when given.
  const EscapeToClose({required this.child, this.onReturn, super.key});

  /// The dialog.
  final Widget child;

  /// The dialog's default action, run when Return is pressed; null leaves Return alone.
  final VoidCallback? onReturn;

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

  /// Whether a text field has the keyboard focus, so Return belongs to it.
  static bool _isTextFieldFocused() {
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    return focused != null &&
        (focused.widget is EditableText || focused.findAncestorWidgetOfExactType<EditableText>() != null);
  }

  /// Closes the dialog on Escape, or runs [EscapeToClose.onReturn] on Return, while it is the top route;
  /// returns whether the key was handled.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return false;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    final bool isEscape = key == LogicalKeyboardKey.escape;
    final bool isReturn = key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;
    if (!isEscape && !isReturn) {
      return false;
    }
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) {
      return false;
    }
    if (isEscape) {
      Navigator.of(context).maybePop();
      return true;
    }
    final VoidCallback? onReturn = widget.onReturn;
    if (onReturn == null || _isTextFieldFocused()) {
      return false;
    }
    onReturn();
    return true;
  }
}
