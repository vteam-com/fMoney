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
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/bookkeeping_shared_helper.dart';
import 'package:money/shared/domain/bookkeeping_suggestion_model.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/suggestion_kind_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_destination_rules_helper.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/entity_widgets/category_widgets_helper.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/assistant_group_card_widget.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_apply_category_dialog.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_move_to_account_dialog.dart';
import 'package:money/views/home/ai/suggestions/suggestion_apply_all_controller.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/views/home/ai/suggestions/transfer_pair_tile_widget.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/list/list_item_card.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const int _maxRows = 20;
const String _typeArrow = ' → ';

/// Length of the animation that folds a dismissed card away.
const Duration _dismissDuration = Duration(milliseconds: DurationInMs.normal);

/// Width of the sending-account column of a transfer card's header, so the arrows of all transfer cards line up.
const double _senderColumnWidth = 320;

/// Largest share of a narrow header the sending-account column may take.
const double _senderColumnMaxShare = 0.45;

/// Translation keys of the summary, the explanation, the caption of the fix of all the items and that of the fix of
/// one item, with the icon of the latter, for each kind of suggestion.
const Map<SuggestionKind, ({String summary, String explanation, String fix, String fixOne, IconData fixOneIcon})>
_textKeys = <SuggestionKind, ({String summary, String explanation, String fix, String fixOne, IconData fixOneIcon})>{
  SuggestionKind.wealthMovement: (
    summary: AppTranslationKeys.assistantWealthMovementSummary,
    explanation: AppTranslationKeys.assistantWealthMovementExplanation,
    fix: AppTranslationKeys.assistantMoveToAccount,
    fixOne: AppTranslationKeys.assistantMoveOne,
    fixOneIcon: CupertinoIcons.tray_arrow_down,
  ),
  SuggestionKind.unlinkedTransfer: (
    summary: AppTranslationKeys.assistantUnlinkedTransferSummary,
    explanation: AppTranslationKeys.assistantUnlinkedTransferExplanation,
    fix: AppTranslationKeys.assistantLinkAsTransfers,
    fixOne: AppTranslationKeys.assistantLinkPair,
    fixOneIcon: CupertinoIcons.link,
  ),
  SuggestionKind.uncategorized: (
    summary: AppTranslationKeys.assistantUncategorizedSummary,
    explanation: AppTranslationKeys.assistantUncategorizedExplanation,
    fix: AppTranslationKeys.assistantApplyCategory,
    fixOne: AppTranslationKeys.apply,
    fixOneIcon: CupertinoIcons.tag,
  ),
  SuggestionKind.parentlessCategory: (
    summary: AppTranslationKeys.assistantParentlessCategorySummary,
    explanation: AppTranslationKeys.assistantParentlessCategoryExplanation,
    fix: AppTranslationKeys.assistantAttachToParent,
    fixOne: AppTranslationKeys.assistantAttachOne,
    fixOneIcon: CupertinoIcons.arrow_turn_down_right,
  ),
  SuggestionKind.untypedCategory: (
    summary: AppTranslationKeys.assistantUntypedCategorySummary,
    explanation: AppTranslationKeys.assistantUntypedCategoryExplanation,
    fix: AppTranslationKeys.assistantSetTypes,
    fixOne: AppTranslationKeys.assistantSetTypeOne,
    fixOneIcon: CupertinoIcons.plus_slash_minus,
  ),
  SuggestionKind.danglingTransfer: (
    summary: AppTranslationKeys.assistantDanglingTransferSummary,
    explanation: AppTranslationKeys.assistantDanglingTransferExplanation,
    fix: AppTranslationKeys.assistantMakeRegular,
    fixOne: AppTranslationKeys.assistantMakeRegularOne,
    fixOneIcon: CupertinoIcons.scissors,
  ),
  SuggestionKind.usualTransfer: (
    summary: AppTranslationKeys.assistantUsualTransferSummary,
    explanation: AppTranslationKeys.assistantUsualTransferExplanation,
    fix: AppTranslationKeys.assistantMoveToAccount,
    fixOne: AppTranslationKeys.assistantMoveOne,
    fixOneIcon: CupertinoIcons.arrow_right_arrow_left,
  ),
  SuggestionKind.misdirectedTransfer: (
    summary: AppTranslationKeys.assistantMisdirectedTransferSummary,
    explanation: AppTranslationKeys.assistantMisdirectedTransferExplanation,
    fix: AppTranslationKeys.assistantChangeTransferAccounts,
    fixOne: AppTranslationKeys.assistantChangeTransferAccountOne,
    fixOneIcon: CupertinoIcons.arrow_right_arrow_left,
  ),
  SuggestionKind.cardPayment: (
    summary: AppTranslationKeys.assistantCardPaymentSummary,
    explanation: AppTranslationKeys.assistantCardPaymentExplanation,
    fix: AppTranslationKeys.assistantRecordCardPayments,
    fixOne: AppTranslationKeys.assistantRecordCardPaymentOne,
    fixOneIcon: CupertinoIcons.creditcard,
  ),
  SuggestionKind.cardBalanceTransfer: (
    summary: AppTranslationKeys.assistantCardBalanceTransferSummary,
    explanation: AppTranslationKeys.assistantCardBalanceTransferExplanation,
    fix: AppTranslationKeys.assistantRecordBalanceTransfer,
    fixOne: AppTranslationKeys.assistantRecordCardPaymentOne,
    fixOneIcon: CupertinoIcons.arrow_right_arrow_left,
  ),
  SuggestionKind.duplicateImport: (
    summary: AppTranslationKeys.assistantDuplicateImportSummary,
    explanation: AppTranslationKeys.assistantDuplicateImportExplanation,
    fix: AppTranslationKeys.assistantDeleteCopies,
    fixOne: AppTranslationKeys.delete,
    fixOneIcon: CupertinoIcons.trash,
  ),
};

