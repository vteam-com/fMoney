import 'dart:async';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_apply_category_dialog.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_move_to_account_dialog.dart';
import 'package:money/views/home/ai/suggestions/transfer_pair_tile_widget.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

const int _maxRows = 20;
const String _detailSeparator = ' · ';
const String _typeArrow = ' → ';

const double _arrowSize = 24;
const double _halfTurn = 0.5;

/// Width of the sending-account column of a transfer card's header, so the arrows of all transfer cards line up.
const double _senderColumnWidth = 320;

/// Largest share of a narrow header the sending-account column may take.
const double _senderColumnMaxShare = 0.45;

/// Width of the count chip, the same on every card so the subjects line up.
const double _countChipWidth = 64;

/// Translation keys of the summary, the explanation and the fix caption of each kind of suggestion.
const Map<SuggestionKind, ({String summary, String explanation, String fix})> _textKeys =
    <SuggestionKind, ({String summary, String explanation, String fix})>{
      SuggestionKind.wealthMovement: (
        summary: AppTranslationKeys.assistantWealthMovementSummary,
        explanation: AppTranslationKeys.assistantWealthMovementExplanation,
        fix: AppTranslationKeys.assistantMoveToAccount,
      ),
      SuggestionKind.unlinkedTransfer: (
        summary: AppTranslationKeys.assistantUnlinkedTransferSummary,
        explanation: AppTranslationKeys.assistantUnlinkedTransferExplanation,
        fix: AppTranslationKeys.assistantLinkAsTransfers,
      ),
      SuggestionKind.uncategorized: (
        summary: AppTranslationKeys.assistantUncategorizedSummary,
        explanation: AppTranslationKeys.assistantUncategorizedExplanation,
        fix: AppTranslationKeys.assistantApplyCategory,
      ),
      SuggestionKind.parentlessCategory: (
        summary: AppTranslationKeys.assistantParentlessCategorySummary,
        explanation: AppTranslationKeys.assistantParentlessCategoryExplanation,
        fix: AppTranslationKeys.assistantAttachToParent,
      ),
      SuggestionKind.untypedCategory: (
        summary: AppTranslationKeys.assistantUntypedCategorySummary,
        explanation: AppTranslationKeys.assistantUntypedCategoryExplanation,
        fix: AppTranslationKeys.assistantSetTypes,
      ),
      SuggestionKind.danglingTransfer: (
        summary: AppTranslationKeys.assistantDanglingTransferSummary,
        explanation: AppTranslationKeys.assistantDanglingTransferExplanation,
        fix: AppTranslationKeys.assistantMakeRegular,
      ),
    };

/// One bookkeeping suggestion: what looks wrong and why, the transactions or categories involved, a fix and a way
/// to dismiss it.
class BookkeepingSuggestionCard extends StatefulWidget {
  /// Creates the card for [suggestion].
  const BookkeepingSuggestionCard({super.key, required this.suggestion});

  /// What the card shows.
  final BookkeepingSuggestion suggestion;

  @override
  State<BookkeepingSuggestionCard> createState() => _BookkeepingSuggestionCardState();
}

