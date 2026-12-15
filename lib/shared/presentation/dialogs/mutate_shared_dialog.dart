import 'package:flutter/widgets.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_object_model.dart';
import 'package:money/data/models/field_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/json_helper.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widgets_helper.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/widgets_domain/data_object_widgets_helper.dart';

/// The state of a live object when an edit dialog opened, so an abandoned edit can be rolled back.
///
/// Must be taken before the dialog stashes the object's values.
class EditSnapshot {
  /// Captures [moneyObject]'s persisted values, stash and mutation state.
  EditSnapshot(this.moneyObject)
    : _json = moneyObject.getPersistableJSon(),
      _stashBeforeEdit = moneyObject.valueBeforeEdit,
      _mutationBeforeEdit = moneyObject.mutation,
      _transactionValues = moneyObject is Transaction ? moneyObject.snapshotEditableValues() : null;

  /// The live object being edited.
  final DataObject moneyObject;

  /// Persisted values when the dialog opened.
  final MyJson _json;

  /// The stash that existed before the dialog stashed the object.
  final MyJson? _stashBeforeEdit;

  /// Mutation state when the dialog opened.
  final MutationType _mutationBeforeEdit;

  /// Exact editable values of a [Transaction], including its transfer cache.
  final Transaction? _transactionValues;

  /// Restores the edited values and, when nothing differs any more, drops the "changed" mark the edit added.
  void restore() {
    final DataObject target = moneyObject;
    if (target is Transaction) {
      target.restoreEditableValuesFrom(_transactionValues!);
    } else {
      final MyJson diff = myJsonDiff(before: _json, after: target.getPersistableJSon());
      for (final String key in diff.keys) {
        getFieldDefinitionByName(target.fieldDefinitions, key)?.setValue(target, _json[key]);
      }
    }
    target.valueBeforeEdit = _stashBeforeEdit;

    final bool isRestored = myJsonDiff(before: _json, after: target.getPersistableJSon()).isEmpty;
    if (isRestored && _mutationBeforeEdit == MutationType.none && target.mutation == MutationType.changed) {
      target.mutation = MutationType.none;
      DataAccess.trackMutations.increaseNumber(increaseChanged: -1);
    }
  }
}

/// Applies the Payee/Transfer pick held by [edited] to each of [targets], then forgets the pick.
///
/// Each target's transfer counterpart is linked, moved or unlinked to match the picked account.
/// Run it after the targets carry their edited Payee and Transfer values.
void applyTransferPick({required Transaction edited, required Iterable<Transaction> targets}) {
  for (final Transaction target in targets) {
    Data().verifyApplyTransfer(transaction: target, relatedAccount: edited.editingTransferAccount);
  }
  edited.editingTransferAccount = null;
}

/// Shared content layout for mutation dialogs: the fields of [moneyObject], flowing to fill the dialog's width and
/// edited in place when [isInEditingMode], above the [actionButtons] row.
Widget buildMutationDialogBody({
  required DataObject moneyObject,
  required bool isInEditingMode,
  required void Function(bool) onEdited,
  required List<Widget> actionButtons,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Expanded(
        // The fields fit the dialog's height in as few columns as the width allows.
        child: LayoutBuilder(
          builder: (BuildContext _, BoxConstraints constraints) => SingleChildScrollView(
            child: buildNamesValuesFlow(
              moneyObject,
              builders: entityWidgetBuilders,
              onEdit: isInEditingMode ? onEdited : null,
              visibleHeight: constraints.maxHeight,
            ),
          ),
        ),
      ),
      dialogActionButtons(actionButtons),
    ],
  );
}