/// Kinds whose fix needs a choice (an account or a category) rather than a confirmation.
const Set<SuggestionKind> _kindsFixedByChoice = <SuggestionKind>{
  SuggestionKind.wealthMovement,
  SuggestionKind.uncategorized,
  SuggestionKind.usualTransfer,
};

/// One line of a row's details: [text], led by [icon] in [color] when given.
typedef _DetailLine = ({IconData? icon, Color? color, String text});

/// One bookkeeping suggestion: what looks wrong and why, the transactions or categories involved, a fix and a way
/// to dismiss it.
class BookkeepingSuggestionCard extends StatefulWidget {
  /// Creates the card for [suggestion], whose fixes are made in [data]; [isCompact] lays it out for a narrow room.
  const BookkeepingSuggestionCard({super.key, required this.suggestion, required this.data, required this.isCompact});

  /// The data the fixes are made in.
  final DataAbstract data;

  /// Whether the card is narrow: its columns shrink and its row buttons are icon buttons.
  final bool isCompact;

  /// What the card shows.
  final BookkeepingSuggestion suggestion;

  @override
  State<BookkeepingSuggestionCard> createState() => _BookkeepingSuggestionCardState();
}

class _BookkeepingSuggestionCardState extends State<BookkeepingSuggestionCard> with SingleTickerProviderStateMixin {
  /// Plays the fix animation of every row when the fix is applied to all of them.
  final SuggestionApplyAllController _applyAll = SuggestionApplyAllController();

  /// Folds the card away when it is dismissed.
  late final AnimationController _dismissal = AnimationController(vsync: this, duration: _dismissDuration);

