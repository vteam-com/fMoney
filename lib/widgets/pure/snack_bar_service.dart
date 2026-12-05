// ignore: fcheck_dead_code
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';

const int _defaultDurationSeconds = 5;
const int _persistDurationDays = 1;
const double _snackBarMinWidth = 480;
const double _snackBarWidthFactor = 0.4;
const double _snackBarElevation = 6;
const int _retryDelayMs = 100;

/// Defines style variants for snackbar presentation.
enum SnackBarVariant {
  error,
  success,
  warning,
  info,
}

/// Immutable style config associated with a snackbar variant.
class _SnackBarVariantConfig {
  /// Creates variant configuration with localized title key and theme color state.
  const _SnackBarVariantConfig({
    required this.titleKey,
    required this.colorState,
  });

  /// Translation key used as the default snackbar title.
  final String titleKey;

  /// Theme color state used for snackbar background color.
  final ColorState colorState;
}

/// Global snackbar service that works without BuildContext.
/// Uses Flutter 3.38.0 Material snackbar improvements with custom overlay management.
/// Supports multiple concurrent snackbars, better accessibility, and testability.
class SnackBarService {
  static final GlobalKey<ScaffoldMessengerState> scaffoldKey = GlobalKey<ScaffoldMessengerState>();

  static const Map<SnackBarVariant, _SnackBarVariantConfig> _variantConfigs = <SnackBarVariant, _SnackBarVariantConfig>{
    SnackBarVariant.error: _SnackBarVariantConfig(
      titleKey: AppTranslationKeys.error,
      colorState: ColorState.error,
    ),
    SnackBarVariant.success: _SnackBarVariantConfig(
      titleKey: AppTranslationKeys.success,
      colorState: ColorState.success,
    ),
    SnackBarVariant.warning: _SnackBarVariantConfig(
      titleKey: AppTranslationKeys.warning,
      colorState: ColorState.warning,
    ),
    SnackBarVariant.info: _SnackBarVariantConfig(
      titleKey: AppTranslationKeys.info,
      colorState: ColorState.info,
    ),
  };

  // For testing: allow injection of custom scaffold messenger state
  static ScaffoldMessengerState? _testScaffoldMessengerState;

  // Testing mode - skip showing snackbars in integration tests
  static bool _testingMode = false;

  // Queue to manage multiple snackbars
  static final List<_QueuedSnackBar> _queue = <_QueuedSnackBar>[];
  static bool _flushScheduled = false;

  // /// Set test scaffold messenger state for testing purposes
  // static void setTestScaffoldMessengerState(ScaffoldMessengerState? scaffoldMessengerState) {
  //   _testScaffoldMessengerState = scaffoldMessengerState;
  // }

  /// Clear test scaffold messenger state
  static void clearTestScaffoldMessengerState() {
    _testScaffoldMessengerState = null;
  }

  /// Enable testing mode - skip showing snackbars (useful for integration tests)
  static void enableTestingMode() {
    _testingMode = true;
  }

  /// Disable testing mode - show snackbars normally
  static void disableTestingMode() {
    _testingMode = false;
  }

