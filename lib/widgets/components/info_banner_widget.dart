import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

/// The app's one banner: an icon and a message in a rounded strip.
///
/// With a [type] it is outlined in that state's color; without one ([InfoBanner.note]) it is a
/// compact strip filled with the theme's accent container.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    required this.message,
    required this.icon,
    this.type,
    super.key,
  });

  /// A compact accent-filled banner for neutral information, such as a view's highlighted description.
  factory InfoBanner.note(String message) {
    return InfoBanner(message: message, icon: CupertinoIcons.info);
  }

  factory InfoBanner.error(String message) {
    return InfoBanner(
      type: ColorState.error,
      message: message,
      icon: CupertinoIcons.exclamationmark_circle_fill,
    );
  }

  factory InfoBanner.success(String message) {
    return InfoBanner(
      type: ColorState.success,
      message: message,
      icon: CupertinoIcons.checkmark_circle_fill,
    );
  }

  factory InfoBanner.warning(String message) {
    return InfoBanner(
      type: ColorState.warning,
      message: message,
      icon: CupertinoIcons.exclamationmark_triangle_fill,
    );
  }

  final IconData icon;
  final String message;

  /// The state color of the outline, icon and text; `null` for the compact accent-filled note.
  final ColorState? type;

  @override
  Widget build(BuildContext context) {
    final ColorState? state = type;
    if (state == null) {
      return _buildNote(context);
    }
    final Color color = context.colorTheme.getColorForState(state);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(SizeForRadius.small),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: SizeForPadding.large,
        vertical: SizeForPadding.normal,
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color),
          const SizedBox(width: SizeForPadding.normal),
          Expanded(
            child: Text(message, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }

  /// Builds the compact note: small text on the accent container, sized to its content.
  Widget _buildNote(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle style = Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.onPrimaryContainer);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal, vertical: SizeForPadding.nano),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(SizeForRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: style.fontSize, color: colors.onPrimaryContainer),
          const SizedBox(width: SizeForPadding.medium),
          Flexible(child: Text(message, style: style)),
        ],
      ),
    );
  }
}
