import 'package:flutter/widgets.dart';
import 'package:money/helpers/constants_helper.dart';

const double _gapHuge = 55;

/// Returns a SizedBox square of the given [size].
Widget gap(double size) {
  return SizedBox(width: size, height: size);
}

/// Returns a small gap widget.
Widget gapSmall() {
  return gap(SizeForPadding.medium);
}

/// Returns a medium gap widget.
Widget gapMedium() {
  return gap(SizeForPadding.normal);
}

/// Returns a large gap widget.
Widget gapLarge() {
  return gap(SizeForPadding.huge);
}

/// Returns a huge gap widget.
Widget gapHuge() {
  return gap(_gapHuge);
}
