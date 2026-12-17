import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/entity_widgets/payee_widgets_helper.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';
import 'package:money/widgets/pure/section_card_widget.dart';

const double _categoryChoicesHeight = 400.0;

/// Shows a dialog to merge a set of transactions from one payee to another.
void showMergePayee(
  BuildContext context,
  Payee payee,
  Iterable<Transaction> transactions,
  DataAbstract data,
) {
  adaptiveScreenSizeDialog(
    context: context,
    title: AppL10n.tr(
      AppTranslationKeys.mergeTransactionsCount,
      params: <String, String>{
        'count': getIntAsText(transactions.length),
      },
    ),
    showCloseButton: false,
    child: MergeTransactionsDialog(
      currentPayee: payee,
      transactions: transactions.toList(),
      data: data,
    ),
  );
}

/// A stateful widget for merge transactions dialog.
class MergeTransactionsDialog extends StatefulWidget {
  const MergeTransactionsDialog({
    required this.currentPayee,
    required this.transactions,
    required this.data,
    super.key,
  });

  /// The payee currently associated with the selected transactions.
  final Payee currentPayee;

  /// Data accessor used to resolve payees/categories and apply mutations.
  final DataAbstract data;

  /// The transactions to merge.
  final List<Transaction> transactions;

  /// Creates state for the merge transactions dialog.
  @override
  State<MergeTransactionsDialog> createState() => _MergeTransactionsDialogState();
}

class _MergeTransactionsDialogState extends State<MergeTransactionsDialog> {
  int? _estimatedCategory;

  Payee? _selectedPayee;

  /// How often the selected payee's transactions use each category, most used first.
  Map<int, int> categoryIdsFound = <int, int>{};

  /// Builds the dialog UI to pick a target payee and optional category changes.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Spacer(),
          NameValueFlow(
            entries: <NameValueEntry>[
              (label: AppL10n.tr(AppTranslationKeys.fromPayee), value: Text(widget.currentPayee.fieldName.value)),
              (
                label: AppL10n.tr(AppTranslationKeys.toPayee),
                value: pickerPayee(
                  data: widget.data,
                  selectedName: widget.currentPayee.fieldName.value,
                  onSelected: (Payee? payee) => setState(() {
                    _selectedPayee = payee;
                    getAssociatedCategories();
                  }),
                ),
              ),
            ],
          ),
          gapHuge(),
          _buildCategoryChoices(),
          const Spacer(),
          dialogActionButtons(<Widget>[
            MyButton(
              text: AppL10n.tr(AppTranslationKeys.cancel),
              onPressed: () => Navigator.pop(context),
            ),
            if (_selectedPayee != null && _selectedPayee != widget.currentPayee)
              MyButton(
                text: AppL10n.tr(AppTranslationKeys.merge),
                onPressed: () {
                  widget.data.moveTransactionsToPayee(
                    widget.transactions,
                    _selectedPayee!.uniqueId,
                    categoryId: _estimatedCategory,
                  );
                  Navigator.pop(context);
                },
                isPrimary: true,
              ),
          ]),
        ],
      ),
    );
  }

  /// Computes category counts of the selected target payee's existing transactions.
  void getAssociatedCategories() {
    if (_selectedPayee != null) {
      categoryIdsFound = widget.data.getCategoryCountsForPayee(_selectedPayee!.uniqueId);
    }
  }

  /// Builds the choice between keeping the transactions' categories and changing them all to one the target payee
  /// already uses, as Apple's grouped lists of choices.
  Widget _buildCategoryChoices() {
    if (categoryIdsFound.isEmpty) {
      return const SizedBox();
    }

    final List<Widget> categoryChoices = <Widget>[];
    for (final MapEntry<int, int> entry in categoryIdsFound.entries) {
      final int categoryId = entry.key;
      final String categoryName = widget.data.getCategoryNameFromId(categoryId).trim();
      if (categoryName.isNotEmpty) {
        categoryChoices.add(
          GroupedRow.choice(
            title: categoryName,
            // how many of the payee's transactions use it, in secondary text as Apple shows counts
            detail: getIntAsText(entry.value),
            isSelected: _estimatedCategory == categoryId,
            onSelected: () => setState(() => _estimatedCategory = categoryId),
          ),
        );
      }
    }
    if (categoryChoices.isEmpty) {
      return const SizedBox();
    }

    return SizedBox(
      height: _categoryChoicesHeight,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SizeForPadding.large,
          children: <Widget>[
            SectionCard(
              separated: true,
              children: <Widget>[
                GroupedRow.choice(
                  title: AppL10n.tr(AppTranslationKeys.keepAllTransactionsToTheirCurrentCategories),
                  isSelected: _estimatedCategory == null,
                  onSelected: () => setState(() => _estimatedCategory = null),
                ),
              ],
            ),
            SectionCard(
              title: AppL10n.tr(AppTranslationKeys.orChangeToCategory),
              separated: true,
              children: categoryChoices,
            ),
          ],
        ),
      ),
    );
  }
}
