import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/currency_helper.dart';
import 'package:money/helpers/date_helper.dart';
import 'package:money/shared/domain/bookkeeping_rules_helper.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/helpers/menu_entry_model.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

const String _detailSeparator = ' · ';

/// Narrowest room in which a transfer pair shows its two sides side by side rather than stacked.
const double _sideBySideWidth = 700;

/// How far each side slides toward the other while the pair is joined.
const double _joinSlide = 12;

/// Length of the whole link animation: joining, a short hold, then collapsing.
const Duration _linkDuration = Duration(milliseconds: 1100);

/// Part of the animation in which the two sides join; the frame glows and the arrow becomes a link.
const Interval _joinInterval = Interval(0, 0.4, curve: Curves.easeOutBack);

/// Part of the animation in which the joined pair collapses and fades away.
const Interval _collapseInterval = Interval(0.6, 1, curve: Curves.easeInCubic);

/// Strength of the accent tint behind a joined pair.
const double _joinedTintAlpha = 0.14;

/// Animation progress past which the arrow shows as a link.
const double _linkIconThreshold = 0.5;

/// One unlinked transfer pair: the sending transaction, an arrow, then the receiving one, and a button that links
/// just this pair. Linking plays a short animation (the sides join into one, then the row folds away) before the
/// link is made as a pending edit.
class TransferPairTile extends StatefulWidget {
  /// Creates the tile of [pair].
  const TransferPairTile({super.key, required this.pair});

  /// The pair shown; its source is the sender, its related transaction the receiver.
  final Transfer pair;

  @override
  State<TransferPairTile> createState() => _TransferPairTileState();
}

class _TransferPairTileState extends State<TransferPairTile> with SingleTickerProviderStateMixin {
  late final Animation<double> _collapse = ReverseAnimation(
    CurvedAnimation(parent: _controller, curve: _collapseInterval),
  );
  late final AnimationController _controller = AnimationController(vsync: this, duration: _linkDuration);
  late final Animation<double> _join = CurvedAnimation(parent: _controller, curve: _joinInterval);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final Widget sender = _buildSide(context, widget.pair.source!);
    final Widget receiver = _buildSide(context, widget.pair.relatedTransaction!);
    return SizeTransition(
      sizeFactor: _collapse,
      child: FadeTransition(
        opacity: _collapse,
        child: AnimatedBuilder(
          animation: _join,
          builder: (BuildContext _, Widget? _) {
            final double joined = _join.value.clamp(0, 1);
            final Color frameColor = Color.lerp(colors.outlineVariant, colors.primary, joined)!;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: SizeForPadding.large, vertical: SizeForPadding.small),
              padding: const EdgeInsets.only(right: SizeForPadding.normal),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: _joinedTintAlpha * joined),
                border: Border.all(color: frameColor, width: 1 + joined),
                borderRadius: BorderRadius.circular(SizeForRadius.normal),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext _, BoxConstraints constraints) =>
                          _buildSides(sender, receiver, constraints.maxWidth >= _sideBySideWidth, colors.primary),
                    ),
                  ),
                  MyButton(
                    text: AppL10n.tr(AppTranslationKeys.assistantLinkPair),
                    icon: CupertinoIcons.link,
                    onPressed: _controller.isAnimating ? null : _link,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Builds the arrow between the sides, pointing [direction]; it turns into a link as the pair joins.
  Widget _buildArrow(IconData direction, Color color) {
    final bool isLinked = _join.value >= _linkIconThreshold;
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
      leading: Text(dateToString(t.fieldDateTime.value)),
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
      trailing: Text(
        getAmountAsStringUsingCurrency(t.fieldAmount.value.asDouble(), iso4217code: t.currency),
        style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      onTap: () => MenuEntry.toTransactions(transactionId: t.uniqueId).onPressed(),
    );
  }

  /// Lays out [sender], the arrow and [receiver] side by side when [isWide], else stacked; as the pair joins, the
  /// sides slide toward the arrow.
  Widget _buildSides(Widget sender, Widget receiver, bool isWide, Color arrowColor) {
    final double slide = _joinSlide * _join.value;
    return isWide
        ? Row(
            children: <Widget>[
              Expanded(
                child: Transform.translate(offset: Offset(slide, 0), child: sender),
              ),
              _buildArrow(CupertinoIcons.arrow_right, arrowColor),
              Expanded(
                child: Transform.translate(offset: Offset(-slide, 0), child: receiver),
              ),
            ],
          )
        : Column(
            children: <Widget>[
              Transform.translate(offset: Offset(0, slide), child: sender),
              _buildArrow(CupertinoIcons.arrow_down, arrowColor),
              Transform.translate(offset: Offset(0, -slide), child: receiver),
            ],
          );
  }

  /// Plays the link animation, unless the platform asks for reduced motion, then links the pair. If the link could
  /// not be made, the row comes back.
  Future<void> _link() async {
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _controller.forward();
    }
    if (!mounted) {
      return;
    }
    if (linkTransferPairs(<Transfer>[widget.pair]) == 0) {
      _controller.reset();
    }
  }
}
