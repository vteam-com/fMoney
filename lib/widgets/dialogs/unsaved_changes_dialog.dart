import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// What the user chose when asked about unsaved changes.
enum UnsavedChangesChoice { save, discard, cancel }

/// Asks whether to save or discard [numberOfChanges] unsaved changes before continuing.
///
/// Dismissing the dialog counts as [UnsavedChangesChoice.cancel], so nothing is lost by accident.
Future<UnsavedChangesChoice> showUnsavedChangesDialog(BuildContext context, int numberOfChanges) async {
  final UnsavedChangesChoice? choice = await showDialog<UnsavedChangesChoice>(
    context: context,
    builder: (BuildContext dialogContext) {
      /// Closes the dialog with [result].
      void close(UnsavedChangesChoice result) => Navigator.of(dialogContext).pop(result);

      return MyAlertDialog(
        title: AppL10n.tr(AppTranslationKeys.unsavedChanges),
        actions: <Widget>[
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.cancel),
            onPressed: () => close(UnsavedChangesChoice.cancel),
          ),
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.discardChanges),
            onPressed: () => close(UnsavedChangesChoice.discard),
          ),
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.save),
            icon: CupertinoIcons.floppy_disk,
            onPressed: () => close(UnsavedChangesChoice.save),
            isPrimary: true,
          ),
        ],
        child: Text(
          AppL10n.tr(
            AppTranslationKeys.unsavedChangesMessage,
            params: <String, String>{'count': '$numberOfChanges'},
          ),
        ),
      );
    },
  );
  return choice ?? UnsavedChangesChoice.cancel;
}
