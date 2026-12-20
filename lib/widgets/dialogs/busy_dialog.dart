import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

/// Size of the busy panel's spinner.
const double _busyIndicatorSize = 32;

/// The most lines a long detail, such as a file name, wraps to before it is cut short.
const int _detailMaxLines = 2;

/// Runs [work] while a modal alert covers the app, so a slow task does not look stuck: a spinner over [message] as the
/// alert's title and, below it, an optional [detail] (such as the file being read) in secondary text. Closes the alert
/// when [work] completes or fails, and returns or rethrows its outcome.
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
        header: const WorkingIndicator(size: _busyIndicatorSize),
        title: message,
        isCompact: true,
        child: _BusyDetail(detail: detail),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}

/// The busy dialog's optional [detail] line, centered in secondary text; nothing when it is empty.
class _BusyDetail extends StatelessWidget {
  /// Creates the line showing [detail].
  const _BusyDetail({required this.detail});

  /// A secondary line under the message, such as the file being read; empty for none.
  final String detail;

  @override
  Widget build(BuildContext context) {
    if (detail.isEmpty) {
      return const SizedBox.shrink();
    }
    return Text(
      detail,
      textAlign: TextAlign.center,
      maxLines: _detailMaxLines,
      overflow: TextOverflow.ellipsis,
      style: getSecondaryTextStyle(context),
    );
  }
}
