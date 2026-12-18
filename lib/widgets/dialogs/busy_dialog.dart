import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

/// Size of the busy panel's spinner.
const double _busyIndicatorSize = 32;

/// The most lines a long detail, such as a file name, wraps to before it is cut short.
const int _detailMaxLines = 2;

/// Runs [work] while a modal panel covers the app, so a slow task does not look stuck: a spinner over [message] in
/// bold and, below it, an optional [detail] (such as the file being read) in secondary text. Closes the panel when
/// [work] completes or fails, and returns or rethrows its outcome.
Future<T> runWithBusyDialog<T>(
  BuildContext context,
  String message,
  Future<T> Function() work, {
  String detail = '',
}) async {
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
        child: _BusyPanel(message: message, detail: detail),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}

/// The content of the busy dialog: a spinner, then [message] and an optional [detail], centered and sized to fit.
class _BusyPanel extends StatelessWidget {
  /// Creates the panel for [message], with an optional [detail] line under it.
  const _BusyPanel({required this.message, this.detail = ''});

  /// A secondary line under the message, such as the file being read; empty for none.
  final String detail;

  /// What is being done, in bold.
  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        gapNormal(),
        const WorkingIndicator(size: _busyIndicatorSize),
        gapHuge(),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (detail.isNotEmpty) ...<Widget>[
          gapSmall(),
          Text(
            detail,
            textAlign: TextAlign.center,
            maxLines: _detailMaxLines,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
