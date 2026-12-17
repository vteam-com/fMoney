import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

/// Returns [child] on its own Liquid Glass capsule, or as is inside a [GlassGroup], whose glass it shares.
Widget glassUnlessGrouped(BuildContext context, Widget child) =>
    GlassGroup.isIn(context) ? child : LiquidGlass(radius: liquidGlassCapsuleRadius, child: child);

/// One Liquid Glass capsule holding [children] side by side, as Apple's toolbars group their buttons: the buttons
/// inside share the group's glass, so they drop their own. With no children it draws nothing, not an empty capsule.
class GlassGroup extends StatelessWidget {
  const GlassGroup({super.key, required this.children});

  /// The controls in the group, in order.
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }
    return LiquidGlass(
      radius: liquidGlassCapsuleRadius,
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.nano),
        child: _InGlassGroup(
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }

  /// Whether [context] sits inside a [GlassGroup].
  static bool isIn(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_InGlassGroup>() != null;
}

/// Marks what sits inside a [GlassGroup]; see [GlassGroup.isIn].
class _InGlassGroup extends InheritedWidget {
  const _InGlassGroup({required super.child});

  @override
  bool updateShouldNotify(_InGlassGroup oldWidget) => false;
}
