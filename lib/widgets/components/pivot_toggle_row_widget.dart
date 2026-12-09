import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/my_segment_widget.dart';

/// Builds a horizontally scrollable segmented control used by pivot filters ([mySegmentSelector]): one segment per
/// child, the one flagged in [isSelected] highlighted; [onPressed] gets the position of the segment the user picks.
Widget buildPivotToggleRow({
  Key? key,
  required BuildContext context,
  required List<bool> isSelected,
  required List<Widget> children,
  required ValueChanged<int> onPressed,
  required EdgeInsetsGeometry padding,
}) {
  return SingleChildScrollView(
    key: key,
    scrollDirection: Axis.horizontal,
    padding: padding,
    child: mySegmentSelector(
      context: context,
      segments: <ButtonSegment<int>>[
        for (int index = 0; index < children.length; index++) ButtonSegment<int>(value: index, label: children[index]),
      ],
      selectedId: isSelected.indexOf(true),
      onSelectionChanged: onPressed,
    ),
  );
}
