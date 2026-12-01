import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';

///
class FullScreenDialog extends StatefulWidget {
  const FullScreenDialog({
    required this.title,
    required this.content,
    super.key,
    this.actionButtons = const <Widget>[],
  });

  final List<Widget> actionButtons;
  final Widget content;
  final String title;

  @override
  State<FullScreenDialog> createState() => _FullScreenDialogState();
}

/// State for full screen dialog.
class _FullScreenDialogState extends State<FullScreenDialog> {
  @override
  Widget build(BuildContext context) {
    return myScaffold(
      context,
      AppBar(title: Text(widget.title)),
      Column(
        children: <Widget>[
          Expanded(child: widget.content),
          if (widget.actionButtons.isNotEmpty) dialogActionButtons(widget.actionButtons),
        ],
      ),
    );
  }
}
