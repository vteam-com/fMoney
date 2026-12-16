import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/file_save_captions_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// What the user chose when asked about unsaved changes.
enum UnsavedChangesChoice { save, discard, cancel }

/// Asks whether to save or discard [numberOfChanges] unsaved changes before continuing; Save says Download when it
/// [savesByDownload] a copy of the file.
///
/// Dismissing the dialog counts as [UnsavedChangesChoice.cancel], so nothing is lost by accident.
Future<UnsavedChangesChoice> showUnsavedChangesDialog(
  BuildContext context,
  int numberOfChanges, {
  required bool savesByDownload,
}) async {
  final UnsavedChangesChoice? choice = await showDialog<UnsavedChangesChoice>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      /// Closes the dialog with [result].
      void close(UnsavedChangesChoice result) => Navigator.of(dialogContext).pop(result);

      // As in Apple's apps: "Don't Save" set apart at the start, then Cancel and the default Save (Download on the web).
      return MyAlertDialog(
        title: AppL10n.tr(AppTranslationKeys.unsavedChanges),
        isCompact: true,
        onReturn: () => close(UnsavedChangesChoice.save),
        leadingAction: MyButton(
          text: AppL10n.tr(AppTranslationKeys.discardChanges),
          onPressed: () => close(UnsavedChangesChoice.discard),
          isDestructive: true,
        ),
        actions: <Widget>[
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.cancel),
            onPressed: () => close(UnsavedChangesChoice.cancel),
          ),
          MyButton(
            text: saveCaption(downloads: savesByDownload),
            onPressed: () => close(UnsavedChangesChoice.save),
            isPrimary: true,
          ),
        ],
        child: Text(
          unsavedChangesMessage(numberOfChanges, downloads: savesByDownload),
          textAlign: TextAlign.center,
        ),
      );
    },
  );
  return choice ?? UnsavedChangesChoice.cancel;
}
