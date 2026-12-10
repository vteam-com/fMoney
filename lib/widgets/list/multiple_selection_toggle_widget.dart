import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/list/multiple_selection_context_model.dart';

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
      builder:
          (
            BuildContext context,
            List<int> _,
            _,
          ) {
            return Tooltip(
              message: SharedStrings.tooltipToggleMultiSelection,
              // ignore: a11y_button - a toggle drawn filled while multiple selection is on
              child: TextButton.icon(
                key: Constants.keyMultiSelectionToggle,
                icon: const Icon(CupertinoIcons.checkmark_rectangle),
                label: Text(
                  getIntAsText(multipleSelection!.selectedItems.value.length),
                ),
                onPressed: () {
                  multipleSelection!.onToggleMode!();
                },
                style: TextButton.styleFrom(
                  foregroundColor: isSelected
                      ? getColorTheme(context).onPrimaryContainer
                      : getColorTheme(context).onSecondaryContainer,
                  backgroundColor: isSelected ? getColorTheme(context).primaryContainer : Colors.transparent,
                ),
              ),
            );
          },
    );
  }
}
