import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

/// Runs [work] while a modal spinner with [message] covers the app, so a slow task does not look stuck;
/// closes the spinner when [work] completes or fails, and returns or rethrows its outcome.
Future<T> runWithBusyDialog<T>(BuildContext context, String message, Future<T> Function() work) async {
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext _) => PopScope(
      canPop: false,
      child: MyAlertDialog(
        title: '',
        isCompact: true,
        child: Row(
          children: <Widget>[
            const WorkingIndicator(),
            const SizedBox(width: SizeForPadding.huge),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}
