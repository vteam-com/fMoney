import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/home/ai/suggestions/suggestion_apply_all_controller.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

/// Width of a row's frame while it is not being fixed; it thickens as the row is fixed.
const double suggestionItemBorderWidth = 1;

/// Width of the column of amounts, the same in every row and in the card's header, so the amounts line up.
const double _amountColumnWidth = 150;

/// Width of the column of amounts on a narrow card.
const double _compactAmountColumnWidth = 120;

/// Standard gap at the start of the column of fix buttons, keeping each button off the amount before it.
const double _actionGap = SizeForPadding.normal;

/// Width of the column of fix buttons, at the end of every row, its gap included; the card's header keeps its arrow
/// there.
const double _actionColumnWidth = 150 + _actionGap;

/// Width of the column of fix buttons on a narrow card, where each is an icon button, its gap included.
const double _compactActionColumnWidth = 44 + _actionGap;

/// Narrowest card that lays its rows out in full; below it, rows are compact.
const double suggestionCompactCardWidth = 720;

/// Returns the width of the column of amounts, narrower when [isCompact].
double suggestionAmountColumnWidth({required bool isCompact}) =>
    isCompact ? _compactAmountColumnWidth : _amountColumnWidth;

/// Returns the width of the column of fix buttons, narrower when [isCompact].
double suggestionActionColumnWidth({required bool isCompact}) =>
    isCompact ? _compactActionColumnWidth : _actionColumnWidth;

/// Room between the action column and the end of the card's content: the frame's padding and border.
const double suggestionItemEndInset = SizeForPadding.normal + suggestionItemBorderWidth;

/// Style of every amount of the suggestions: one size, bold, as amounts are what the user decides on.
TextStyle? suggestionAmountStyle(BuildContext context) =>
    getTextTheme(context).titleMedium?.copyWith(fontWeight: FontWeight.bold);

/// Style of the date that leads a row: as large as the amounts, as the day is what the user looks for first, in
/// tabular figures so every date has the same width and the payees line up.
TextStyle? suggestionDateStyle(BuildContext context) =>
    getTextTheme(context).titleMedium?.copyWith(fontFeatures: tabularFigures);

/// Length of the whole fix animation: working, done, a short hold, then collapsing.
const Duration _fixDuration = Duration(milliseconds: 1100);

/// Part of the animation in which the row shows it is being fixed: the frame glows and a spinner turns.
const Interval _workInterval = Interval(0, 0.4, curve: Curves.easeOutBack);

/// Part of the animation in which the fixed row collapses and fades away.
const Interval _collapseInterval = Interval(0.6, 1, curve: Curves.easeInCubic);

/// Strength of the accent tint behind a row being fixed.
const double _fixedTintAlpha = 0.14;

/// Builds the button of a row's action, captioned [label] with [icon] and running [onPressed]: only its icon on a
/// compact card ([isCompact]), its caption as tooltip; otherwise the captioned button, which shrinks rather than
/// overflow the column when the caption is long (some languages).
Widget buildSuggestionActionButton({
  required IconData icon,
  required String label,
  required VoidCallback? onPressed,
  required bool isCompact,
}) => isCompact
    ? MyIconButton(icon: icon, tooltip: label, onPressed: onPressed)
    : scaleDown(MyButton(text: label, icon: icon, onPressed: onPressed), Alignment.centerRight);

/// The frame of one row of the Assistant's findings, the same in every group card: a rounded outline around the
/// [child], an optional [trailing] in the column of amounts and the [action] in the column of buttons, so they line
/// up with the card's total and arrow. As the row is fixed ([worked] going from 0 to 1) the frame glows.
class SuggestionItemFrame extends StatelessWidget {
  /// Creates the frame of a row showing [child], with [action] at its end; [isCompact] narrows its columns.
  const SuggestionItemFrame({
    super.key,
    required this.action,
    required this.child,
    required this.isCompact,
    this.trailing,
    this.worked = 0,
  });

  /// The row's button, in the column of buttons.
  final Widget action;

  /// The row's content, taking the room left by the columns.
  final Widget child;

  /// Whether the card is narrow: the columns are then narrower.
  final bool isCompact;

  /// Shown before [action] in the column of amounts; none when null.
  final Widget? trailing;

  /// How far the row shows it is being fixed, from 0 (not at all) to 1: the frame thickens and takes the accent.
  final double worked;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final Widget? trailing = this.trailing;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: SizeForPadding.large, vertical: SizeForPadding.small),
      padding: const EdgeInsets.only(right: SizeForPadding.normal),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: _fixedTintAlpha * worked),
        border: Border.all(
          color: Color.lerp(colors.outlineVariant, colors.primary, worked)!,
          width: suggestionItemBorderWidth + worked,
        ),
        borderRadius: BorderRadius.circular(SizeForRadius.card),
      ),
      child: Row(
        children: <Widget>[
          Expanded(child: child),
          if (trailing != null)
            SizedBox(
              width: suggestionAmountColumnWidth(isCompact: isCompact),
              child: trailing,
            ),
          SizedBox(
            width: suggestionActionColumnWidth(isCompact: isCompact),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: _actionGap),
              child: Align(alignment: Alignment.centerRight, child: action),
            ),
          ),
        ],
      ),
    );
  }
}

/// Makes a suggestion's change as pending edits, once its animation has played; returns whether it was made.
typedef SuggestionEdit = bool Function();

