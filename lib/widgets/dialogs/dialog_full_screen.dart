import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/components/app_scaffold_widget.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/escape_to_close_widget.dart';

/// The app's dialog frame on small screens: the whole window, with the title in an app bar; Escape closes it.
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
    return EscapeToClose(
      child: myScaffold(
        context,
        myNavigationBar(context, widget.title),
        Column(
          children: <Widget>[
            Expanded(child: widget.content),
            if (widget.actionButtons.isNotEmpty)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(SizeForPadding.huge, 0, SizeForPadding.huge, SizeForPadding.huge),
                  child: dialogActionButtons(widget.actionButtons),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
