import 'dart:math';

import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';

const double _inactiveOpacity = 0.3;
const double _activeOpacity = 1;
const double _bannerRotationDegrees = -5;
const double _degreesToRadians = pi / 180;

/// A stateless widget for my banner.
class MyBanner extends StatelessWidget {
  const MyBanner({required this.child, required this.on, super.key});

  final Widget child;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Opacity(
          opacity: on ? _inactiveOpacity : _activeOpacity,
          child: child,
        ),
        if (on)
          Transform.rotate(
            angle: _bannerRotationDegrees * _degreesToRadians, // Convert degrees to radians
            child: Container(
              color: getColorTheme(context).surfaceContainerHighest,
              child: Text(
                AppL10n.tr(AppTranslationKeys.skippingDuplicate),
                style: TextStyle(color: getColorTheme(context).onSurface, fontSize: SizeForText.tiny),
              ),
            ),
          ),
      ],
    );
  }
}
