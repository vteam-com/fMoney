import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/list_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/statement_gap_kind_model.dart';
import 'package:money/shared/domain/statement_gap_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/assistant_group_card_widget.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/list/list_item_card.dart';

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

/// Builds one [StatementGapsCard] per account of [gaps] (found by `findStatementGaps`), in their order, laid out for
/// a narrow room when [isCompact].
List<Widget> buildStatementGapsCards(List<StatementGap> gaps, {required bool isCompact}) => <Widget>[
  for (final MapEntry<Account, List<StatementGap>> entry in groupBy(gaps, (StatementGap gap) => gap.account).entries)
    StatementGapsCard(
      key: ValueKey<int>(entry.key.uniqueId),
      account: entry.key,
      gaps: entry.value,
      isCompact: isCompact,
    ),
];

/// The collapsible group of the stretches of one [account] that no bank statement covers: its name over the kinds
/// of its gaps, then one row per gap, framed like the rows of the suggestions, with a button showing it in the
/// account. A gap keeps statements from balancing, so the group is a warning.
class StatementGapsCard extends StatelessWidget {
  /// Creates the card of the [gaps] of [account], with compact rows when [isCompact].
  const StatementGapsCard({super.key, required this.account, required this.gaps, required this.isCompact});

  /// The account with the gaps.
  final Account account;

  /// The account's gaps, oldest first.
  final List<StatementGap> gaps;

  /// Whether the card is narrow: the row buttons are then icon buttons.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final ({IconData icon, Color color}) severity = severityIcon(SuggestionSeverity.warning, getColorTheme(context));
    // What is missing, each kind once, in the order first met
    final String kinds = joinCardDetails(<String>[
      ...<String>{for (final StatementGap gap in gaps) AppL10n.tr(_kindKeys[gap.kind]!.kind)},
    ]);
    return AssistantGroupCard(
      icon: severity.icon,
      iconColor: severity.color,
      count: gaps.length,
      title: Text(account.fieldName.value),
      subtitle: kinds,
      isCompact: isCompact,
      textToCopy: () => groupAsPlainText(
        heading: <String>['${account.fieldName.value} (${gaps.length})', kinds],
        items: <String>[
          for (final StatementGap gap in gaps)
            joinCardDetails(<String>[AppL10n.tr(_kindKeys[gap.kind]!.kind), _detailsOf(gap)]),
        ],
      ),
      children: <Widget>[for (final StatementGap gap in gaps) _buildGapRow(gap)],
    );
  }

  /// Builds the row of [gap]: what is missing over from when to when and how many statements, and the button
  /// showing it in the account; clicking the row shows it too.
  Widget _buildGapRow(StatementGap gap) {
    final VoidCallback show = MenuEntry.toAccountTransaction(transaction: gap.transaction).onPressed;
    return SuggestionItemFrame(
      isCompact: isCompact,
      action: buildSuggestionActionButton(
        icon: ViewId.viewAccounts.getIconData(),
        label: AppL10n.tr(AppTranslationKeys.assistantShowInAccount),
        onPressed: show,
        isCompact: isCompact,
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
        title: Text(AppL10n.tr(_kindKeys[gap.kind]!.kind)),
        subtitle: Text(_detailsOf(gap)),
        onTap: show,
      ),
    );
  }

  /// Returns from when to when [gap] goes and how many statements it covers.
  String _detailsOf(StatementGap gap) => joinCardDetails(<String>[
    AppL10n.tr(
      AppTranslationKeys.assistantGapPeriod,
      params: <String, String>{'from': dateToString(gap.from), 'to': dateToString(gap.to)},
    ),
    AppL10n.tr(_kindKeys[gap.kind]!.count, params: <String, String>{'count': '${gap.missingStatements}'}),
  ]);
}
