import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

const double _defaultTextScale = 1.0;
const int _percentScale = 100;

/// ( - )  100% ( + )
class ZoomIncreaseDecrease extends StatefulWidget {
  const ZoomIncreaseDecrease({
    super.key,
    required this.title,
    required this.onDecrease,
    required this.onIncrease,
  });

  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final String title;

  @override
  State<ZoomIncreaseDecrease> createState() => _ZoomIncreaseDecreaseState();
}

class _ZoomIncreaseDecreaseState extends State<ZoomIncreaseDecrease> {
  late final PreferenceController preferenceController;
  String zoomValueAsText = '';

  @override
  void initState() {
    super.initState();
    preferenceController = AppScope.instance.preferenceController;
    updateZoomTextFromValue();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(widget.title),
        MyIconButton(
          key: Constants.keyZoomDecrease,
          tooltip: AppL10n.tr(AppTranslationKeys.shortcutZoomDecrease),
          icon: Icons.text_decrease,
          onPressed: () {
            setState(() {
              widget.onDecrease();
              updateZoomTextFromValue();
            });
          },
        ),
        Tooltip(
          key: Constants.keyZoomNormal,
          message: AppL10n.tr(AppTranslationKeys.shortcutZoomReset),
          child: TextButton(
            onPressed: () {
              setState(() {
                ThemeController.to.setFontScaleTo(_defaultTextScale);
                updateZoomTextFromValue();
              });
            },
            child: Text(zoomValueAsText),
          ),
        ),
        MyIconButton(
          key: Constants.keyZoomIncrease,
          tooltip: AppL10n.tr(AppTranslationKeys.shortcutZoomIncrease),
          icon: Icons.text_increase,
          onPressed: () {
            setState(() {
              widget.onIncrease();
              updateZoomTextFromValue();
            });
          },
        ),
      ],
    );
  }

  /// Updates [zoomValueAsText] based on the current preference text scale.
  void updateZoomTextFromValue() {
    zoomValueAsText = '${(preferenceController.textScale * _percentScale).toInt()}%';
  }
}
