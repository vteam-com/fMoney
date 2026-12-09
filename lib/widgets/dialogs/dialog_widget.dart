import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/dialogs/button_helpers.dart';
import 'package:money/widgets/dialogs/dialog_full_screen.dart';
import 'package:money/widgets/dialogs/escape_to_close_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/pure/scale_down_widget.dart';

const double _dialogMinSize = 500;
const double _dialogMaxSize = 1000;
const double _fullScreenPadding = SizeForPadding.normal;
const int _actionButtonInsertIndex = 0;

/// The app's one dialog frame: an optional title, the [child], then the [actions] row. Every dialog uses it (or
/// [FullScreenDialog] on small screens), so all look and behave alike: the theme's border, and Escape closes it.
///
/// On small screens it spans the whole window, without inset.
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
    this.actions,
  });

  final List<Widget>? actions;
  final Widget child;
  final IconData? icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return EscapeToClose(
      child: Dialog(
        insetPadding: context.isWidthSmall ? EdgeInsets.zero : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: _dialogMinSize,
            maxWidth: _dialogMaxSize,
            maxHeight: _dialogMaxSize,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (title.isNotEmpty || icon != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(SizeForPadding.huge, SizeForPadding.huge, SizeForPadding.huge, 0),
                  child: icon != null
                      ? Icon(icon)
                      : Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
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
              if (actions != null && actions!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SizeForPadding.normal,
                    0,
                    SizeForPadding.normal,
                    SizeForPadding.normal,
                  ),
                  child: dialogActionButtons(actions!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a responsive dialog with adaptive sizing and optional actions; completes when it closes.
///
/// A close button captioned [captionForClose] (default: localized "Close") is added unless [showCloseButton] is false.
Future<void> adaptiveScreenSizeDialog({
  required BuildContext context,
  String title = '',
  required Widget child,
  List<Widget>? actionButtons,
  bool showCloseButton = true,
  String? captionForClose,
}) {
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
        child: child,
      );
    },
  );
}
