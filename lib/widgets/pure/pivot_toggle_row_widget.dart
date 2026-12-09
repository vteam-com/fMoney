import 'package:cupertino_ui/cupertino_ui.dart';

/// Builds a horizontally scrollable Apple [CupertinoSlidingSegmentedControl] used by pivot filters: one segment per
/// child, the one flagged in [isSelected] highlighted; [onPressed] gets the position of the segment the user picks.
Widget buildPivotToggleRow({
  Key? key,
  required List<bool> isSelected,
  required List<Widget> children,
  required ValueChanged<int> onPressed,
  required EdgeInsetsGeometry padding,
}) {
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: CupertinoSlidingSegmentedControl<int>(
      key: key,
      groupValue: isSelected.indexOf(true),
      onValueChanged: (int? index) {
        if (index != null) {
          onPressed(index);
        }
      },
      children: <int, Widget>{
        for (int index = 0; index < children.length; index++) index: children[index],
      },
    ),
  );
}
