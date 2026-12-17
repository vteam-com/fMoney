import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/transaction_split_entity.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';

/// Returns the [TransactionSplit]-specific editor for [field], or null for the generic one.
Widget? buildTransactionSplitFieldEditWidget(
  TransactionSplit split,
  AnyField field,
  void Function(bool /* wasModified */) onEdited,
) {
  if (field.isSameDefinition(split.fieldCategoryId)) {
    return Row(
      children: <Widget>[
        Expanded(
          child: pickerCategoryOf(
            key: const Key('key_pick_category'),
            data: split.data,
            selected: split.data.getCategory(split.fieldCategoryId.value),
            onSelected: (Category? category) {
              if (category != null) {
                split.fieldCategoryId.value = category.uniqueId;
                // notify container
                onEdited(true);
              }
            },
          ),
        ),
      ],
    );
  }
  return null;
}
