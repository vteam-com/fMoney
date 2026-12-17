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

/// Builds the buttons shown inside a [PickerTextBox]: [controller] holds the text shown, and [pick] shows a
/// text chosen from a list or calendar and reports it to the owner.
typedef PickerSuffixBuilder = Widget Function(
  BuildContext context,
  TextEditingController controller,
  ValueChanged<String> pick,
);

/// The app's text box with picker buttons inside it, as in Apple's search fields: it starts with [initialValue],
/// reports each typed or picked text to [onChanged], and shows a value its owner changes from outside.
class PickerTextBox extends StatefulWidget {
  /// Creates a text box showing [initialValue], with the buttons [suffixBuilder] builds inside it; [isSameValue]
  /// tells when an owner value is already shown (text equality by default).
  const PickerTextBox({
    required this.onChanged,
    required this.suffixBuilder,
    this.initialValue,
    this.isSameValue,
    super.key,
  });

  /// The owner's value, shown when it changes.
  final String? initialValue;

  /// Says whether the text shown already is the owner's value; null compares the texts.
  final bool Function(String text, String value)? isSameValue;

  /// Receives each typed or picked text.
  final ValueChanged<String> onChanged;

  /// Builds the buttons inside the box.
  final PickerSuffixBuilder suffixBuilder;

  @override
  State<PickerTextBox> createState() => _PickerTextBoxState();
}

/// State of [PickerTextBox]: owns the text controller.
class _PickerTextBoxState extends State<PickerTextBox> {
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
  void didUpdateWidget(PickerTextBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    showOwnerValueChange(
      _textController,
      oldWidget.initialValue,
      widget.initialValue,
      isSameValue: widget.isSameValue,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MyTextInput(
      controller: _textController,
      onChanged: (String value) {
        setState(() {
          widget.onChanged(value);
        });
      },
      suffix: widget.suffixBuilder(context, _textController, _pick),
    );
  }

  /// Shows [text] picked from a list or calendar and reports it.
  void _pick(String text) {
    setState(() {
      _textController.text = text;
      widget.onChanged(text);
    });
  }
}

/// A text box picking one of [items] from a drop-down list, with an Add button for a new entry when [onAddNew]
/// is given.
class PickerEditBox extends StatelessWidget {
  /// Creates a box titled [title] over [items], starting with [initialValue].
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
  Widget build(BuildContext context) {
    return PickerTextBox(
      initialValue: initialValue,
      onChanged: onChanged,
      suffixBuilder: (BuildContext context, TextEditingController controller, ValueChanged<String> pick) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[_buildDropDownButton(context, controller, pick), _buildAddNew(controller)],
      ),
    );
  }

  /// Builds an add button when the text in [controller] is not yet in the item list.
  Widget _buildAddNew(TextEditingController controller) {
    // Only show the Add New button if there's text not in the existing list of items
    if (onAddNew == null || controller.text.trim().isEmpty || items.contains(controller.text)) {
      return const SizedBox();
    }

    return MyIconButton(
      onPressed: () {
        onAddNew?.call(controller.text.trim());
      },
      tooltip: AppL10n.tr(AppTranslationKeys.add),
      icon: CupertinoIcons.add_circled,
      compact: true,
    );
  }

  /// Builds the dropdown button that opens the picker popup, which hands the chosen item to [pick].
  Widget _buildDropDownButton(BuildContext context, TextEditingController controller, ValueChanged<String> pick) {
    return MyIconButton(
      key: const Key('key_dropdown'),
      compact: true,
      tooltip: AppL10n.tr(AppTranslationKeys.showList),
      onPressed: () {
        showPopupSelection(
          title: title,
          context: context,
          items: items,
          selectedItem: controller.text,
          onSelected: pick,
        );
      },
      icon: CupertinoIcons.chevron_down,
    );
  }
}
