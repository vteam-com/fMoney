import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/assistant_group_card_widget.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestion_card.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_suggestions_panel.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/pure/center_message_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

/// Separates the kinds of gaps listed under an account's name.
const String _kindsSeparator = ' · ';

/// Translation keys of what each kind of gap is, and of its count of statements.
const Map<StatementGapKind, ({String kind, String count})> _kindKeys =
    <StatementGapKind, ({String kind, String count})>{
      StatementGapKind.noTransactions: (
        kind: AppTranslationKeys.assistantGapNoTransactions,
        count: AppTranslationKeys.assistantGapStatements,
      ),
      StatementGapKind.notReconciled: (
        kind: AppTranslationKeys.assistantGapNotReconciled,
        count: AppTranslationKeys.assistantGapStatements,
      ),
      StatementGapKind.notPaidOff: (
        kind: AppTranslationKeys.assistantGapNotPaidOff,
        count: AppTranslationKeys.assistantGapUnpaidStatements,
      ),
    };

/// Lists what keeps statements from balancing: first the suggestions of [SuggestionGroup.statements], each with its
/// fix, then, account by account, the stretches that no bank statement covers (found by `findStatementGaps`), each
/// with a button that shows it in the account; works without any AI model.
class StatementGapsPanel extends StatelessWidget {
  /// Creates the panel of the statements of the open data, whose suggestions' fixes are made in [data].
  const StatementGapsPanel({super.key, required this.data});

  /// The data the fixes are made in.
  final DataAbstract data;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[DataAccess.trackMutations, BookkeepingAdvisor.instance]),
      builder: (BuildContext _, Widget? _) {
        final List<BookkeepingSuggestion> suggestions = BookkeepingAdvisor.instance.suggestions
            .where((BookkeepingSuggestion s) => s.kind.group == SuggestionGroup.statements)
            .toList();
        final List<StatementGap> gaps = BookkeepingAdvisor.instance.statementGaps;
        if (suggestions.isEmpty && gaps.isEmpty) {
          return CenterMessage(message: AppL10n.tr(AppTranslationKeys.assistantNoStatementGaps));
        }
        final Map<Account, List<StatementGap>> byAccount = groupBy(gaps, (StatementGap gap) => gap.account);
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isCompact = constraints.maxWidth < suggestionCompactCardWidth;
            return ListView(
              padding: const EdgeInsets.all(SizeForPadding.normal),
              children: <Widget>[
                Text(AppL10n.tr(AppTranslationKeys.assistantStatementsIntro), style: getTextTheme(context).bodyMedium),
                gapNormal(),
                for (final BookkeepingSuggestion suggestion in suggestions)
                  BookkeepingSuggestionCard(
                    key: ValueKey<String>(suggestionCardKey(suggestion)),
                    suggestion: suggestion,
                    data: data,
                  ),
                for (final MapEntry<Account, List<StatementGap>> entry in byAccount.entries)
                  _AccountGapsCard(
                    key: ValueKey<int>(entry.key.uniqueId),
                    account: entry.key,
                    gaps: entry.value,
                    isCompact: isCompact,
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// The collapsible group of one [account]: its name over the kinds of its gaps, then one row per gap.
class _AccountGapsCard extends StatelessWidget {
  /// Creates the card of the [gaps] of [account], with compact rows when [isCompact].
  const _AccountGapsCard({super.key, required this.account, required this.gaps, required this.isCompact});

  /// The account with the gaps.
  final Account account;

  /// The account's gaps, oldest first.
  final List<StatementGap> gaps;

  /// Whether the card is narrow: the row buttons are then icon buttons.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return AssistantGroupCard(
      icon: CupertinoIcons.doc_text_search,
      iconColor: getColorTheme(context).error,
      count: gaps.length,
      title: Text(account.fieldName.value),
      // What is missing, each kind once, in the order first met
      subtitle: <String>{for (final StatementGap gap in gaps) AppL10n.tr(_kindKeys[gap.kind]!.kind)}
          .join(_kindsSeparator),
      isCompact: isCompact,
      children: <Widget>[
        for (final StatementGap gap in gaps)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large, vertical: SizeForPadding.small),
            child: _buildGapRow(context, gap),
          ),
      ],
    );
  }

  /// Builds the row of [gap]: what is missing, from when to when, how many statements, and the button showing it in
  /// the account.
  Widget _buildGapRow(BuildContext context, StatementGap gap) {
    final String showLabel = AppL10n.tr(AppTranslationKeys.assistantShowInAccount);
    final VoidCallback show = MenuEntry.toAccountTransaction(transaction: gap.transaction).onPressed;
    final ({String kind, String count}) keys = _kindKeys[gap.kind]!;
    final String period = AppL10n.tr(
      AppTranslationKeys.assistantGapPeriod,
      params: <String, String>{'from': dateToString(gap.from), 'to': dateToString(gap.to)},
    );
    final String count = AppL10n.tr(keys.count, params: <String, String>{'count': '${gap.missingStatements}'});
    return Row(
      spacing: SizeForPadding.normal,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(AppL10n.tr(keys.kind)),
              Text(
                '$period · $count',
                style: getTextTheme(context).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (isCompact)
          MyIconButton(icon: ViewId.viewAccounts.getIconData(), tooltip: showLabel, onPressed: show)
        else
          MyButton(text: showLabel, onPressed: show),
      ],
    );
  }
}
