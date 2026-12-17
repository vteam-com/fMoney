import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';

/// Creates a [MyIconButton] that opens a popup menu of [list] under itself and reports the value picked to
/// [onSelected], so menu buttons look and behave like every other icon button.
/// Its items have values of type [T].
Widget myPopupMenuIconButton<T>({
  Key? key,
  required IconData icon,
  required String tooltip,
  required List<PopupMenuItem<T>> list,
  required void Function(T) onSelected,
}) {
  return Builder(
    builder: (BuildContext context) => MyIconButton(
      key: key,
      icon: icon,
      tooltip: tooltip,
      onPressed: () async {
        final T? picked = await showMenu<T>(context: context, position: _under(context), items: list);
        if (picked != null && context.mounted) {
          onSelected(picked);
        }
      },
    ),
  );
}

/// Where a menu opens under the button of [context], left-aligned with it, as [PopupMenuPosition.under] places it.
RelativeRect _under(BuildContext context) {
  final RenderBox button = context.findRenderObject()! as RenderBox;
  final RenderBox overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
  final Offset bottomLeft = button.localToGlobal(button.size.bottomLeft(Offset.zero), ancestor: overlay);
  final Offset bottomRight = button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay);
  return RelativeRect.fromRect(Rect.fromPoints(bottomLeft, bottomRight), Offset.zero & overlay.size);
}
