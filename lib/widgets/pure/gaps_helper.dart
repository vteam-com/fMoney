// ignore: fcheck_dead_code
// gapNano completes the SizeForPadding scale beside the used gaps; covered by gaps_helper_test.
import 'package:flutter/widgets.dart';
import 'package:money/helpers/constants_helper.dart';

/// The app's spacers, one per [SizeForPadding] step and named after it: `gapNormal()` is `SizeForPadding.normal`.
///
/// Each is a square, so the same gap works between the children of a [Row] or of a [Column].

/// Returns a square spacer of [size].
Widget _gap(double size) => SizedBox(width: size, height: size);

/// Returns a [SizeForPadding.nano] spacer.
Widget gapNano() => _gap(SizeForPadding.nano);

/// Returns a [SizeForPadding.small] spacer.
Widget gapSmall() => _gap(SizeForPadding.small);

/// Returns a [SizeForPadding.medium] spacer.
Widget gapMedium() => _gap(SizeForPadding.medium);

/// Returns a [SizeForPadding.normal] spacer.
Widget gapNormal() => _gap(SizeForPadding.normal);

/// Returns a [SizeForPadding.large] spacer.
Widget gapLarge() => _gap(SizeForPadding.large);

/// Returns a [SizeForPadding.huge] spacer.
Widget gapHuge() => _gap(SizeForPadding.huge);

/// Returns a [SizeForPadding.massive] spacer.
Widget gapMassive() => _gap(SizeForPadding.massive);

/// Returns a [SizeForPadding.giant] spacer.
Widget gapGiant() => _gap(SizeForPadding.giant);
