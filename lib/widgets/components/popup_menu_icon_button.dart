import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/glass_group_widget.dart';

/// Creates an icon button that opens a popup menu of [list], drawn on a Liquid Glass circle like MyIconButton.
Widget myPopupMenuIconButton({
  Key? key,
  required IconData icon,
  required String tooltip,
  required List<PopupMenuItem<int>> list,
  required void Function(int) onSelected,
}) {
  return Builder(
    builder: (BuildContext context) => glassUnlessGrouped(
      context,
      PopupMenuButton<int>(
        key: key,
        icon: Icon(icon),
        // Sized and colored like MyIconButton, so the two read as one kind of button.
        iconColor: CupertinoTheme.of(context).primaryColor,
        padding: const EdgeInsets.all(SizeForPadding.normal),
        style: const ButtonStyle(
          minimumSize: WidgetStatePropertyAll<Size>(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        itemBuilder: (BuildContext _) {
          return list;
        },
        onSelected: onSelected,
      ),
    ),
  );
}
