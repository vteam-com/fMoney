import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

/// Widest the message grows before its text wraps.
const double _messageMaxWidth = 400;

/// Why an area has nothing to show; picks the icon and, when the caller gives none, the hint.
enum CenterMessageKind {
  /// The data does not exist yet, or the selection has none.
  noData(CupertinoIcons.tray),

  /// Nothing is selected, so there is nothing to detail.
  noSelection(CupertinoIcons.hand_point_right),

  /// The search or filters exclude everything.
  noMatch(CupertinoIcons.search_circle),

  /// A plain statement about the area, such as a count or a lookup that failed.
  notice(CupertinoIcons.info);

  /// Creates a kind drawn with [icon].
  const CenterMessageKind(this.icon);

  /// Icon shown above the message.
  final IconData icon;

  /// Hint shown under the message when the caller gives none, or null for no hint.
  String? get defaultHint => switch (this) {
    CenterMessageKind.noSelection => AppL10n.tr(AppTranslationKeys.emptyStateHintNoSelection),
    CenterMessageKind.noMatch => AppL10n.tr(AppTranslationKeys.emptyStateHintNoMatch),
    CenterMessageKind.noData || CenterMessageKind.notice => null,
  };
}

/// The app's one empty state: an icon, a short [message], an optional hint and an optional action, centered in the
/// parent and scaled down when the parent is too small.
class CenterMessage extends StatelessWidget {
  /// Creates an empty state; [hint] replaces the [kind]'s default hint and [child] is the action under it.
  const CenterMessage({
    required this.message,
    this.kind = CenterMessageKind.noData,
    this.hint,
    this.selectableHint = false,
    this.child,
    super.key,
  });

  /// Empty state for a list with no items.
  factory CenterMessage.noItems() => CenterMessage(message: AppL10n.tr(AppTranslationKeys.noItems));

  /// Empty state for an area with no transactions, with an optional [hint] and action ([child]).
  factory CenterMessage.noTransaction({String? hint, Widget? child}) =>
      CenterMessage(message: AppL10n.tr(AppTranslationKeys.noTransactions), hint: hint, child: child);

  /// Empty state for a chart or panel with nothing to plot or show.
  factory CenterMessage.noData() => CenterMessage(message: AppL10n.tr(AppTranslationKeys.noDataToDisplay));

  /// Empty state for an area that details the selected item when none is selected.
  factory CenterMessage.noSelection(String message) =>
      CenterMessage(message: message, kind: CenterMessageKind.noSelection);

  /// Action shown under the message, usually a [MyButton].
  final Widget? child;

  /// Explains what to do next; null uses the [kind]'s default hint.
  final String? hint;

  /// Why the area is empty, which picks the icon.
  final CenterMessageKind kind;

  /// Short statement of what is missing.
  final String message;

  /// True lets the user select and copy the hint, for text worth reusing such as active filter values.
  final bool selectableHint;
  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = getColorTheme(context);
    final TextTheme textTheme = getTextTheme(context);
    final String? hintText = hint ?? kind.defaultHint;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SizeForPadding.huge),
        child: scaleDown(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _messageMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(kind.icon, size: SizeForIcon.large, color: colors.onSurfaceVariant),
                gapHuge(),
                Text(message, textAlign: TextAlign.center, style: textTheme.titleMedium),
                if (hintText != null && hintText.isNotEmpty) ...<Widget>[
                  gapNormal(),
                  if (selectableHint)
                    SelectableText(
                      hintText,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    )
                  else
                    Text(
                      hintText,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                ],
                if (child != null) ...<Widget>[gapGiant(), child!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
