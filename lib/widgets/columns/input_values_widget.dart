import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/pure/form_field_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';
import 'package:money/widgets/pure/ocr_widget.dart';

/// A multi-line field for pasting or typing one value per line, under [title] and its line count, with a button to
/// read the values from a pasted image.
class InputValues extends StatelessWidget {
  const InputValues({
    super.key,
    required this.controller,
    required this.title,
    required this.allowedCharacters,
    required this.expectAmountAsInputValues,
  });

  final String allowedCharacters;

  final TextEditingController controller;

  final bool expectAmountAsInputValues;

  final String title;

  @override
  Widget build(BuildContext context) {
    final int lineCount = getLineCount(controller.text);

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Apple's multi-line text entry: a filled field filling the box, under its caption and its line count
        myFormField(
          title: title,
          detail: '${getIntAsText(lineCount)}${SharedStrings.suffixLines}',
          fillHeight: true,
          child: MyTextInput(
            key: const Key('key_input_text_field_value'),
            controller: controller,
            isDense: true,
            maxLines: null,
            expands: true,
            keyboardType: TextInputType.multiline,
            inputFormatters: <TextInputFormatter>[
              _TextInputFormatterRemoveEmptyLines(), // remove empty line
            ],
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: PasteImageOcr(
            textController: controller,
            allowedCharacters: allowedCharacters,
            expectAmountAsInputValues: expectAmountAsInputValues,
          ),
        ),
      ],
    );
  }
}

/// Text formatter that removes empty lines from input while preserving
/// trailing newlines if present in the original input
class _TextInputFormatterRemoveEmptyLines extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String cleanedText = removeEmptyLines(newValue.text);
    if (newValue.text.endsWith('\n')) {
      cleanedText += '\n';
    }

    if (newValue.text != cleanedText) {
      return newValue.copyWith(text: cleanedText);
    }
    return newValue;
  }
}
