import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/pickers/picker_panel.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Builds a [PickerEditBox] for choosing one of [values].
///
/// The box starts with [toText] of [selected], and the drop-down lists [toText]
/// of each value in order, so the current value is always highlighted.
/// [onSelected] runs only when the text matches a listed value exactly;
/// partially typed text is ignored.
Widget pickerEnum<T>({
  required String title,
  required List<T> values,
  required T selected,
  required String Function(T) toText,
  required void Function(T) onSelected,
  Key? key,
}) {
  final Map<String, T> valueByText = <String, T>{for (final T value in values) toText(value): value};
  return PickerEditBox(
    key: key,
    title: title,
    items: valueByText.keys.toList(),
    initialValue: toText(selected),
    onChanged: (String text) {
      if (valueByText.containsKey(text)) {
        onSelected(valueByText[text] as T);
      }
    },
  );
}

/// Shows in [controller] a value its owner changed from [oldValue] to [newValue] (for example a tapped
/// suggestion), with the caret at the end.
///
/// Nothing changes while the owner's value is the same, or when [isSameValue]
/// (text equality by default) says the text box already shows it, so an owner
/// echoing what the user is typing never overwrites the text box.
void showOwnerValueChange(
  TextEditingController controller,
  String? oldValue,
  String? newValue, {
  bool Function(String text, String value)? isSameValue,
}) {
  final String value = newValue ?? '';
  final bool alreadyShown = isSameValue?.call(controller.text, value) ?? controller.text == value;
  if (newValue == oldValue || alreadyShown) {
    return;
  }
  controller.value = TextEditingValue(
    text: value,
    selection: TextSelection.collapsed(offset: value.length),
  );
}

/// A stateful widget for picker edit box.
class PickerEditBox extends StatefulWidget {
  const PickerEditBox({
    required this.title,
    required this.items,
    required this.onChanged,
    this.onAddNew, // optional, allow to add new entries
    super.key,
    this.initialValue,
  });

  final String? initialValue;

  final List<String> items;

  final void Function(String)? onAddNew;

  final void Function(String) onChanged;

  final String title;

  @override
  State<PickerEditBox> createState() => _PickerEditBoxState();
}

/// State for picker edit box.
class _PickerEditBoxState extends State<PickerEditBox> {
  final TextEditingController _textController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _textController.text = widget.initialValue ?? '';
  }

  /// Releases the text controller owned by this state.
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  /// Shows a value the owner changed from outside (for example a tapped suggestion).
  @override
  void didUpdateWidget(PickerEditBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    showOwnerValueChange(_textController, oldWidget.initialValue, widget.initialValue);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        // color: getColorTheme(context).tertiaryContainer.withValues(alpha:0.3),
        // border: Border(bottom: BorderSide(color: getColorTheme(context).outline)),
        // borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: MyTextInput(
              border: false,
              controller: _textController,
              onChanged: (String value) {
                setState(() {
                  widget.onChanged(value);
                });
              },
            ),
          ),
          _buildDropDownButton(),
          _buildAddNew(),
        ],
      ),
    );
  }

  /// Builds an add button when the current text is not yet in the item list.
  Widget _buildAddNew() {
    // Only show the Add New button if there's text not in the existing list of items
    if (widget.onAddNew == null || _textController.text.trim().isEmpty || widget.items.contains(_textController.text)) {
      return const SizedBox();
    }

    return MyIconButton(
      onPressed: () {
        widget.onAddNew?.call(_textController.text.trim());
      },
      tooltip: AppL10n.tr(AppTranslationKeys.add),
      icon: CupertinoIcons.add_circled,
    );
  }

  /// Builds the dropdown button that opens the picker popup.
  Widget _buildDropDownButton() {
    return MyIconButton(
      key: const Key('key_dropdown'),
      tooltip: AppL10n.tr(AppTranslationKeys.showList),
      onPressed: () {
        showPopupSelection(
          title: widget.title,
          context: context,
          items: widget.items,
          selectedItem: _textController.text,
          onSelected: (String text) {
            setState(() {
              _textController.text = text;
              widget.onChanged(text);
            });
          },
        );
      },
      icon: CupertinoIcons.chevron_down,
    );
  }
}
