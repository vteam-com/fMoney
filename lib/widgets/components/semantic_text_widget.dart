// igno. re: fcheck_dead_code
import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// Builds a Text widget in the theme's warning color.
Widget buildWarning(BuildContext? context, String text) {
  return Text(
    text,
    style: context == null ? null : getTextTheme(context).bodyMedium!.copyWith(color: context.colorTheme.warning),
  );
}
