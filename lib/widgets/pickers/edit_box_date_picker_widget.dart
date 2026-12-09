import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/edit_box_picker_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

const int _minDateYear = 1950;

/// Size of the month grid in the calendar popover.
const Size _calendarSize = Size(330, 360);

/// Shows a month calendar on [initialDate] in a small dialog, as macOS shows its graphical date picker: no header
/// or text-entry mode (the edit box already takes typing), and choosing a day closes it with that day.
/// Completes with null when it is dismissed instead.
Future<DateTime?> _showCalendar(BuildContext context, DateTime initialDate) {
  final DateTime firstDate = DateTime(_minDateYear);
  final DateTime lastDate = DateTime.now();
  return showDialog<DateTime>(
    context: context,
    builder: (BuildContext dialogContext) => MyAlertDialog(
      title: AppL10n.tr(AppTranslationKeys.selectDate),
      child: SizedBox.fromSize(
        size: _calendarSize,
        child: CalendarDatePicker(
          initialDate: initialDate.isAfter(lastDate)
              ? lastDate
              : (initialDate.isBefore(firstDate) ? firstDate : initialDate),
          firstDate: firstDate,
          lastDate: lastDate,
          onDateChanged: (DateTime date) => Navigator.of(dialogContext).pop(date),
        ),
      ),
    ),
  );
}

/// A stateful widget for picker edit box date.
class PickerEditBoxDate extends StatefulWidget {
  const PickerEditBoxDate({
    required this.onChanged,
    super.key,
    this.initialValue,
  });

  final String? initialValue;
  final void Function(String) onChanged;

  @override
  State<PickerEditBoxDate> createState() => _PickerEditBoxDateState();
}

/// State for picker edit box date.
class _PickerEditBoxDateState extends State<PickerEditBoxDate> {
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

  /// Shows a date the owner changed from outside; an owner echoing the date being typed (even
  /// formatted differently) leaves the text box alone.
  @override
  void didUpdateWidget(PickerEditBoxDate oldWidget) {
    super.didUpdateWidget(oldWidget);
    showOwnerValueChange(
      _textController,
      oldWidget.initialValue,
      widget.initialValue,
      isSameValue: (String text, String value) => attemptToGetDateFromText(text) == attemptToGetDateFromText(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: MyTextInput(
            controller: _textController,
            border: false,
            onChanged: (String value) {
              setState(() {
                widget.onChanged(value);
              });
            },
          ),
        ),
        MyIconButton(
          onPressed: () async {
            final DateTime dateSelected = attemptToGetDateFromText(_textController.text) ?? DateTime.now();
            final DateTime? pickedDate = await _showCalendar(context, dateSelected);
            if (pickedDate != null) {
              _textController.text = dateToString(pickedDate);
              widget.onChanged(_textController.text);
            }
          },
          icon: CupertinoIcons.calendar_badge_plus,
          tooltip: AppL10n.tr(AppTranslationKeys.selectDate),
        ),
      ],
    );
  }
}
