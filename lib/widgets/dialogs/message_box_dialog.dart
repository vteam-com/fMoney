import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Shows [message] to the user in the app's dialog, with a Close button.
void messageBox(BuildContext context, String message) {
  adaptiveScreenSizeDialog(
    context: context,
    isCompact: true,
    child: Text(message, textAlign: TextAlign.center),
  );
}

/// Represents dialog service.
class DialogService {
  factory DialogService() => _instance;

  DialogService._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  // singleton
  static final DialogService _instance = DialogService._internal();
}
