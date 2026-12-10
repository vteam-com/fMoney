import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Asks the user whether to apply a change the AI proposes: [summary] says what changes and [details]
/// lists the rows it touches. Returns true only when the user picks Apply.
///
/// Applying only makes pending in-memory edits; the dialog says so, and saving stays the user's call.
Future<bool> showAiChangeConfirmDialog(
  BuildContext context, {
  required String summary,
  required List<String> details,
}) {
  return showConfirmationDialog(
    context: context,
    title: AppL10n.tr(AppTranslationKeys.aiConfirmChangeTitle),
    buttonText: AppL10n.tr(AppTranslationKeys.apply),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(summary, style: Theme.of(context).textTheme.titleSmall),
          gapMedium(),
          for (final String line in details) Text(line),
          gapLarge(),
          Text(
            AppL10n.tr(AppTranslationKeys.aiConfirmChangePendingNote),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    ),
  );
}
