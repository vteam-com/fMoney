import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_markdown_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Shows a modal dialog with a single text input field.
Future<void> showTextInputDialog({
  required BuildContext context,
  required void Function(String) onContinue,
  String title = SharedStrings.inputTitle,
  String subTitle = '',
  String initialValue = '',
  void Function()? onCancel,
}) async {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      final TextEditingController textEditingController = TextEditingController();
      textEditingController.text = initialValue;

      /// Closes the dialog and hands the typed text to [onContinue].
      void submit() {
        final String text = textEditingController.text;
        Navigator.pop(context);
        onContinue(text);
      }

      return MyAlertDialog(
        title: title,
        isCompact: true,
        actions: <Widget>[
          MyButton(
            text: AppL10n.tr(AppTranslationKeys.cancel),
            onPressed: () {
              Navigator.pop(context);
              onCancel?.call();
            },
          ),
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
              gapLarge(),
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
    },
  );
}
