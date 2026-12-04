import 'dart:async';

import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_move_to_account_dialog.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

const int _maxRows = 20;
const String _detailSeparator = ' · ';

/// One bookkeeping suggestion: what looks wrong and why, the transactions involved, a fix and a way to dismiss it.
class BookkeepingSuggestionCard extends StatelessWidget {
  /// Creates the card for [suggestion].
  const BookkeepingSuggestionCard({super.key, required this.suggestion});

  /// What the card shows.
  final BookkeepingSuggestion suggestion;
  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final bool isWarning = suggestion.severity == SuggestionSeverity.warning;
    final int hiddenRows = suggestion.transactions.length - _maxRows;
    return Card(
      child: ExpansionTile(
        leading: Icon(
          isWarning ? Icons.warning_amber_rounded : Icons.lightbulb_outline,
          color: isWarning ? colors.error : colors.primary,
        ),
        title: Text(_title()),
        subtitle: Text(getAmountAsShorthandText(suggestion.amount)),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.all(SizeForPadding.normal),
        children: <Widget>[
          Text(_explanation()),
          gapMedium(),
          for (final Transaction t in suggestion.transactions.take(_maxRows)) _buildRow(t),
          if (hiddenRows > 0)
            Text(AppL10n.tr(AppTranslationKeys.assistantMoreRows, params: <String, String>{'count': '$hiddenRows'})),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            spacing: SizeForPadding.normal,
            children: <Widget>[
              TextButton(
                onPressed: () => unawaited(BookkeepingAdvisor.instance.dismiss(suggestion)),
                child: Text(AppL10n.tr(AppTranslationKeys.assistantDismiss)),
              ),
              FilledButton(onPressed: () => _fix(context), child: Text(_fixLabel())),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds the row of [t]; clicking it shows the transaction in the Transactions view.
  Widget _buildRow(Transaction t) {
    return ListTile(
      dense: true,
      leading: Text(dateToString(t.fieldDateTime.value)),
      title: Text(t.getPayeeOrTransferCaption()),
      subtitle: Text('${t.accountName}$_detailSeparator${t.categoryName}'),
      trailing: Text(getAmountAsStringUsingCurrency(t.fieldAmount.value.asDouble(), iso4217code: t.currency)),
      onTap: () => MenuEntry.toTransactions(transactionId: t.uniqueId).onPressed(),
    );
  }

  /// Returns why the suggestion matters and what fixing it means.
  String _explanation() {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        return AppL10n.tr(AppTranslationKeys.assistantWealthMovementExplanation);
      case SuggestionKind.unlinkedTransfer:
        return AppL10n.tr(AppTranslationKeys.assistantUnlinkedTransferExplanation);
    }
  }

  /// Applies the fix of the suggestion after the user confirms it.
  void _fix(BuildContext context) {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        showMoveToAccountDialog(context, suggestion);
      case SuggestionKind.unlinkedTransfer:
        showConfirmationDialog(
          context: context,
          title: _fixLabel(),
          question: AppL10n.tr(
            AppTranslationKeys.assistantLinkAsTransfersQuestion,
            params: <String, String>{'count': '${suggestion.pairs.length}'},
          ),
          buttonText: _fixLabel(),
          onConfirmation: () => linkTransferPairs(suggestion.pairs),
        );
    }
  }

  /// Returns the caption of the fix button.
  String _fixLabel() {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        return AppL10n.tr(AppTranslationKeys.assistantMoveToAccount);
      case SuggestionKind.unlinkedTransfer:
        return AppL10n.tr(AppTranslationKeys.assistantLinkAsTransfers);
    }
  }

  /// Returns the one-line summary of the suggestion.
  String _title() {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        return AppL10n.tr(
          AppTranslationKeys.assistantWealthMovementTitle,
          params: <String, String>{'subject': suggestion.subject, 'count': '${suggestion.transactions.length}'},
        );
      case SuggestionKind.unlinkedTransfer:
        return AppL10n.tr(
          AppTranslationKeys.assistantUnlinkedTransferTitle,
          params: <String, String>{'subject': suggestion.subject, 'count': '${suggestion.pairs.length}'},
        );
    }
  }
}
