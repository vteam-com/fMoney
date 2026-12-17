import 'package:material_ui/material_ui.dart';

/// The app's one count badge: [count] on the corner of [child], such as the suggestions waiting on an icon. It is
/// hidden at zero and shows "999+" past that, so every count in the app reads the same.
class CountBadge extends StatelessWidget {
  /// Creates a badge showing [count] over [child], filled with [color] (the theme's badge color when null).
  const CountBadge({required this.count, required this.child, this.color, super.key});

  /// What the badge sits on, such as an icon or a button.
  final Widget child;

  /// Fill of the badge; null uses the theme's badge color.
  final Color? color;

  /// The number shown; zero hides the badge.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge.count(count: count, isLabelVisible: count > 0, backgroundColor: color, child: child);
  }
}
