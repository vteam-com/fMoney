import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

// Exports
export 'package:material_ui/material_ui.dart';
export 'package:money/widgets/pure/scale_down_widget.dart';

const double _columnFilterPanelWidth = 300;

/// A stateful widget for column filter panel.
class ColumnFilterPanel extends StatefulWidget {
  const ColumnFilterPanel({
    required this.listOfUniqueInstances,
    super.key,
    this.textAlign = TextAlign.left,
  });

  final List<ValueSelection> listOfUniqueInstances;
  final TextAlign textAlign;

  @override
  State<ColumnFilterPanel> createState() => _ColumnFilterPanelState();
}

class _ColumnFilterPanelState extends State<ColumnFilterPanel> {
  String filterText = '';
  late List<ValueSelection> list;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    list = widget.listOfUniqueInstances
        .where(
          (ValueSelection element) =>
              filterText.isEmpty || element.name.toLowerCase().contains(filterText.toLowerCase()),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Filter input box
        MyTextInput.search(
          key: const Key('key_picker_input_filter'),
          hintText: AppL10n.tr(AppTranslationKeys.filter),
          onChanged: (String value) {
            setState(() {
              filterText = value;
            });
          },
        ),

        gapHuge(),

        // Clear All / Select  All
        MyButton(
          key: const Key('key_select_unselect_all'),
          text: AppL10n.tr(
            areAllItemSelected() ? AppTranslationKeys.unselectAllCount : AppTranslationKeys.selectAllCount,
            params: <String, String>{'count': getItemCounts()},
          ),
          onPressed: () {
            setState(() {
              final bool setAs = !areAllItemSelected();
              for (final ValueSelection item in list) {
                item.isSelected = setAs;
              }
            });
          },
          isPlain: true,
        ),
        Expanded(
          child: SizedBox(
            width: _columnFilterPanelWidth,
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (BuildContext _, int index) {
                return GroupedRow.checkbox(
                  title: list[index].name,
                  titleAlign: widget.textAlign,
                  value: list[index].isSelected,
                  onChanged: (bool isChecked) {
                    setState(() {
                      list[index].isSelected = isChecked;
                    });
                  },
                );
              },
            ),
          ),
        ),
        const Divider(),
        Center(
          child: Text(
            AppL10n.tr(
              AppTranslationKeys.countSelected,
              params: <String, String>{'count': getIntAsText(getSelectedCount())},
            ),
          ),
        ),
      ],
    );
  }

  /// true if all items are selected
  bool areAllItemSelected() {
    return list.firstWhereOrNull(
          (ValueSelection element) => element.isSelected == false,
        ) ==
        null;
  }

  /// Returns a formatted string showing item counts vs total.
  String getItemCounts() {
    if (list.length == widget.listOfUniqueInstances.length) {
      return getIntAsText(list.length);
    } else {
      return '${getIntAsText(list.length)}/${getIntAsText(widget.listOfUniqueInstances.length)}';
    }
  }

  /// Returns the count of selected items in the list.
  int getSelectedCount() {
    return widget.listOfUniqueInstances.where((ValueSelection item) => item.isSelected).length;
  }
}

/// Represents value selection.
class ValueSelection {
  ValueSelection({required this.name, required this.isSelected});

  bool isSelected;
  String name;
}
