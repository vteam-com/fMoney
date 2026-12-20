import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestion_card.dart';
import 'package:money/views/home/ai/suggestions/statement_gaps_card.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';

/// Lists the bookkeeping suggestions of one [group] for the open data, each with its fixes; the statements group
/// then lists, account by account, the stretches no bank statement covers, each with a button showing it in the
/// account. Works without any AI model.
class BookkeepingSuggestionsPanel extends StatelessWidget {
  /// Creates the panel listing the suggestions of [group], whose fixes are made in [data].
  const BookkeepingSuggestionsPanel({super.key, required this.group, required this.data});

  /// The data the fixes are made in.
  final DataAbstract data;

  /// Group of suggestions listed.
  final SuggestionGroup group;

  @override
  Widget build(BuildContext context) {
    final bool isStatements = group == SuggestionGroup.statements;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[DataAccess.trackMutations, BookkeepingAdvisor.instance]),
      builder: (BuildContext _, Widget? _) {
        final List<BookkeepingSuggestion> suggestions = BookkeepingAdvisor.instance.suggestionsOf(group);
        final List<StatementGap> gaps = isStatements ? BookkeepingAdvisor.instance.statementGaps : <StatementGap>[];
        if (suggestions.isEmpty && gaps.isEmpty) {
          return CenterMessage(
            message: AppL10n.tr(
              isStatements ? AppTranslationKeys.assistantNoStatementGaps : AppTranslationKeys.assistantNoSuggestions,
            ),
          );
        }
        // One width for every card, so their columns line up
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isCompact = constraints.maxWidth < suggestionCompactCardWidth;
            return ListView(
              padding: const EdgeInsets.all(SizeForPadding.normal),
              children: <Widget>[
                Text(
                  AppL10n.tr(
                    isStatements
                        ? AppTranslationKeys.assistantStatementsIntro
                        : AppTranslationKeys.assistantSuggestionsIntro,
                  ),
                  style: getTextTheme(context).bodyMedium,
                ),
                gapNormal(),
                for (final BookkeepingSuggestion suggestion in suggestions)
                  BookkeepingSuggestionCard(
                    key: ValueKey<String>(suggestionCardKey(suggestion)),
                    suggestion: suggestion,
                    data: data,
                    isCompact: isCompact,
                  ),
                ...buildStatementGapsCards(gaps, isCompact: isCompact),
              ],
            );
          },
        );
      },
    );
  }
}

/// Returns the widget key of the card of [suggestion]: its kind and what it groups by, which stay the same as its
/// items are fixed one by one, so the card stays open (the suggestion's own key changes with its items). Ids, not
/// names, as two accounts may share a name.
String suggestionCardKey(BookkeepingSuggestion suggestion) {
  final Transfer? pair = suggestion.pairs.firstOrNull;
  final Transaction? stray = suggestion.transactions.firstOrNull;
  final String group = switch (suggestion.kind) {
    SuggestionKind.unlinkedTransfer when pair != null =>
      '${pair.source!.fieldAccountId.value}>${pair.relatedTransaction!.fieldAccountId.value}',
    SuggestionKind.uncategorized => '${suggestion.suggestedCategory?.uniqueId}',
    SuggestionKind.cardPayment => '${suggestion.suggestedAccount?.uniqueId}',
    // One per paying account, payee and pair of accounts; names alone may repeat
    SuggestionKind.misdirectedTransfer when stray != null =>
      '${stray.fieldAccountId.value}>${stray.relatedAccount?.uniqueId}>${suggestion.suggestedAccount?.uniqueId}'
          '|${suggestion.subject}',
    SuggestionKind.cardBalanceTransfer || SuggestionKind.duplicateImport => '${suggestion.accounts.first.uniqueId}',
    // A category branch, unique among its kind; the other kinds have one suggestion each
    _ => suggestion.subject,
  };
  return '${suggestion.kind.name}|$group';
}
