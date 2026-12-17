import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Shows a modal dialog with a single text input field; [onContinue] receives the text when the user continues,
/// otherwise [onCancel] runs once the dialog closes.
Future<void> showTextInputDialog({
  required BuildContext context,
  required void Function(String) onContinue,
  String title = SharedStrings.inputTitle,
  String subTitle = '',
  String initialValue = '',
  void Function()? onCancel,
}) async {
  final TextEditingController textEditingController = TextEditingController(text: initialValue);
  bool continued = false;

  /// Closes the dialog, keeping the typed text for [onContinue].
  void submit() {
    continued = true;
    Navigator.pop(context);
  }

  await adaptiveScreenSizeDialog(
    context: context,
    title: title,
    isCompact: true,
    captionForClose: AppL10n.tr(AppTranslationKeys.cancel),
    actionButtons: <Widget>[
      MyButton(
        text: AppL10n.tr(AppTranslationKeys.continueLabel),
        onPressed: submit,
        isPrimary: true,
      ),
    ],
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (subTitle.isNotEmpty) ...<Widget>[
          Flexible(
            child: SingleChildScrollView(
              child: MyMarkdown(subTitle),
            ),
          ),
          gapHuge(),
        ],
        MyTextInput(
          key: const Key('key_single_input_dialog'),
          controller: textEditingController,
          hintText: AppL10n.tr(AppTranslationKeys.enterValueFor, params: <String, String>{'name': title}),
          onFieldSubmitted: (String _) => submit(),
        ),
      ],
    ),
  );
  if (continued) {
    onContinue(textEditingController.text);
  } else {
    onCancel?.call();
  }
}
