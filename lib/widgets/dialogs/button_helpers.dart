import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';

/// Lays out dialog action buttons in an end-aligned row that stacks them, still end-aligned, when they do not fit.
Widget dialogActionButtons(List<Widget> actionsButtons) {
  return OverflowBar(
    alignment: MainAxisAlignment.end,
    spacing: SizeForPadding.large,
    overflowSpacing: SizeForPadding.normal,
    overflowAlignment: OverflowBarAlignment.end,
    children: actionsButtons,
  );
}

/// Builds a [MyIconButton] with a test [key], an [icon] and a [tooltip] that runs [onPressed].
Widget _keyedIconButton({
  required Key key,
  required IconData icon,
  required String tooltip,
  required void Function() onPressed,
}) => MyIconButton(key: key, icon: icon, tooltip: tooltip, onPressed: onPressed);

/// Builds an IconButton that applies the selected alias to existing transactions.
Widget buildApplyAliasButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyApplyAliasButton,
  icon: CupertinoIcons.arrow_2_squarepath,
  tooltip: AppL10n.tr(AppTranslationKeys.applyAliasToTransactions),
  onPressed: callback,
);

/// Builds an IconButton that lists the payees similar to the selected one.
Widget buildFindSimilarPayeesButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyFindSimilarPayeesButton,
  icon: CupertinoIcons.doc_text_search,
  tooltip: AppL10n.tr(AppTranslationKeys.findSimilarPayees),
  onPressed: callback,
);

/// Builds an IconButton for merging items with a key and tooltip.
Widget buildMergeButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyMergeButton,
  icon: CupertinoIcons.arrow_merge,
  tooltip: AppL10n.tr(AppTranslationKeys.mergeItems),
  onPressed: callback,
);

/// Builds an IconButton for adding a new item with a key and tooltip.
Widget buildAddItemButton(
  void Function() callback,
  String tooltip,
) => _keyedIconButton(
  key: Constants.keyAddNewItem,
  icon: CupertinoIcons.add_circled,
  tooltip: tooltip,
  onPressed: callback,
);

/// Builds an IconButton for adding new transactions with a key and tooltip.
Widget buildAddTransactionsButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyButtonAddTransactions,
  icon: CupertinoIcons.doc_on_clipboard,
  tooltip: AppL10n.tr(AppTranslationKeys.addNewTransactions),
  onPressed: callback,
);

/// Builds an IconButton for editing selected items with a key and tooltip.
Widget buildEditButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyEditSelectedItems,
  icon: CupertinoIcons.pencil,
  tooltip: AppL10n.tr(AppTranslationKeys.editSelectedItems),
  onPressed: callback,
);

/// Builds an IconButton for deleting selected items with a key and tooltip.
Widget buildDeleteButton(void Function() callback) => _keyedIconButton(
  key: Constants.keyDeleteSelectedItems,
  icon: CupertinoIcons.trash,
  tooltip: AppL10n.tr(AppTranslationKeys.deleteSelectedItems),
  onPressed: callback,
);