  /// Display a snackbar with custom styling and behavior
  static void display({
    required String title,
    required String message,
    bool autoDismiss = true,
    Color? backgroundColor,
    int duration = _defaultDurationSeconds,
    SnackBarAction? action,
  }) {
    // Skip showing snackbars in testing mode
    if (_testingMode) {
      return;
    }

    // ignore: a11y_theme_color - the text color is derived from it by contrastColor, so the pair always reads
    final Color bgColor = backgroundColor ?? Colors.black;
    final Color textColor = contrastColor(bgColor);

    final SnackBar snackBar = SnackBar(
      key: const Key('key_snackbar'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: SizeForText.medium,
            ),
          ),
          const SizedBox(height: SizeForPadding.medium),
          SelectableText(
            message,
            style: TextStyle(color: textColor, fontSize: SizeForText.small),
          ),
        ],
      ),
      backgroundColor: bgColor,
      duration: autoDismiss ? Duration(seconds: duration) : const Duration(days: _persistDurationDays),
      // A snackbar with an action persists by default; honor autoDismiss instead.
      persist: !autoDismiss,
      action:
          action ??
          SnackBarAction(
            key: const Key('key_snackbar_close_button'),
            label: AppL10n.tr(AppTranslationKeys.close),
            textColor: textColor,
            onPressed: () {
              // Dismiss current snackbar
              final ScaffoldMessengerState? state = scaffoldKey.currentState ?? _testScaffoldMessengerState;
              if (state != null) {
                state.hideCurrentSnackBar();
              }
            },
          ),
      behavior: SnackBarBehavior.floating,
      width: _snackBarWidth(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SizeForRadius.normal),
      ),
      elevation: _snackBarElevation,
      dismissDirection: DismissDirection.horizontal,
    );

    _showSnackBar(snackBar);
  }

  /// Returns the floating snackbar width: a fraction of the screen, at least
  /// [_snackBarMinWidth], never wider than the screen minus side margins.
  static double _snackBarWidth() {
    final BuildContext? context = scaffoldKey.currentContext;
    final Size? screenSize = context == null ? null : MediaQuery.maybeSizeOf(context);
    if (screenSize == null) {
      return _snackBarMinWidth;
    }
    final double maxWidth = screenSize.width - 2 * SizeForPadding.normal;
    final double preferredWidth = screenSize.width * _snackBarWidthFactor;
    return preferredWidth < _snackBarMinWidth
        ? (_snackBarMinWidth < maxWidth ? _snackBarMinWidth : maxWidth)
        : preferredWidth;
  }

  /// Internal method to show snackbar, handling queue and test mode
  static void _showSnackBar(SnackBar snackBar) {
    // Use test scaffold messenger if available, otherwise use the app's
    final ScaffoldMessengerState? state = _testScaffoldMessengerState ?? scaffoldKey.currentState;

    if (state == null) {
      // Queue the snackbar if no scaffold messenger is available
      _queue.add(_QueuedSnackBar(snackBar));
      _scheduleQueueFlush();
      return;
    }

    try {
      // Show immediately if available
      state.showSnackBar(snackBar);
    } on AssertionError catch (_) {
      // Happens during app startup when no Scaffold descendants exist yet.
      _queue.add(_QueuedSnackBar(snackBar));
      _scheduleQueueFlush();
      return;
    }

    // Process queue after current snackbar
    if (_queue.isNotEmpty) {
      Future<void>.delayed(snackBar.duration, () {
        if (_queue.isNotEmpty) {
          final _QueuedSnackBar next = _queue.removeAt(0);
          _showSnackBar(next.snackBar);
        }
      });
    }
  }

  /// Schedules a post-frame retry to flush the queued snackbars when a messenger becomes available.
  static void _scheduleQueueFlush() {
    if (_flushScheduled || _queue.isEmpty) {
      return;
    }

    _flushScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: _retryDelayMs), () {
        _flushScheduled = false;
        if (_queue.isEmpty) {
          return;
        }
        final _QueuedSnackBar next = _queue.removeAt(0);
        _showSnackBar(next.snackBar);
      });
    });
  }

  /// Displays a snackbar using a typed [variant] with centralized style mapping.
  static void displayVariant({
    required SnackBarVariant variant,
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    final _SnackBarVariantConfig config = _variantConfigs[variant]!;
    final MoneyThemeData themeData = AppRouter.context!.colorTheme;
    display(
      title: title ?? AppL10n.tr(config.titleKey),
      message: message,
      autoDismiss: autoDismiss,
      backgroundColor: themeData.getColorForState(config.colorState),
    );
  }

  /// Display error snackbar
  static void displayError({
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    displayVariant(
      variant: SnackBarVariant.error,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  /// Display success snackbar
  static void displaySuccess({
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    displayVariant(
      variant: SnackBarVariant.success,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  /// Display warning snackbar
  static void displayWarning({
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    displayVariant(
      variant: SnackBarVariant.warning,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  /// Display info snackbar
  static void displayInfo({
    required String message,
    String? title,
    bool autoDismiss = true,
  }) {
    displayVariant(
      variant: SnackBarVariant.info,
      message: message,
      title: title,
      autoDismiss: autoDismiss,
    );
  }

  /// Hide current snackbar
  static void hideCurrent() {
    final ScaffoldMessengerState? state = scaffoldKey.currentState ?? _testScaffoldMessengerState;
    state?.hideCurrentSnackBar();
  }

  /// Clear all queued snackbars
  static void clearQueue() {
    _queue.clear();
    _flushScheduled = false;
  }

  /// Get current queue length (useful for testing)
  static int get queueLength => _queue.length;
}

/// Internal class for queuing snackbars
class _QueuedSnackBar {
  const _QueuedSnackBar(this.snackBar);
  final SnackBar snackBar;
}

/// Copies the provided text to the system clipboard and displays a snackbar to inform the user.
///
/// This function is a utility for quickly copying text to the clipboard and providing feedback to the user.
///
/// @param context The [BuildContext] used to display the snackbar.
/// @param textToCopy The text to be copied to the clipboard.
void copyToClipboardAndInformUser(
  BuildContext context,
  String textToCopy,
) {
  Clipboard.setData(ClipboardData(text: textToCopy)).then((_) {
    if (context.mounted) {
      SnackBarService.displayInfo(message: AppL10n.tr(AppTranslationKeys.copiedToClipboard));
    }
  });
}
