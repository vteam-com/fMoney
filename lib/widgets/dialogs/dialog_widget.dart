import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/screen_width_helper.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/dialog_full_screen.dart';
import 'package:money/widgets/dialogs/escape_to_close_widget.dart';
import 'package:money/widgets/pure/gaps_helper.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

const double _dialogMinSize = 500;
const double _dialogMaxSize = 1000;

/// Width range of a compact alert: a short question and its buttons, like an Apple alert.
const double _alertMinWidth = 300;
const double _alertMaxWidth = 420;
const double _fullScreenPadding = SizeForPadding.huge;

/// The most buttons a compact alert puts side by side before it stacks them.
const int _maxSideBySideAlertButtons = 2;
const int _actionButtonInsertIndex = 0;

/// Opacity of a compact alert's glass tint: enough for its few words to read over any content.
const double _alertTintAlpha = 0.75;

/// The app's one dialog frame: an optional title, the [child], then the [actions] row. Every dialog uses it (or
/// [FullScreenDialog] on small screens), so all look and behave alike: Liquid Glass, and Escape closes it.
///
/// On small screens it spans the whole window, without inset.
///
/// With [isCompact] it is an alert (a short message and its buttons) and stays narrow, its buttons in equal widths;
/// otherwise it is a sheet, wide enough for a form or a list. A compact alert is see-through glass; a sheet's glass is
/// opaque, as the page behind would make its many fields hard to read. The buttons keep the content's margins. Escape closes it; Return runs [onReturn], the default button.
///
/// Uses [Dialog] (not [AlertDialog]) to avoid the framework-imposed
/// [IntrinsicWidth] wrapper that [AlertDialog] always applies. That wrapper
/// breaks any descendant that cannot provide intrinsic dimensions, such as
/// [ListView] ([RenderViewport]) or [LayoutBuilder].
class MyAlertDialog extends StatelessWidget {
  const MyAlertDialog({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.header,
    this.actions,
    this.leadingAction,
    this.isCompact = false,
    this.onReturn,
  });

  /// The buttons, end-aligned (equal widths in a compact alert); the last one is the default.
  final List<Widget>? actions;

  /// The content.
  final Widget child;

  /// An optional widget shown above the title, such as a spinner; takes the place of [icon].
  final Widget? header;

  /// An optional symbol shown above the title, when there is no [header].
  final IconData? icon;

  /// Whether this is a narrow alert rather than a sheet.
  final bool isCompact;

  /// An optional button set apart at the start of the button row, such as "Don't Save".
  final Widget? leadingAction;

  /// The default action, run when Return is pressed.
  final VoidCallback? onReturn;

  /// The title, in bold; empty for none.
  final String title;

