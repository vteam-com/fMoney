import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/suggestion_severity_model.dart';
import 'package:money/views/home/ai/suggestions/suggestion_item_tile_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

/// Turn of the arrow of an open card: it points up.
const double _halfTurn = 0.5;

/// Width of the count chip, the same on every card so the titles line up.
const double _countChipWidth = 64;

/// Returns the icon of a group of findings of [severity], with its color in [colors]: a triangle in the error color
/// for a warning, else a light bulb in the primary color.
({IconData icon, Color color}) severityIcon(SuggestionSeverity severity, ColorScheme colors) =>
    severity == SuggestionSeverity.warning
    ? (icon: CupertinoIcons.exclamationmark_triangle, color: colors.error)
    : (icon: CupertinoIcons.lightbulb, color: colors.primary);

/// A collapsible group of findings in the Assistant, the same on every tab: an [icon], a chip counting its [count]
/// items, a [title] over an optional [subtitle], an optional [amount] lined up over the rows' amounts, and the arrow
/// over the rows' buttons. Opening it shows its [children].
class AssistantGroupCard extends StatefulWidget {
  /// Creates the group card; [isCompact] narrows its columns as on a narrow card.
  const AssistantGroupCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.count,
    required this.title,
    required this.isCompact,
    required this.children,
    this.subtitle,
    this.amount,
  });

  /// Total of the group, in the column of the rows' amounts; none when null.
  final Widget? amount;

  /// The rows shown when the card is open.
  final List<Widget> children;

  /// How many items the group holds.
  final int count;

  /// What kind of group it is.
  final IconData icon;

  /// Color of [icon]: the error color for a warning.
  final Color iconColor;

  /// Whether the card is narrow: its columns are then narrower.
  final bool isCompact;

  /// A secondary line under [title]; none when null.
  final String? subtitle;

  /// What the group is about.
  final Widget title;

  @override
  State<AssistantGroupCard> createState() => _AssistantGroupCardState();
}

class _AssistantGroupCardState extends State<AssistantGroupCard> {
  /// Opens and closes the card; its arrow follows it.
  final ExpansibleController _expansion = ExpansibleController();

  @override
  void dispose() {
    _expansion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget? amount = widget.amount;
    final String? subtitle = widget.subtitle;
    return Card(
      child: ExpansionTile(
        controller: _expansion,
        tilePadding: const EdgeInsets.symmetric(horizontal: SizeForPadding.large),
        leading: Icon(widget.icon, color: widget.iconColor),
        title: Row(
          children: <Widget>[
            Container(
              width: _countChipWidth,
              padding: const EdgeInsets.symmetric(vertical: SizeForPadding.nano),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: getColorTheme(context).secondaryContainer,
                shape: const StadiumBorder(),
              ),
              child: Text(
                getIntAsText(widget.count),
                style: getTextTheme(context).labelLarge?.copyWith(color: getColorTheme(context).onSecondaryContainer),
              ),
            ),
            // A narrow card leaves the room to the title
            if (widget.isCompact) gapNormal() else gapHuge(),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  widget.title,
                  if (subtitle != null) Text(subtitle, style: getSecondaryTextStyle(context)),
                ],
              ),
            ),
          ],
        ),
        // The rows' columns: the total over the amounts, the arrow over the buttons
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (amount != null)
              SizedBox(
                width: suggestionAmountColumnWidth(isCompact: widget.isCompact),
                child: scaleDown(amount, Alignment.centerRight),
              ),
            SizedBox(
              width: suggestionActionColumnWidth(isCompact: widget.isCompact) + suggestionItemEndInset,
              child: Align(
                alignment: Alignment.centerRight,
                child: ListenableBuilder(
                  listenable: _expansion,
                  builder: (BuildContext _, Widget? _) => AnimatedRotation(
                    turns: _expansion.isExpanded ? _halfTurn : 0,
                    duration: kThemeAnimationDuration,
                    child: const Icon(CupertinoIcons.chevron_down),
                  ),
                ),
              ),
            ),
          ],
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.symmetric(vertical: SizeForPadding.normal),
        children: widget.children,
      ),
    );
  }
}