/// Asks for what a fix needs (a choice in a dialog, a confirmation) and returns the edit to make, or null when the
/// user cancels.
typedef SuggestionFix = Future<SuggestionEdit?> Function();

/// One item of a bookkeeping suggestion (a transaction, a transfer pair, a category) in a frame, with a button that
/// fixes just this item. Fixing plays a short animation (the frame glows while a spinner turns, a check mark shows,
/// then the row folds away) before the edit is made, so the click visibly runs. A fix applied to all the items of
/// the card plays it on every row, through [applyAll].
class SuggestionItemTile extends StatefulWidget {
  /// Creates the row; [builder] builds its content and [fix] fixes its item.
  const SuggestionItemTile({
    super.key,
    required this.actionIcon,
    required this.actionLabel,
    required this.applyAll,
    required this.builder,
    required this.fix,
    this.isCompact = false,
    this.trailing,
  });

  /// Icon of the fix button.
  final IconData actionIcon;

  /// Caption of the fix button.
  final String actionLabel;

  /// Plays this row's animation when the fix is applied to all the items of the card.
  final SuggestionApplyAllController applyAll;

  /// Builds the content; its progress goes from 0 to 1 while the row shows it is being fixed, for content that
  /// shows the fix itself (the two sides of a transfer joining).
  final Widget Function(BuildContext context, Animation<double> progress) builder;

  /// Fixes this row's item.
  final SuggestionFix fix;

  /// Whether the card is narrow: the columns shrink and the fix button shows only its icon, its caption as tooltip.
  final bool isCompact;

  /// Shown before the fix button in the column of amounts, lined up with the card's total.
  final Widget? trailing;

  @override
  State<SuggestionItemTile> createState() => _SuggestionItemTileState();
}

/// State of [SuggestionItemTile]: runs its fix animation and registers it with the card's [SuggestionApplyAllController].
class _SuggestionItemTileState extends State<SuggestionItemTile> with SingleTickerProviderStateMixin {
  /// How much of the row shows: all of it, until it folds away once fixed.
  late final Animation<double> _collapse = ReverseAnimation(
    CurvedAnimation(parent: _controller, curve: _collapseInterval),
  );

  /// Drives the whole fix animation, from 0 (not fixed) to 1 (folded away).
  late final AnimationController _controller = AnimationController(vsync: this, duration: _fixDuration);

  /// How far the row shows it is being fixed, from 0 to 1: the glow, the spinner, then the check mark.
  late final Animation<double> _progress = CurvedAnimation(parent: _controller, curve: _workInterval);

  @override
  void initState() {
    super.initState();
    _attach(widget.applyAll);
  }

  @override
  void dispose() {
    widget.applyAll.detach(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SuggestionItemTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.applyAll != widget.applyAll) {
      oldWidget.applyAll.detach(this);
      _attach(widget.applyAll);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    return SizeTransition(
      sizeFactor: _collapse,
      child: FadeTransition(
        opacity: _collapse,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[_controller, widget.applyAll]),
          builder: (BuildContext context, Widget? _) {
            final double worked = _progress.value.clamp(0, 1);
            return SuggestionItemFrame(
              isCompact: widget.isCompact,
              worked: worked,
              trailing: widget.trailing,
              action: _buildAction(colors.primary),
              child: widget.builder(context, _progress),
            );
          },
        ),
      ),
    );
  }

  /// Registers this row with [applyAll], so a fix applied to all the items plays its animation.
  void _attach(SuggestionApplyAllController applyAll) =>
      applyAll.attach(this, play: _playAfter, reset: _controller.reset);

  /// Builds the fix button (only its icon on a compact card); while the row is being fixed, a spinner then a check mark in [color] take its place,
  /// and the button keeps its room so nothing moves.
  Widget _buildAction(Color color) {
    final bool isFixing = _controller.value > 0;
    final bool isDone = _controller.value >= _workInterval.end;
    final VoidCallback? onPressed = _controller.isAnimating || widget.applyAll.isRunning ? null : _onPressed;
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Visibility(
          visible: !isFixing,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: buildSuggestionActionButton(
            icon: widget.actionIcon,
            label: widget.actionLabel,
            onPressed: onPressed,
            isCompact: widget.isCompact,
          ),
        ),
        if (isFixing)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: DurationInMs.normal),
            transitionBuilder: (Widget child, Animation<double> animation) =>
                ScaleTransition(scale: animation, child: child),
            child: isDone
                ? Icon(CupertinoIcons.checkmark_circle_fill, key: const ValueKey<bool>(true), color: color)
                : const CupertinoActivityIndicator(key: ValueKey<bool>(false)),
          ),
      ],
    );
  }

  /// Asks what the fix needs, plays the animation, then makes the edit; the row comes back if it could not be made.
  /// The card holds its own buttons from the animation until the edit is made.
  Future<void> _onPressed() async {
    final SuggestionEdit? edit = await widget.fix();
    if (edit == null) {
      return;
    }
    await widget.applyAll.runRowFix(this, () async {
      if (mounted) {
        await _play();
      }
      if (!edit() && mounted) {
        _controller.reset();
      }
    });
  }

  /// Plays the animation, unless the platform asks for reduced motion; completes when it ends or the row goes.
  Future<void> _play() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    try {
      await _controller.forward().orCancel;
    } on TickerCanceled {
      // The row went away mid-animation
    }
  }

  /// Plays the animation after [delay], for a fix applied to all the items.
  Future<void> _playAfter(Duration delay) async {
    await Future<void>.delayed(delay);
    if (mounted) {
      await _play();
    }
  }
}
