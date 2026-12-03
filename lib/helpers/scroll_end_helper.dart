import 'package:flutter/widgets.dart';

/// Jumps [controller] to the end of its list after the next frame, for example to show the latest message
/// of a restored conversation.
///
/// A lazily built list with items of varying height only estimates its end until those items are laid out,
/// so this jumps again each frame until the end stops moving.
void jumpToScrollEnd(ScrollController controller, [double? previousEnd]) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!controller.hasClients) {
      return;
    }
    final double end = controller.position.maxScrollExtent;
    if (end == previousEnd) {
      return;
    }
    controller.jumpTo(end);
    jumpToScrollEnd(controller, end);
  });
}
