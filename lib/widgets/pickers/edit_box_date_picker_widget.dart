import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/edit_box_picker_widget.dart';
import 'package:money/widgets/pure/icon_button.dart';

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

/// A date text box with a calendar button inside it.
class PickerEditBoxDate extends StatelessWidget {
  /// Creates a box starting with the date text [initialValue].
  const PickerEditBoxDate({
    required this.onChanged,
    super.key,
    this.initialValue,
  });

  final String? initialValue;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    return PickerTextBox(
      initialValue: initialValue,
      onChanged: onChanged,
      // An owner echoing the date being typed (even formatted differently) leaves the text box alone.
      isSameValue: (String text, String value) => attemptToGetDateFromText(text) == attemptToGetDateFromText(value),
      suffixBuilder: (BuildContext context, TextEditingController controller, ValueChanged<String> pick) =>
          MyIconButton(
            onPressed: () async {
              final DateTime dateSelected = attemptToGetDateFromText(controller.text) ?? DateTime.now();
              final DateTime? pickedDate = await _showCalendar(context, dateSelected);
              if (pickedDate != null) {
                pick(dateToString(pickedDate));
              }
            },
            icon: CupertinoIcons.calendar,
            tooltip: AppL10n.tr(AppTranslationKeys.selectDate),
            compact: true,
          ),
    );
  }
}
