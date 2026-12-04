import 'package:money/helpers/color_helper.dart';

/// The app's selectable title text: a page title, or with [TextTitle.section] a section heading.
class TextTitle extends StatelessWidget {
  const TextTitle(this.title, {super.key}) : section = false;

  /// A smaller heading for a section or panel inside a page.
  const TextTitle.section(this.title, {super.key}) : section = true;

  /// Whether this is a section heading (`titleLarge`) rather than a page title (`headlineSmall`).
  final bool section;
  final String title;
  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = getTextTheme(context);
    return SelectableText(
      title,
      style: (section ? textTheme.titleLarge : textTheme.headlineSmall)!.copyWith(
        color: getColorTheme(context).onSurface,
      ),
    );
  }
}
