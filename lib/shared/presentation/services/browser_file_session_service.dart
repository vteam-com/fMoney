import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/presentation/services/browser_file_access_model.dart';
import 'package:money/shared/presentation/services/browser_file_model.dart';
import 'package:money/shared/presentation/services/browser_file_reopen_failure_enum.dart';
import 'package:money/shared/presentation/services/browser_file_stub_service.dart'
    if (dart.library.html) 'package:money/shared/presentation/services/browser_file_web_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// Module name for this service's log entries.
const String _logModule = 'browser_file_session';

/// A browser file reopened from the recent files: [file] when it reopened; [isRemembered] is false when the browser
/// remembers no file by that name, so it must be loaded another way.
typedef BrowserFileReopened = ({BrowserFile? file, bool isRemembered});

/// The file the browser opened for writing back (Chromium browsers on desktop): how it is picked, reopened from the
/// recent files and remembered across reloads, telling the user when that fails.
class BrowserFileSession {
  /// Creates the session that reaches the browser's files through [_access].
  BrowserFileSession(this._access);

  /// Opens and reopens the files.
  final BrowserFileAccess _access;

  /// The open file, when it came from this session.
  BrowserFile? _file;

  /// The session of this platform, or null where the browser cannot write files back (Safari, Firefox, not the web).
  static BrowserFileSession? ofThisPlatform() {
    final BrowserFileAccess? access = browserFileAccessOfThisPlatform();
    return access == null ? null : BrowserFileSession(access);
  }

  /// The open file when it came from this session: Save writes back into it.
  BrowserFile? get file => _file;

  /// Lets the user pick a money file; null when cancelled, or when picking failed, once the user is told why.
  Future<BrowserFile?> pick() async {
    try {
      return await _access.pick(<String>[for (final MoneyFileFormat format in moneyFileFormats) format.extension]);
    } catch (e) {
      AppLogger.error(module: _logModule, operation: 'pick', error: e);
      SnackBarService.displayError(message: e.toString());
      return null;
    }
  }

  /// Reopens the recent file [name] that the browser remembers, asking for access when needed and [mayAsk] (right
  /// after the user's click), which also tells the user why a remembered file did not reopen.
  Future<BrowserFileReopened> reopen(String name, {required bool mayAsk}) async {
    final BrowserFileReopening reopening;
    try {
      reopening = await _access.reopen(name, mayAsk: mayAsk);
    } catch (e) {
      AppLogger.error(module: _logModule, operation: 'reopen', error: e);
      if (mayAsk) {
        SnackBarService.displayError(message: e.toString());
      }
      return (file: null, isRemembered: true);
    }
    final BrowserFile? file = reopening.file;
    if (file != null) {
      return (file: file, isRemembered: true);
    }
    final BrowserFileReopenFailure failure = reopening.failure ?? BrowserFileReopenFailure.missing;
    if (failure == BrowserFileReopenFailure.notRemembered) {
      return (file: null, isRemembered: false);
    }
    // needsPermission comes only when not asking (startup): reopening from the recent files lets the browser ask
    if (mayAsk && failure != BrowserFileReopenFailure.needsPermission) {
      final String reason = failure == BrowserFileReopenFailure.denied
          ? AppTranslationKeys.browserOpenDenied
          : AppTranslationKeys.browserFileMissing;
      SnackBarService.displayError(message: AppL10n.tr(reason, params: <String, String>{'fileName': name}));
    }
    return (file: null, isRemembered: true);
  }

  /// Makes [file], just loaded, the open file, and remembers it so the recent files reopen it after a reload.
  Future<void> open(BrowserFile file) async {
    _file = file;
    try {
      await file.remember();
    } catch (e) {
      // the file is open; only reopening it after a reload is lost
      AppLogger.error(module: _logModule, operation: 'remember', error: e);
    }
  }

  /// Forgets the open file: it was closed, or saved as another file.
  void close() {
    _file = null;
  }
}
