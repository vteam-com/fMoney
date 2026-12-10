import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Shows a confirmation dialog: [title], the [question], then Cancel and the [buttonText] action.
///
/// Without [content] it is a compact alert. Return confirms, unless [isDestructive] marks an action that deletes or
/// discards: then the action is drawn in red and Return cancels, as in Apple's apps.
///
/// Completes when the dialog closes: true when the user confirmed, after [onConfirmation] ran; false otherwise.
Future<bool> showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String buttonText,
  void Function()? onConfirmation,
  String question = '',
  Widget? content,
  bool isDestructive = false,
}) async {
  bool confirmed = false;

  /// Runs the confirmed action and closes the dialog.
  void confirm() {
    confirmed = true;
    onConfirmation?.call();
    Navigator.of(context).pop();
  }

  await adaptiveScreenSizeDialog(
    context: context,
    title: title,
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    isCompact: content == null,
    onReturn: isDestructive ? () => Navigator.of(context).pop() : confirm,
    actionButtons: <Widget>[
      MyButton(
        text: buttonText,
        onPressed: confirm,
        isPrimary: !isDestructive,
        isDestructive: isDestructive,
      ),
    ],
    child: ConfirmationDialog(
      question: question,
      content: content,
      onConfirm: () {},
    ),
  );
  return confirmed;
}

/// Show a dialog box with a question for the user to take action on
class ConfirmationDialog extends StatelessWidget {
  const ConfirmationDialog({
    super.key,
    required this.question,
    required this.onConfirm,
    this.content, // optional
  });

  final Widget? content;

  final VoidCallback onConfirm;

  final String question;

  /// Builds the confirmation dialog content.
  ///
  /// Uses [Flexible] (not [Expanded]) and avoids [IntrinsicHeight] so that
  /// descendants such as [ListView] are never asked for intrinsic dimensions.
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (question.isNotEmpty) Text(question, textAlign: content == null ? TextAlign.center : TextAlign.start),
        if (question.isNotEmpty && content != null) gapLarge(),
        // optional Content
        if (content != null) Flexible(child: content!),
      ],
    );
  }
}
