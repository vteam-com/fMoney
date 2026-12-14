import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/data_abstract_interface.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/views/home/ai/suggestions/suggestion_apply_all_controller.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/widgets_domain/field_widgets_helper.dart';

const String _detailSeparator = ' · ';

/// Narrowest room in which a transfer pair shows its two sides side by side rather than stacked.
const double _sideBySideWidth = 700;

/// How far each side slides toward the other while the pair is joined.
const double _joinSlide = 12;

/// Animation progress past which the arrow shows as a link.
const double _linkIconThreshold = 0.5;

/// One unlinked transfer pair: the sending transaction, an arrow, then the receiving one, and a button that links
/// just this pair. Linking plays a short animation (the sides join into one, then the row folds away) before the
/// link is made as a pending edit.
class TransferPairTile extends StatelessWidget {
  /// Creates the tile of [pair], linked in [data]; [applyAll] plays its animation when every pair of the card is
  /// linked at once.
  const TransferPairTile({
    super.key,
    required this.pair,
    required this.data,
    required this.applyAll,
    this.isCompact = false,
  });

  /// Plays the link animation when every pair of the card is linked at once.
  final SuggestionApplyAllController applyAll;

  /// The data the pair is linked in.
  final DataAbstract data;

  /// Whether the card is narrow, where the link button shows only its icon.
  final bool isCompact;

  /// The pair shown; its source is the sender, its related transaction the receiver.
  final Transfer pair;
  @override
  Widget build(BuildContext context) {
    final Color arrowColor = getColorTheme(context).primary;
    final Widget sender = _buildSide(context, pair.source!);
    final Widget receiver = _buildSide(context, pair.relatedTransaction!);
    return SuggestionItemTile(
      actionLabel: AppL10n.tr(AppTranslationKeys.assistantLinkPair),
      actionIcon: CupertinoIcons.link,
      applyAll: applyAll,
      isCompact: isCompact,
      fix: () async =>
          () => linkTransferPairs(<Transfer>[pair], data) > 0,
      builder: (BuildContext _, Animation<double> progress) => LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) =>
            _buildSides(sender, receiver, constraints.maxWidth >= _sideBySideWidth, arrowColor, progress.value),
      ),
    );
  }

  /// Builds the arrow between the sides, pointing [direction]; it turns into a link once [joined] passes halfway.
  Widget _buildArrow(IconData direction, Color color, double joined) {
    final bool isLinked = joined >= _linkIconThreshold;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: DurationInMs.normal),
      transitionBuilder: (Widget child, Animation<double> animation) => ScaleTransition(scale: animation, child: child),
      child: Icon(
        isLinked ? CupertinoIcons.link : direction,
        key: ValueKey<bool>(isLinked),
        color: color,
      ),
    );
  }

  /// Builds one side, leading with what the user reads first: the account (and category, if any) and a large
  /// amount, then the date and payee; clicking it shows the transaction in the Transactions view.
  Widget _buildSide(BuildContext context, Transaction t) {
    final TextTheme text = getTextTheme(context);
    final String category = t.categoryName;
    return ListTile(
      dense: true,
      leading: Text(dateToString(t.fieldDateTime.value), style: const TextStyle(fontFeatures: tabularFigures)),
      title: Text.rich(
        TextSpan(
          text: t.accountName,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          children: <InlineSpan>[
            if (category.isNotEmpty) TextSpan(text: '$_detailSeparator$category', style: text.bodyMedium),
          ],
        ),
      ),
      subtitle: Text(
        t.getPayeeOrTransferCaption(),
        style: text.bodySmall?.copyWith(color: getColorTheme(context).onSurfaceVariant),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
      trailing: buildFieldWidgetForAmount(
        value: t.fieldAmount.value.asDouble(),
        currency: t.currency,
        style: suggestionAmountStyle(context),
      ),
      onTap: () => MenuEntry.toTransactions(transactionId: t.uniqueId).onPressed(),
    );
  }

  /// Lays out [sender], the arrow and [receiver] side by side when [isWide], else stacked; as the pair joins
  /// ([joined] goes from 0 to 1), the sides slide toward the arrow.
  Widget _buildSides(Widget sender, Widget receiver, bool isWide, Color arrowColor, double joined) {
    final double slide = _joinSlide * joined;
    return isWide
        ? Row(
            children: <Widget>[
              Expanded(
                child: Transform.translate(offset: Offset(slide, 0), child: sender),
              ),
              _buildArrow(CupertinoIcons.arrow_right, arrowColor, joined),
              Expanded(
                child: Transform.translate(offset: Offset(-slide, 0), child: receiver),
              ),
            ],
          )
        : Column(
            children: <Widget>[
              Transform.translate(offset: Offset(0, slide), child: sender),
              _buildArrow(CupertinoIcons.arrow_down, arrowColor, joined),
              Transform.translate(offset: Offset(0, -slide), child: receiver),
            ],
          );
  }
}
