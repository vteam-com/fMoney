import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Shows [categoryNames] as one-tap suggestion chips; [onSelected] receives the tapped name.
Widget categorySuggestions({
  required List<String> categoryNames,
  required void Function(String) onSelected,
}) {
  return Wrap(
    spacing: SizeForPadding.normal,
    children: <Widget>[
      for (final String name in categoryNames)
        Tooltip(
          message: AppL10n.tr(AppTranslationKeys.suggestion),
          child: MyButton(text: name, isSmall: true, onPressed: () => onSelected(name)),
        ),
    ],
  );
}
