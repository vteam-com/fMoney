import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/list/multiple_selection_context_model.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Exports
export 'package:money/widgets/list/multiple_selection_context_model.dart';

/// A stateless widget for multiple selection toggle.
class MultipleSelectionToggle extends StatelessWidget {
  const MultipleSelectionToggle({required this.multipleSelection, super.key});

  final ViewHeaderMultipleSelection? multipleSelection;

  @override
  Widget build(BuildContext context) {
    final bool isSelected = multipleSelection!.isMultiSelectionOn;
    return ValueListenableBuilder<List<int>>(
      valueListenable: multipleSelection!.selectedItems,
      builder: (BuildContext _, List<int> _, _) {
        return Tooltip(
          message: SharedStrings.tooltipToggleMultiSelection,
          child: MyButton(
            key: Constants.keyMultiSelectionToggle,
            icon: CupertinoIcons.checkmark_rectangle,
            text: getIntAsText(multipleSelection!.selectedItems.value.length),
            isSelected: isSelected,
            onPressed: () {
              multipleSelection!.onToggleMode!();
            },
          ),
        );
      },
    );
  }
}