class _BookkeepingSuggestionCardState extends State<BookkeepingSuggestionCard> {
  /// Opens and closes the card; its arrow follows it.
  final ExpansibleController _expansion = ExpansibleController();
  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final bool isWarning = suggestion.severity == SuggestionSeverity.warning;
    final bool showsCategories = suggestion.categories.isNotEmpty;
    final bool showsPairs = suggestion.pairs.isNotEmpty;
    final int hiddenRows =
        (showsCategories
                ? suggestion.categories
                : showsPairs
                ? suggestion.pairs
                : suggestion.transactions)
            .length -
        _maxRows;
    return Card(
      child: ExpansionTile(
        controller: _expansion,
        tilePadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
        leading: Icon(
          isWarning ? CupertinoIcons.exclamationmark_triangle : CupertinoIcons.lightbulb,
          color: isWarning ? colors.error : colors.primary,
        ),
        title: _buildTitle(context),
        // The amount sits right of the title, over the amounts of the rows, then the arrow
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(_formatAmount(suggestion.amount, _currency)),
            gapNormal(),
            ListenableBuilder(
              listenable: _expansion,
              builder: (BuildContext _, Widget? _) => AnimatedRotation(
                turns: _expansion.isExpanded ? _halfTurn : 0,
                duration: kThemeAnimationDuration,
                child: const Icon(CupertinoIcons.chevron_down, size: _arrowSize),
              ),
            ),
          ],
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.symmetric(vertical: SizeForPadding.normal),
        children: <Widget>[
          _padded(Text(_explanation())),
          gapNormal(),
          if (showsCategories)
            for (final Category category in suggestion.categories.take(_maxRows)) _buildCategoryRow(category)
          else if (showsPairs)
            for (final Transfer pair in suggestion.pairs.take(_maxRows))
              TransferPairTile(key: ValueKey<int>(pair.source!.uniqueId), pair: pair)
          else
            for (final Transaction t in suggestion.transactions.take(_maxRows)) _buildTransactionRow(t),
          if (hiddenRows > 0)
            _padded(
              Text(AppL10n.tr(AppTranslationKeys.assistantMoreRows, params: <String, String>{'count': '$hiddenRows'})),
            ),
          _padded(
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: SizeForPadding.normal,
              children: <Widget>[
                MyButton(
                  text: AppL10n.tr(AppTranslationKeys.assistantDismiss),
                  onPressed: () => unawaited(BookkeepingAdvisor.instance.dismiss(suggestion)),
                ),
                MyButton(text: _fixLabel(), onPressed: () => _fix(context), isPrimary: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The suggestion shown.
  BookkeepingSuggestion get suggestion => widget.suggestion;

  /// Makes the change the suggestion proposes, as pending edits.
  void _applyFix() {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
      case SuggestionKind.uncategorized:
        break; // they need a choice: see [showMoveToAccountDialog] and [showApplyCategoryDialog]
      case SuggestionKind.unlinkedTransfer:
        linkTransferPairs(suggestion.pairs);
      case SuggestionKind.parentlessCategory:
        attachToParents(suggestion.categories);
      case SuggestionKind.untypedCategory:
        applyCategoryTypes(suggestion.categories, suggestion.suggestedTypes);
      case SuggestionKind.danglingTransfer:
        makeRegularTransactions(suggestion.transactions);
    }
  }

  /// Builds the row of [category], with its suggested type when it has one; clicking it shows the category.
  Widget _buildCategoryRow(Category category) {
    final CategoryType? type = suggestion.suggestedTypes[category.uniqueId];
    final int count = suggestion.transactions.where((Transaction t) => t.categoryId == category.uniqueId).length;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
      title: Row(
        children: <Widget>[
          Expanded(child: buildCategoryColorAndNameWidget(category)),
          if (type != null) Text('$_typeArrow${type.asString()}'),
        ],
      ),
      subtitle: Text(
        AppL10n.tr(AppTranslationKeys.assistantCategoryTransactionCount, params: <String, String>{'count': '$count'}),
      ),
      onTap: () => unawaited(
        PreferenceController.to.jumpToView(viewId: ViewId.viewCategories, selectedId: category.uniqueId),
      ),
    );
  }

  /// Builds the header: a count chip of fixed width, then the subject (the category in its color, the category
  /// branch or the accounts) over a line saying what kind of suggestion it is.
  Widget _buildTitle(BuildContext context) {
    final String summary = AppL10n.tr(_textKeys[suggestion.kind]!.summary);
    final Category? category = suggestion.suggestedCategory;
    final Widget? subject = suggestion.pairs.isNotEmpty
        ? _buildTransferSubject(context)
        : category != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[buildCategoryColorWidget(category), gapNormal(), buildCategoryNameWidget(category)],
          )
        : suggestion.subject.isNotEmpty
        ? Text(suggestion.subject)
        : null;
    return Row(
      children: <Widget>[
        Container(
          width: _countChipWidth,
          padding: const EdgeInsets.symmetric(vertical: SizeForPadding.nano),
          alignment: Alignment.center,
          decoration: ShapeDecoration(color: getColorTheme(context).secondaryContainer, shape: const StadiumBorder()),
          child: Text(getIntAsText(_count), style: getTextTheme(context).labelLarge),
        ),
        gapHuge(),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              subject ?? Text(summary),
              if (subject != null)
                Text(
                  summary,
                  style: getTextTheme(
                    context,
                  ).bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Builds the row of [t]; clicking it shows the transaction in the Transactions view.
  Widget _buildTransactionRow(Transaction t) {
    return ListTile(
      dense: true,
      leading: Text(dateToString(t.fieldDateTime.value)),
      title: Text(t.getPayeeOrTransferCaption()),
      subtitle: Text('${t.accountName}$_detailSeparator${t.categoryName}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
      // Room for the header's arrow keeps the amounts under the header's amount
      trailing: Padding(
        padding: const EdgeInsets.only(right: SizeForPadding.normal + _arrowSize),
        child: Text(_formatAmount(t.fieldAmount.value.asDouble(), t.currency)),
      ),
      onTap: () => MenuEntry.toTransactions(transactionId: t.uniqueId).onPressed(),
    );
  }

  /// Builds the subject of a transfer card as columns: the sending account in a column of fixed width, the arrow,
  /// then the receiving account, so the arrows of all transfer cards line up and each side reads at a glance.
  Widget _buildTransferSubject(BuildContext context) {
    final Transfer first = suggestion.pairs.first;
    return LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) => Row(
        children: <Widget>[
          SizedBox(
            width: min(_senderColumnWidth, constraints.maxWidth * _senderColumnMaxShare),
            child: Text(first.source!.accountName, overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.normal),
            child: Icon(CupertinoIcons.arrow_right, color: getColorTheme(context).primary),
          ),
          Expanded(child: Text(first.relatedTransaction!.accountName, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  /// What the suggestion counts: transfer pairs, categories, or else transactions.
  int get _count => suggestion.kind == SuggestionKind.unlinkedTransfer
      ? suggestion.pairs.length
      : suggestion.categories.isNotEmpty
      ? suggestion.categories.length
      : suggestion.transactions.length;

  /// Currency of the suggestion's amounts: that of its first transaction.
  String get _currency => suggestion.transactions.firstOrNull?.currency ?? Constants.defaultCurrency;

  /// Returns why the suggestion matters and what fixing it means.
  String _explanation() => AppL10n.tr(_textKeys[suggestion.kind]!.explanation);

  /// Applies the fix of the suggestion after the user confirms it, or picks what the fix needs.
  void _fix(BuildContext context) {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        showMoveToAccountDialog(context, suggestion);
        return;
      case SuggestionKind.uncategorized:
        showApplyCategoryDialog(context, suggestion);
        return;
      case SuggestionKind.unlinkedTransfer:
      case SuggestionKind.parentlessCategory:
      case SuggestionKind.untypedCategory:
      case SuggestionKind.danglingTransfer:
        break;
    }
    showConfirmationDialog(
      context: context,
      title: _fixLabel(),
      question: suggestion.kind == SuggestionKind.unlinkedTransfer
          ? AppL10n.tr(
              AppTranslationKeys.assistantLinkAsTransfersQuestion,
              params: <String, String>{'count': '$_count'},
            )
          : AppL10n.tr(
              AppTranslationKeys.assistantApplyFixQuestion,
              params: <String, String>{'fix': _fixLabel(), 'count': '$_count'},
            ),
      buttonText: _fixLabel(),
      onConfirmation: _applyFix,
    );
  }

  /// Returns the caption of the fix button.
  String _fixLabel() => AppL10n.tr(_textKeys[suggestion.kind]!.fix);

  /// Formats [amount] in [currency].
  String _formatAmount(double amount, String currency) => getAmountAsStringUsingCurrency(amount, iso4217code: currency);

  /// Indents [child] like the rows, so the text lines up with them.
  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
    child: child,
  );
}