  @override
  Widget build(BuildContext context) {
    final IconData? icon = this.icon;
    final Widget? header = this.header ?? (icon == null ? null : Icon(icon));
    return EscapeToClose(
      onReturn: onReturn,
      child: Dialog(
        insetPadding: context.isWidthSmall ? EdgeInsets.zero : null,
        // The glass is the dialog's background, under the theme's border.
        backgroundColor: CupertinoColors.transparent,
        child: LiquidGlass(
          radius: SizeForRadius.floating,
          // A compact alert floats over the page, which shows through it, blurred; a sheet hides it.
          floatsOverContent: isCompact,
          tint: _tint(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: isCompact ? _alertMinWidth : _dialogMinSize,
              maxWidth: isCompact ? _alertMaxWidth : _dialogMaxSize,
              maxHeight: _dialogMaxSize,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (title.isNotEmpty || header != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SizeForPadding.huge,
                      SizeForPadding.huge,
                      SizeForPadding.huge,
                      0,
                    ),
                    child: Column(
                      children: <Widget>[
                        ?header,
                        if (header != null && title.isNotEmpty) gapNormal(),
                        if (title.isNotEmpty)
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SizeForPadding.huge,
                      SizeForPadding.large,
                      SizeForPadding.huge,
                      SizeForPadding.huge,
                    ),
                    child: child,
                  ),
                ),
                if ((actions != null && actions!.isNotEmpty) || leadingAction != null)
                  Padding(
                    // The same margin as the content, so the buttons line up with its edges.
                    padding: const EdgeInsets.fromLTRB(
                      SizeForPadding.huge,
                      0,
                      SizeForPadding.huge,
                      SizeForPadding.huge,
                    ),
                    child: isCompact
                        ? _alertButtons(<Widget>[?leadingAction, ...?actions])
                        : Row(
                            children: <Widget>[
                              ?leadingAction,
                              Expanded(child: dialogActionButtons(actions ?? <Widget>[])),
                            ],
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The glass's tint: translucent for a compact alert, opaque for a sheet, so a long form reads over any page.
  Color _tint(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color background = theme.dialogTheme.backgroundColor ?? theme.colorScheme.surfaceContainerHigh;
    return isCompact ? background.withValues(alpha: _alertTintAlpha) : background;
  }
}

/// Lays out a compact alert's [buttons] as Apple's alerts do: side by side in equal widths when there are at most
/// [_maxSideBySideAlertButtons] and every caption fits its half on one line, otherwise stacked full width with the
/// default (last) button on top, so a long caption never wraps into a lopsided pair.
Widget _alertButtons(List<Widget> buttons) => _AlertButtons(children: buttons);

/// The compact alert's button group; see [_alertButtons].
class _AlertButtons extends MultiChildRenderObjectWidget {
  const _AlertButtons({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAlertButtons();
}

/// Parent data of one button in [_RenderAlertButtons].
class _AlertButtonParentData extends ContainerBoxParentData<RenderBox> {}

/// Measures each button's one-line width to choose between the side-by-side row and the stack.
class _RenderAlertButtons extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _AlertButtonParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _AlertButtonParentData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _AlertButtonParentData) {
      child.parentData = _AlertButtonParentData();
    }
  }

  @override
  void performLayout() {
    final double width = constraints.maxWidth;
    final List<RenderBox> buttons = getChildrenAsList();
    final double slotWidth = (width - SizeForPadding.normal * (buttons.length - 1)) / buttons.length;
    final bool sideBySide =
        buttons.length <= _maxSideBySideAlertButtons &&
        buttons.every((RenderBox button) => button.getMaxIntrinsicWidth(double.infinity) <= slotWidth);
    double height = 0;
    if (sideBySide) {
      double left = 0;
      for (final RenderBox button in buttons) {
        button.layout(BoxConstraints.tightFor(width: slotWidth), parentUsesSize: true);
        (button.parentData! as _AlertButtonParentData).offset = Offset(left, 0);
        left += slotWidth + SizeForPadding.normal;
        height = height < button.size.height ? button.size.height : height;
      }
    } else {
      for (final RenderBox button in buttons.reversed) {
        if (height > 0) {
          height += SizeForPadding.normal;
        }
        button.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
        (button.parentData! as _AlertButtonParentData).offset = Offset(0, height);
        height += button.size.height;
      }
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Shows a responsive dialog with adaptive sizing and optional actions; completes when it closes.
///
/// A close button captioned [captionForClose] (default: localized "Close") is added unless [showCloseButton] is false.
/// With [isCompact] it is a narrow alert; Return runs [onReturn], or closes it when there are no other buttons.
Future<void> adaptiveScreenSizeDialog({
  required BuildContext context,
  String title = '',
  required Widget child,
  List<Widget>? actionButtons,
  bool showCloseButton = true,
  String? captionForClose,
  bool isCompact = false,
  VoidCallback? onReturn,
}) {
  // A dialog with only its Close button closes on Return, like an OK alert.
  final VoidCallback? returnAction =
      onReturn ??
      (showCloseButton && (actionButtons == null || actionButtons.isEmpty)
          ? () => Navigator.of(context).pop(false)
          : null);
  actionButtons ??= <Widget>[];

  // in modal always offer a close button
  if (showCloseButton) {
    // Cancel and close are inserted on the left side of other buttons
    // so place it first on the list
    actionButtons.insert(
      _actionButtonInsertIndex,
      MyButton(
        key: Constants.keyButtonCancel,
        text: captionForClose ?? AppL10n.tr(AppTranslationKeys.close),
        onPressed: () {
          Navigator.of(context).pop(false);
        },
      ),
    );
  }

  if (context.isWidthSmall) {
    // Full screen also comes with a Close (X) button
    return showDialog<dynamic>(
      context: context,
      builder: (BuildContext _) {
        return FullScreenDialog(
          title: title,
          content: Padding(
            padding: const EdgeInsets.all(_fullScreenPadding),
            child: child,
          ),
          actionButtons: actionButtons ?? <Widget>[],
        );
      },
    );
  }

  // Large screen
  return showDialog<dynamic>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) {
      return MyAlertDialog(
        title: title,
        actions: actionButtons,
        isCompact: isCompact,
        onReturn: returnAction,
        child: child,
      );
    },
  );
}
