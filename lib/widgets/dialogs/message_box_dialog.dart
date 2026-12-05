import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/dialog_button.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';

/// Shows [message] to the user in the app's dialog, with a Close button.
void messageBox(BuildContext context, String message) {
  showDialog<dynamic>(
    context: context,
    builder: (BuildContext dialogContext) {
      return MyAlertDialog(
        title: '',
        actions: <Widget>[
          DialogActionButton(
            text: AppL10n.tr(AppTranslationKeys.close),
            onPressed: () => Navigator.of(dialogContext).pop(),
            isPrimary: true,
          ),
        ],
        child: Text(message),
      );
    },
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
