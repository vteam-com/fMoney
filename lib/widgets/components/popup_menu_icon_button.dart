import 'package:money/helpers/color_helper.dart';

/// Creates a PopupMenuButton with themed styling and icon.
PopupMenuButton<int> myPopupMenuIconButton({
  Key? key,
  required IconData icon,
  required String tooltip,
  required List<PopupMenuItem<int>> list,
  required void Function(int) onSelected,
}) {
  return PopupMenuButton<int>(
    key: key,
    icon: Icon(icon),
    tooltip: tooltip,
    position: PopupMenuPosition.under,
    itemBuilder: (BuildContext _) {
      return list;
    },
    onSelected: onSelected,
  );
}
