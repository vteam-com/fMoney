import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';

const int _defaultMinValue = 1;
const int _defaultMaxValue = 10;
const int _inclusiveRangeOffset = 1;
const double _pickerHeight = 40;

/// A stateless widget for number picker.
class NumberPicker extends StatelessWidget {
  NumberPicker({
    super.key,
    required this.title,
    required int selectedNumber,
    required this.onChanged,
    this.minValue = _defaultMinValue,
    this.maxValue = _defaultMaxValue,
  }) : selectedNumber = selectedNumber.clamp(minValue, maxValue);

  final int maxValue;
  final int minValue;
  final void Function(int) onChanged;
  final int selectedNumber;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _pickerHeight,
      child: IntrinsicWidth(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            Text('$title:'),
            gapMedium(),
            Expanded(
              child: MyDropdown<int>(
                value: selectedNumber,
                items: <int, String>{
                  for (int number = minValue; number < maxValue + _inclusiveRangeOffset; number++) number: '$number',
                },
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
