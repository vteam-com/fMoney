import 'package:flutter/widgets.dart';
import 'package:money/helpers/constants_helper.dart';

/// Screen-width classes of the window, for app-level layout (navigation, dialogs); a widget inside a panel
/// decides from the room it gets ([LayoutBuilder] constraints) instead.
extension ScreenWidthExtension on BuildContext {
  /// True if the screen width is small or less.
  bool get isWidthSmall => MediaQuery.of(this).size.width <= Constants.screenWidthSmall;

  /// True if the screen width is large (greater than medium).
  bool get isWidthLarge => MediaQuery.of(this).size.width > Constants.screenWidthMedium;
}