  /// How much of the card shows: all of it, until it is dismissed.
  late final Animation<double> _shown = ReverseAnimation(
    CurvedAnimation(parent: _dismissal, curve: Curves.easeInCubic),
  );
  @override
  void dispose() {
    _applyAll.dispose();
    _dismissal.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(BookkeepingSuggestionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The card outlives its suggestion as items are fixed; a new one has not been dismissed, so it shows in full
    if (oldWidget.suggestion.key != widget.suggestion.key) {
      _dismissal.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ({IconData icon, Color color}) severity = severityIcon(suggestion.severity, getColorTheme(context));
    final bool isCompact = widget.isCompact;
    final ({Widget title, String? subtitle}) header = _header(context);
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
    return SizeTransition(
      sizeFactor: _shown,
      child: FadeTransition(
        opacity: _shown,
        child: AssistantGroupCard(
          icon: severity.icon,
          iconColor: severity.color,
          count: _count,
          title: header.title,
          subtitle: header.subtitle,
          isCompact: isCompact,
          // The total adds up amounts in and out, so it is not colored as money in or out
          amount: Text(
            _formatAmount(suggestion.amount, _currency),
            style: suggestionAmountStyle(context)?.copyWith(fontFeatures: tabularFigures),
          ),
          textToCopy: _asPlainText,
          actions: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[_applyAll, _dismissal]),
            builder: (BuildContext _, Widget? _) {
              final bool isBusy = _applyAll.isBusy || _dismissal.isAnimating;
              return OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: SizeForPadding.normal,
                children: <Widget>[
                  MyButton(
                    text: AppL10n.tr(AppTranslationKeys.assistantDismiss),
                    onPressed: isBusy ? null : () => unawaited(_dismiss()),
                  ),
                  MyButton(
                    text: _fixLabel(),
                    onPressed: isBusy ? null : () => unawaited(_fixAll()),
                    isPrimary: true,
                  ),
                ],
              );
            },
          ),
          children: <Widget>[
            _padded(Text(_explanation())),
            gapNormal(),
            if (showsCategories)
              for (final Category category in suggestion.categories.take(_maxRows))
                _buildCategoryRow(category, isCompact: isCompact)
            else if (showsPairs)
              for (final Transfer pair in suggestion.pairs.take(_maxRows))
                TransferPairTile(
                  key: ValueKey<int>(pair.source!.uniqueId),
                  pair: pair,
                  data: widget.data,
                  applyAll: _applyAll,
                  isCompact: isCompact,
                )
            else
              for (final Transaction t in suggestion.transactions.take(_maxRows))
                _buildTransactionRow(t, isCompact: isCompact, details: _detailsOf(t)),
            if (hiddenRows > 0)
              _padded(
                Text(
                  AppL10n.tr(
                    AppTranslationKeys.assistantMoreRows,
                    params: <String, String>{'count': '$hiddenRows'},
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The suggestion shown.
  BookkeepingSuggestion get suggestion => widget.suggestion;

  /// Makes the change the suggestion proposes to all its items, as pending edits.
  void _applyFix() {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
      case SuggestionKind.uncategorized:
      case SuggestionKind.usualTransfer:
        break; // they need a choice: see [_chooseFixOf]
      case SuggestionKind.unlinkedTransfer:
        linkTransferPairs(suggestion.pairs, widget.data);
      case SuggestionKind.parentlessCategory:
        attachToParents(suggestion.categories, widget.data);
      case SuggestionKind.untypedCategory:
        applyCategoryTypes(suggestion.categories, suggestion.suggestedTypes, widget.data);
      case SuggestionKind.danglingTransfer:
        makeRegularTransactions(suggestion.transactions, widget.data);
      case SuggestionKind.misdirectedTransfer:
        redirectTransfers(suggestion.transactions, suggestion.suggestedAccount!, widget.data);
      case SuggestionKind.cardPayment:
        moveTransactionsToAccount(suggestion.transactions, suggestion.suggestedAccount!, widget.data);
      case SuggestionKind.cardBalanceTransfer:
        _recordBalanceTransfer();
      case SuggestionKind.duplicateImport:
        deleteTransactions(suggestion.transactions, widget.data);
    }
  }

  /// Returns the whole suggestion as plain text to share: what the card says and all its items, also those past the
  /// last row shown.
  String _asPlainText() {
    final String summary = AppL10n.tr(_textKeys[suggestion.kind]!.summary);
    final Transfer? firstPair = suggestion.pairs.firstOrNull;
    final String subject = firstPair != null
        ? '${firstPair.source!.accountName}$_typeArrow${firstPair.relatedTransaction!.accountName}'
        : suggestion.suggestedCategory?.name ?? suggestion.subject;
    final String total = joinCardDetails(<String>['($_count)', _formatAmount(suggestion.amount, _currency)]);
    return groupAsPlainText(
      heading: <String>[
        '${subject.isEmpty ? summary : subject} $total',
        if (subject.isNotEmpty) summary,
        _explanation(),
      ],
      items: suggestion.categories.isNotEmpty
          ? suggestion.categories.map(_categoryAsPlainText).toList()
          : suggestion.pairs.isNotEmpty
          ? <String>[
              for (final Transfer pair in suggestion.pairs)
                '${_transactionAsPlainText(pair.source!)}$_typeArrow'
                    '${_transactionAsPlainText(pair.relatedTransaction!)}',
            ]
          : suggestion.transactions.map(_transactionAsPlainText).toList(),
    );
  }

  /// Builds the row of [category], with its suggested type when it has one and a button that fixes just it,
  /// compact on a narrow card ([isCompact]); clicking it shows the category.
  Widget _buildCategoryRow(Category category, {required bool isCompact}) {
    final CategoryType? type = suggestion.suggestedTypes[category.uniqueId];
    return _buildItemTile(
      key: ValueKey<int>(category.uniqueId),
      isCompact: isCompact,
      fix: () async => _edit(
        () => suggestion.kind == SuggestionKind.untypedCategory
            ? applyCategoryTypes(<Category>[category], suggestion.suggestedTypes, widget.data)
            : attachToParents(<Category>[category], widget.data),
      ),
      content: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
        title: Row(
          children: <Widget>[
            Expanded(child: buildCategoryColorAndNameWidget(category)),
            if (type != null) Text('$_typeArrow${type.asString()}'),
          ],
        ),
        subtitle: Text(_transactionCountOf(category)),
        onTap: () => MenuEntry.toCategory(category: category).onPressed(),
      ),
    );
  }

  /// Builds one [line] of a row's details.
  Widget _buildDetailLine(_DetailLine line) => line.icon == null
      ? Text(line.text)
      : Row(
          spacing: SizeForPadding.normal,
          children: <Widget>[
            Icon(line.icon, size: SizeForIcon.small, color: line.color),
            Expanded(child: Text(line.text)),
          ],
        );

  /// Builds the row of one item showing [content], with the button that fixes just this item through [fix] and,
  /// when given, [trailing] before it; compact on a narrow card ([isCompact]).
  Widget _buildItemTile({
    required Key key,
    required Widget content,
    required SuggestionFix fix,
    required bool isCompact,
    Widget? trailing,
  }) {
    return SuggestionItemTile(
      key: key,
      actionLabel: AppL10n.tr(_textKeys[suggestion.kind]!.fixOne),
      actionIcon: _textKeys[suggestion.kind]!.fixOneIcon,
      applyAll: _applyAll,
      fix: fix,
      isCompact: isCompact,
      builder: (BuildContext _, Animation<double> _) => content,
      trailing: trailing,
    );
  }

  /// Builds the row of [t], with a button that fixes just it, compact on a narrow card ([isCompact]); clicking it
  /// shows the transaction in the Transactions view. [details], when given, replace its title and subtitle.
  Widget _buildTransactionRow(
    Transaction t, {
    required bool isCompact,
    ({String title, List<_DetailLine> lines})? details,
  }) {
    final String date = dateToString(t.fieldDateTime.value);
    final String accountAndCategory = joinCardDetails(<String>[t.accountName, t.categoryName]);
    return _buildItemTile(
      key: ValueKey<int>(t.uniqueId),
      isCompact: isCompact,
      fix: () => _chooseFixOf(<Transaction>[t]),
      content: ListTile(
        dense: true,
        // On a narrow card the date joins the details, leaving the payee the width; elsewhere it leads the row
        leading: isCompact ? null : Text(date, style: suggestionDateStyle(context)),
        title: Text(details?.title ?? t.getPayeeOrTransferCaption()),
        subtitle: details == null
            ? Text(isCompact ? joinCardDetails(<String>[date, accountAndCategory]) : accountAndCategory)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[if (isCompact) Text(date), ...details.lines.map(_buildDetailLine)],
              ),
        contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
        onTap: () => MenuEntry.toTransactions(transactionId: t.uniqueId).onPressed(),
      ),
      trailing: buildFieldWidgetForAmount(
        value: t.fieldAmount.value.asDouble(),
        currency: t.currency,
        style: suggestionAmountStyle(context),
      ),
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

  /// Returns [category] as one line of text: its name, its suggested type if any, and its count of transactions.
  String _categoryAsPlainText(Category category) {
    final CategoryType? type = suggestion.suggestedTypes[category.uniqueId];
    return joinCardDetails(<String>[
      if (type == null) category.name else '${category.name}$_typeArrow${type.asString()}',
      _transactionCountOf(category),
    ]);
  }

  /// Asks what fixing [transactions] needs (the account to move them to; the category to give them, when [isAll])
  /// and returns the edit, or null when the user cancels. One row takes the suggested category, or the only account
  /// its transfers went to, in one click.
  Future<SuggestionEdit?> _chooseFixOf(List<Transaction> transactions, {bool isAll = false}) async {
    switch (suggestion.kind) {
      case SuggestionKind.wealthMovement:
        final Account? account = await showMoveToAccountDialog(context, suggestion, transactions.length, widget.data);
        // Those already in the account are left as they are; when none moved, the row comes back
        return account == null ? null : () => moveTransactionsToAccount(transactions, account, widget.data) > 0;
      case SuggestionKind.usualTransfer:
        final Account? only = suggestion.suggestedAccount;
        final Account? account = !isAll && only != null
            ? only
            : await showMoveToAccountDialog(context, suggestion, transactions.length, widget.data);
        return account == null ? null : () => moveTransactionsToAccount(transactions, account, widget.data) > 0;
      case SuggestionKind.uncategorized:
        final Category? category = isAll
            ? await showApplyCategoryDialog(context, suggestion, transactions.length, widget.data)
            : suggestion.suggestedCategory;
        return category == null ? null : _edit(() => applyCategory(transactions, category, widget.data));
      case SuggestionKind.danglingTransfer:
        return _edit(() => makeRegularTransactions(transactions, widget.data));
      case SuggestionKind.misdirectedTransfer:
        // The statements tell which account each transfer belongs to, so there is nothing to choose
        return _edit(() => redirectTransfers(transactions, suggestion.suggestedAccount!, widget.data));
      case SuggestionKind.cardPayment:
        // The card's balance tells which card each payment pays, so there is nothing to choose
        return () => moveTransactionsToAccount(transactions, suggestion.suggestedAccount!, widget.data) > 0;
      case SuggestionKind.cardBalanceTransfer:
        // The payment only shows the balance moved: the fix is the one transfer between the two cards
        return _edit(_recordBalanceTransfer);
      case SuggestionKind.duplicateImport:
        return _edit(() => deleteTransactions(transactions, widget.data));
      case SuggestionKind.unlinkedTransfer:
      case SuggestionKind.parentlessCategory:
      case SuggestionKind.untypedCategory:
        return null; // their rows are pairs and categories
    }
  }

  /// Asks the user to confirm the fix of all the items; returns the edit, or null when the user cancels.
  Future<SuggestionEdit?> _confirmFixOfAll() async {
    final bool isConfirmed = await showConfirmationDialog(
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
    );
    return isConfirmed ? _edit(_applyFix) : null;
  }

  /// What the suggestion counts: transfer pairs, categories, or else transactions.
  int get _count => suggestion.kind == SuggestionKind.unlinkedTransfer
      ? suggestion.pairs.length
      : suggestion.categories.isNotEmpty
      ? suggestion.categories.length
      : suggestion.transactions.length;

  /// Currency of the suggestion's amounts: that of its first transaction.
  String get _currency => suggestion.transactions.firstOrNull?.currency ?? Constants.defaultCurrency;

  /// Returns what the row of [t] shows in place of its payee, account and category; null when it shows those.
  ({String title, List<_DetailLine> lines})? _detailsOf(Transaction t) => _paymentsOfDayOf(t) ?? _otherSideOf(t);

  /// Folds the card away, unless the platform asks for reduced motion, then hides the suggestion it showed when
  /// clicked.
  Future<void> _dismiss() async {
    final BookkeepingSuggestion dismissed = suggestion;
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        await _dismissal.forward().orCancel;
      } on TickerCanceled {
        // The card went away, or its suggestion changed, mid-animation
      }
    }
    await BookkeepingAdvisor.instance.dismiss(dismissed);
  }

  /// Wraps [change], which always succeeds, as an edit.
  SuggestionEdit _edit(VoidCallback change) => () {
    change();
    return true;
  };

  /// Returns why the suggestion matters and what fixing it means, naming the payee and the cards of a misdirected
  /// transfer.
  String _explanation() {
    final Transaction? first = suggestion.transactions.firstOrNull;
    return AppL10n.tr(
      _textKeys[suggestion.kind]!.explanation,
      params: suggestion.kind == SuggestionKind.misdirectedTransfer && first != null
          ? <String, String>{
              'payee': suggestionTextOf(first),
              'from': first.relatedAccount?.fieldName.value ?? '',
              'to': suggestion.suggestedAccount?.fieldName.value ?? '',
            }
          : null,
    );
  }

  /// Fixes all the items of the suggestion: asks what the fix needs (a choice or a confirmation), plays the fix
  /// animation of every row, then makes the edit.
  Future<void> _fixAll() async {
    final SuggestionEdit? edit = _kindsFixedByChoice.contains(suggestion.kind)
        ? await _chooseFixOf(suggestion.transactions, isAll: true)
        : await _confirmFixOfAll();
    if (edit != null) {
      await _applyAll.run(edit);
    }
  }

  /// Returns the caption of the fix button.
  String _fixLabel() => AppL10n.tr(_textKeys[suggestion.kind]!.fix);

  /// Formats [amount] in [currency].
  String _formatAmount(double amount, String currency) => getAmountAsStringUsingCurrency(amount, iso4217code: currency);

  /// Returns the header's title, the subject (the category in its color, the category branch or the accounts), over
  /// a subtitle saying what kind of suggestion it is; with no subject, the kind is the title.
  ({Widget title, String? subtitle}) _header(BuildContext context) {
    final String summary = AppL10n.tr(_textKeys[suggestion.kind]!.summary);
    final Category? category = suggestion.suggestedCategory;
    final Widget? subject = suggestion.pairs.isNotEmpty
        ? _buildTransferSubject(context)
        : category != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            // The name gives way on a narrow card rather than overflow
            children: <Widget>[
              buildCategoryColorWidget(category),
              gapNormal(),
              Flexible(child: buildCategoryNameWidget(category)),
            ],
          )
        : suggestion.subject.isNotEmpty
        ? Text(suggestion.subject)
        : null;
    return subject == null ? (title: Text(summary), subtitle: null) : (title: subject, subtitle: summary);
  }

  /// For a missed transfer [t] whose account is told, the row showing both sides of the transfer to make: [t], with the
  /// category it will take when that changes, then the transaction of the other account it will be linked to, or that one will be added there; null otherwise.
  ({String title, List<_DetailLine> lines})? _otherSideOf(Transaction t) {
    final Account? account = suggestion.suggestedAccount;
    if (suggestion.kind != SuggestionKind.usualTransfer || account == null) {
      return null;
    }
    final Transaction? other = findOtherSideOf(t, account, widget.data);
    final Color color = getColorTheme(context).primary;
    final int? categoryId = usualTransferCategoryIdOf(t, account, widget.data.getTransactions());
    final String category = categoryId == null || categoryId == t.fieldCategoryId.value
        ? t.categoryName
        : '${t.categoryName}$_typeArrow${widget.data.getCategoryNameFromId(categoryId)}'.trim();
    return (
      title: t.getPayeeOrTransferCaption(),
      lines: <_DetailLine>[
        (icon: null, color: null, text: joinCardDetails(<String>[t.accountName, category])),
        if (other == null)
          (
            icon: CupertinoIcons.plus_circle,
            color: color,
            text: AppL10n.tr(
              AppTranslationKeys.assistantTransferSideAdded,
              params: <String, String>{
                'amount': _formatAmount(-t.amount, t.currency),
                'account': account.fieldName.value,
              },
            ),
          )
        else
          (
            icon: CupertinoIcons.link,
            color: color,
            text: joinCardDetails(<String>[
              account.fieldName.value,
              dateToString(other.fieldDateTime.value),
              _formatAmount(other.amount, other.currency),
              other.getPayeeOrTransferCaption(),
            ]),
          ),
      ],
    );
  }

  /// Indents [child] like the rows, so the text lines up with them.
  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
    child: child,
  );

  /// For a misdirected transfer [t], the row showing the two payments of its day to one card: the one that pays its
  /// statement and stays, then [t], which belongs to the suggested card; null for other kinds.
  ({String title, List<_DetailLine> lines})? _paymentsOfDayOf(Transaction t) {
    final Transaction? kept = suggestion.keptPayments[t.uniqueId];
    if (suggestion.kind != SuggestionKind.misdirectedTransfer || kept == null) {
      return null;
    }
    final ColorScheme colors = getColorTheme(context);
    return (
      title: AppL10n.tr(
        AppTranslationKeys.assistantMisdirectedTransferTwoPayments,
        params: <String, String>{'account': t.relatedAccount?.fieldName.value ?? ''},
      ),
      lines: <_DetailLine>[
        (
          icon: CupertinoIcons.checkmark_circle,
          color: colors.onSurfaceVariant,
          text: AppL10n.tr(
            AppTranslationKeys.assistantMisdirectedTransferKept,
            params: <String, String>{'amount': _formatAmount(kept.amount, kept.currency)},
          ),
        ),
        (
          icon: CupertinoIcons.arrow_right_circle_fill,
          color: colors.primary,
          text: AppL10n.tr(
            AppTranslationKeys.assistantMisdirectedTransferMoved,
            params: <String, String>{
              'amount': _formatAmount(t.amount, t.currency),
              'account': suggestion.suggestedAccount?.fieldName.value ?? '',
            },
          ),
        ),
      ],
    );
  }

  /// Records the transfer the suggestion gives, which pays off the balance left on the first of its cards with the
  /// one that replaced it.
  void _recordBalanceTransfer() {
    final ({DateTime date, double amount}) transfer = suggestion.transfer!;
    addTransfer(
      account: suggestion.accounts.first,
      from: suggestion.suggestedAccount!,
      amount: transfer.amount,
      date: transfer.date,
      data: widget.data,
    );
  }

  /// Returns [t] as text: its date, payee, account, category and amount, then the details its row shows, if any,
  /// each on an indented line.
  String _transactionAsPlainText(Transaction t) => <String>[
    joinCardDetails(<String>[
      dateToString(t.fieldDateTime.value),
      t.getPayeeOrTransferCaption(),
      t.accountName,
      t.categoryName,
      _formatAmount(t.amount, t.currency),
    ]),
    for (final _DetailLine line in _detailsOf(t)?.lines ?? const <_DetailLine>[])
      if (line.icon != null) '  ${line.text}',
  ].join('\n');

  /// Returns how many of the suggestion's transactions are in [category], as text.
  String _transactionCountOf(Category category) {
    final int count = suggestion.transactions
        .where((Transaction t) => t.fieldCategoryId.value == category.uniqueId)
        .length;
    return AppL10n.tr(
      AppTranslationKeys.assistantCategoryTransactionCount,
      params: <String, String>{'count': '$count'},
    );
  }
}
