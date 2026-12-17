import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/index_letter_widget.dart';

/// Height of a letter's cell.
const double _letterHeight = 22.0;

/// The first letters of a picker's options as Apple's section index ([IndexLetter]); tapping one filters the options
/// on it, tapping it again clears the filter.
class PickerLetters extends StatefulWidget {
  const PickerLetters({
    required this.options,
    required this.onSelected,
    super.key,
    this.selected,
  });

  final void Function(String selectedValue) onSelected;
  final List<String> options;
  final String? selected;

  @override
  State<PickerLetters> createState() => _PickerLettersState();
}

class _PickerLettersState extends State<PickerLetters> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (final String option in widget.options) _buildLetter(option.isEmpty ? ' ' : option[0]),
      ],
    );
  }

  /// Builds the cell of [letter]: tapping it filters on it, or clears the filter when it is the selected one.
  Widget _buildLetter(String letter) {
    final bool isSelected = widget.selected == letter;
    return SizedBox(
      width: indexLetterWidth,
      height: _letterHeight,
      child: IndexLetter(
        letter: letter,
        isSelected: isSelected,
        onTap: () => widget.onSelected(isSelected ? '' : letter),
      ),
    );
  }
}
