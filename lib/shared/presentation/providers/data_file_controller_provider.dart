// ignore_for_file: unnecessary_this
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_mutations_model.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/file_systems_service.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/helpers/page_unload_guard_helper.dart'
    if (dart.library.html) 'package:money/helpers/page_unload_guard_web_helper.dart';
import 'package:money/helpers/screen_paint_helper.dart'
    if (dart.library.html) 'package:money/helpers/screen_paint_web_helper.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/pending_changes_model.dart';
import 'package:money/shared/domain/transfer_entity.dart';
import 'package:money/shared/presentation/entity_widgets/entity_widget_providers_model.dart';
import 'package:money/shared/presentation/providers/merge_payee_provider.dart';
import 'package:money/shared/presentation/providers/suggestion_approval_provider.dart';
import 'package:money/shared/presentation/services/browser_file_model.dart';
import 'package:money/shared/presentation/services/browser_file_session_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/shared/presentation/widgets/transfer_sender_receiver_card.dart';
import 'package:money/shared/simulation/data_simulator_service.dart';
import 'package:money/widgets/dialogs/busy_dialog.dart';
import 'package:money/widgets/dialogs/unsaved_changes_dialog.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:path/path.dart' as p;

/// Module name of this controller's log entries.
const String _logModule = 'data_file_controller';

/// Controller for managing data file operations.
/// Features:
/// - Load/save files in multiple formats
/// - Track file state and modifications
/// - Manage MRU list
/// - File format conversions
/// - File location management
class DataFileController extends ChangeNotifier {
  DataFileController() {
    DataFileController.instance = this;
    DataAccess.trackMutations = trackMutations;
    DataAccess.onDataChanged = update;
    DataAccess.onFileClosed = dataFileIsClosed;
    // Ask before quitting with unsaved changes
    MyWindowManager.confirmClose = confirmUnsavedChanges;
    installPageUnloadGuard(() => trackMutations.isMutated());

    // Bind the category suggestion provider
    EntityWidgetProviders.categorySuggestion = SuggestionApprovalProvider();

    // Bind the merge payee provider
    EntityWidgetProviders.mergePayee = DefaultMergePayeeProvider();

    // Bind the transfer preview of the potential-transfer sheet
    EntityWidgetProviders.transferPreview = (Transfer transfer) => TransferSenderReceiver(transfer: transfer);

    // Account lists follow the user's "include closed accounts" preference
    Data().accounts.isIncludingClosedAccounts = () => PreferenceController.to.includeClosedAccounts;

    // Warn the user about transfers that lost their counterpart
    Data().onDanglingTransfersFound = _warnAboutDanglingTransfers;
  }
  final ValueNotifier<DateTime?> currentLoadedFileDateTime = ValueNotifier<DateTime?>(null);
  final ValueNotifier<String> currentLoadedFileName = ValueNotifier<String>(Constants.untitledFileName);
  final ValueNotifier<List<String>> data = ValueNotifier<List<String>>(<String>[]);
  String fileName = '';
  // Observable variables
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);

  // Tracking changes
  final DataMutations trackMutations = DataMutations();

  /// Global access to the live app data file controller.
  static DataFileController? instance;

  /// Opens the files the browser can write back to (Chromium on desktop), else null; tests replace it.
  BrowserFileSession? browserFiles = BrowserFileSession.ofThisPlatform();

  /// True when Save downloads a copy of the file instead of writing it back: on the web, unless the open file
  /// came from [browserFiles].
  bool get savesByDownload => kIsWeb && browserFiles?.file == null;

  /// Notifies listeners that the underlying data model has changed.
  void update() {
    notifyListeners();
  }

  /// Closes the current data file and resets file state.
  void closeFile([bool rebuild = true]) {
    keepUnused(rebuild);
    Data().close();
    dataFileIsClosed();
    trackMutations.reset();
    _setLoading(false);
  }

  /// Shows ([value] true) or hides the spinner of a file loading.
  void _setLoading(bool value) {
    isLoading.value = value;
    notifyListeners();
  }

  /// Resets file state to untitled when file is closed.
  void dataFileIsClosed() {
    browserFiles?.close();
    currentLoadedFileName.value = Constants.untitledFileName;
    currentLoadedFileDateTime.value = null;
    notifyListeners();
  }

  /// True when the current data came from (or was saved to) a real file, not a new "Untitled" one.
  bool get hasRealFilePath =>
      currentLoadedFileName.value.isNotEmpty && currentLoadedFileName.value != Constants.untitledFileName;

  /// Generates next folder path for saving based on current file location.
  Future<String> generateNextFolderToSaveTo() async {
    if (hasRealFilePath && moneyFileFormatOf(currentLoadedFileName.value) != null) {
      return p.dirname(currentLoadedFileName.value);
    }
    return '.';
  }

  /// Returns string representation of last update timestamp.
  String get lastUpdateAsString => '${trackMutations.lastDateTimeChanged}';

  /// Loads demo data for testing and demonstration purposes.
  Future<void> loadDemoData() async {
    _setLoading(true);
    DataSimulator().generateData();
    Data().recalculateBalances();
    _setLoading(false);
  }

  /// Loads the file of [source] into [data] in the format its extension names, then recalculates the balances;
  /// returns false, reporting why, when the format is unknown or the file cannot be loaded.
  Future<bool> _loadFromSource(Data data, DataSource source) async {
    final MoneyFileFormat? format = moneyFileFormatOf(source.filePath);
    if (format == null) {
      SnackBarService.displayWarning(
        autoDismiss: false,
        message: AppL10n.tr(
          AppTranslationKeys.unsupportedFileType,
          params: <String, String>{'fileType': p.extension(source.filePath)},
        ),
      );
      return false;
    }
    try {
      if (!await format.load(data, source)) {
        // the file is missing or unreadable: report it instead of opening empty data
        SnackBarService.displayWarning(
          autoDismiss: false,
          message: AppL10n.tr(
            AppTranslationKeys.unableToOpenFile,
            params: <String, String>{'fileName': source.filePath},
          ),
        );
        return false;
      }
    } catch (e) {
      // never leave a half-loaded file in memory, where it could be saved over the real one
      data.clearExistingData();
      SnackBarService.displayError(autoDismiss: false, message: e.toString());
      return false;
    }

    // All individual table were loaded, now let the cross reference money object create linked to other tables
    await letTheScreenPaintWhenDue();
    data.recalculateBalances();
    return true;
  }

  /// Loads data file from specified data source.
  Future<bool> loadFile(DataSource dataSource) async {
    this.closeFile(false); // ensure that we closed current file and state
    // the spinner shows from now, before the loading keeps the page busy
    _setLoading(true);
    await letTheScreenPaint();

    try {
      final bool success = await _loadFromSource(Data(), dataSource);

      if (success) {
        setCurrentFileName(dataSource.filePath);
        currentLoadedFileDateTime.value = await getFileModifiedTime(
          dataSource.filePath,
        );
        notifyListeners();
        SchedulerBinding.instance.addPostFrameCallback((Duration _) {
          AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeHomePage);
        });
      }
      return success;
    } catch (e, stackTrace) {
      AppLogger.error(
        module: _logModule,
        operation: 'loadFile',
        error: e,
        stackTrace: stackTrace,
        context: <String, Object?>{'filePath': dataSource.filePath},
      );
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Loads data file from specified data source path (recent files), after asking about unsaved changes.
  Future<bool> loadFileFromPath(DataSource dataSource) async {
    if (!await confirmUnsavedChanges()) {
      return false;
    }
    return await _reopenRecentFile(dataSource, mayAsk: true);
  }

  /// Loads the recent file of [dataSource]: on the web, the file the browser remembers by that name (asking for
  /// access only when [mayAsk]), else the file at that path.
  Future<bool> _reopenRecentFile(DataSource dataSource, {required bool mayAsk}) async {
    final BrowserFileSession? browserFiles = this.browserFiles;
    if (browserFiles != null) {
      final BrowserFileReopened reopened = await browserFiles.reopen(dataSource.filePath, mayAsk: mayAsk);
      if (reopened.isRemembered) {
        final BrowserFile? file = reopened.file;
        return file != null && await _loadBrowserFile(browserFiles, file);
      }
    }
    return loadFile(dataSource);
  }

  /// Closes the current file after asking about unsaved changes; returns false if the user cancelled.
  Future<bool> onFileClose() async {
    if (!await confirmUnsavedChanges()) {
      return false;
    }
    closeFile();
    return true;
  }

  /// Returns true when the in-memory data can be dropped: nothing is unsaved,
  /// or the user saved it or chose to discard it.
  Future<bool> confirmUnsavedChanges() async {
    if (!trackMutations.isMutated()) {
      return true;
    }
    final BuildContext? context = AppRouter.context;
    if (context == null) {
      return false;
    }
    switch (await showUnsavedChangesDialog(
      context,
      trackMutations.numberOfChanges(),
      savesByDownload: savesByDownload,
    )) {
      case UnsavedChangesChoice.save:
        return onSave();
      case UnsavedChangesChoice.discard:
        return true;
      case UnsavedChangesChoice.cancel:
        return false;
    }
  }

  /// Loads [preferences], then opens the last file used, or shows the welcome screen once the app has loaded
  /// when there is none.
  Future<void> start(PreferenceController preferences) async {
    await preferences.init();
    if (preferences.mru.isNotEmpty) {
      await loadLastFileSaved();
    } else {
      // nothing to load: the welcome page shows its actions, not the spinner
      _setLoading(false);
      // queue changing screen after app loaded
      Future<void>.delayed(const Duration(milliseconds: DurationInMs.quick), () {
        AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeWelcomePage);
      });
    }
  }

  /// Loads the last saved file from preferences, or shows the welcome page when there is none or it does not load.
  Future<void> loadLastFileSaved() async {
    _setLoading(true);
    bool loaded = false;
    try {
      final List<String> mru = PreferenceController.to.mru;
      loaded = mru.isNotEmpty && await _reopenRecentFile(DataSource(filePath: mru.first), mayAsk: false);
    } catch (e, stackTrace) {
      AppLogger.error(module: _logModule, operation: 'loadLastFileSaved', error: e, stackTrace: stackTrace);
    }
    if (!loaded) {
      // a loaded file ends the loading in loadFile; a file the browser did not reopen never reached it, and a frame
      // must come for the welcome page to show
      _setLoading(false);
      SchedulerBinding.instance.ensureVisualUpdate();
      SchedulerBinding.instance.addPostFrameCallback((Duration _) {
        AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeWelcomePage);
      });
    }
  }

  /// Creates a new untitled data file with default account and navigates to the accounts view.
  ///
  /// Returns false when the user chose to keep the current file (unsaved changes, Cancel).
  Future<bool> onFileNew() async {
    if (!await confirmUnsavedChanges()) {
      return false;
    }
    this.closeFile();

    final Account newAccount = Data().accounts.addNewAccount(
      AppL10n.tr(AppTranslationKeys.newBankAccount),
    );
    NavigationController.to.jumpToView(
      viewId: ViewId.viewAccounts,
      selectedId: newAccount.uniqueId,
      textFilter: '',
      columnFilters: null,
    );
    return true;
  }

  /// Opens file picker to select and load a data file.
  Future<bool> onFileOpen() async {
    if (!await confirmUnsavedChanges()) {
      return false;
    }
    final BrowserFileSession? browserFiles = this.browserFiles;
    if (browserFiles != null) {
      final BrowserFile? file = await browserFiles.pick();
      return file != null && await _loadBrowserFile(browserFiles, file);
    }
    PlatformFile? pickedFile;

    final List<String> supportedFileTypes = <String>[
      for (final MoneyFileFormat format in moneyFileFormats) format.extension.substring(1),
    ];

    try {
      // Web and mobile: see https://github.com/miguelpruivo/flutter_file_picker/issues/729
      if (kIsWeb || isPlatformMobile()) {
        pickedFile = await FilePicker.pickFile(type: FileType.any);
      } else
      // Desktop
      {
        pickedFile = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: supportedFileTypes,
        );
      }
    } catch (e) {
      AppLogger.error(module: _logModule, operation: 'onFileOpen', error: e);
      SnackBarService.displayError(message: e.toString());
      return false;
    }

    if (pickedFile != null) {
      try {
        if (moneyFileFormatOf(pickedFile.name) != null) {
          late DataSource dataSource;
          if (kIsWeb) {
            dataSource = DataSource(
              filePath: pickedFile.name,
              fileBytes: await pickedFile.readAsBytes(),
            );
          } else {
            dataSource = DataSource(
              filePath: pickedFile.path ?? '',
            );
          }

          // a file that failed to load must not open as an empty "Untitled" file
          return await loadFile(dataSource);
        }
      } catch (e) {
        AppLogger.error(module: _logModule, operation: 'onFileOpen', error: e);
        SnackBarService.displayError(message: e.toString());
      }
    }
    return false;
  }

  /// Loads [file], opened in the browser, and makes it the open file of [browserFiles]; Save then writes back into it.
  Future<bool> _loadBrowserFile(BrowserFileSession browserFiles, BrowserFile file) async {
    if (moneyFileFormatOf(file.name) == null) {
      return false;
    }
    // a file that failed to load must not open as an empty "Untitled" file
    if (!await loadFile(DataSource(filePath: file.name, fileBytes: file.bytes))) {
      return false;
    }
    await browserFiles.open(file);
    currentLoadedFileDateTime.value = await file.modifiedTime();
    notifyListeners();
    return true;
  }

  /// Saves the pending changes into the open file, in that file's own format (.mmdb or .mmcsv).
  ///
  /// A file opened in the browser through [browserFiles] is rewritten whole. Other new files and copies that
  /// cannot be written back (mobile, web) go through Save As, in the open file's format (SQLite for a new
  /// file); on the web that downloads the file.
  /// Refuses (and suggests Save As) when the file vanished or another app changed it since it was opened.
  /// A save asked for while another runs (e.g. ⌘S pressed again) waits for it, then saves what is still pending.
  Future<bool> onSave() => _runSave(_save);

  /// Writes all the data as a new file of [format] at a location the user picks, which becomes the open file.
  Future<bool> onSaveAs(MoneyFileFormat format) => _runSave(() => _saveAs(format));

  /// The save running now, if any; another one waits for it (see [_runSave]).
  Future<bool>? _runningSave;

  /// Runs [save] once no other save runs, so the same pending rows are never written twice, and returns its result;
  /// false, once the user is told why, when it fails.
  Future<bool> _runSave(Future<bool> Function() save) async {
    for (Future<bool>? other = _runningSave; other != null; other = _runningSave) {
      await other;
    }
    final Future<bool> running = () async {
      try {
        return await save();
      } catch (e) {
        SnackBarService.displayError(autoDismiss: false, message: e.toString());
        return false;
      }
    }();
    _runningSave = running;
    try {
      return await running;
    } finally {
      if (identical(_runningSave, running)) {
        _runningSave = null;
      }
    }
  }

  /// Does the work of [onSave].
  Future<bool> _save() async {
    final BrowserFile? browserFile = browserFiles?.file;
    if (browserFile != null) {
      return _saveToBrowserFile(browserFile);
    }
    final String fileNameAndPath = currentLoadedFileName.value;
    if (!_canSaveInPlace(fileNameAndPath)) {
      return _saveAs(moneyFileFormatOf(fileNameAndPath) ?? sqliteFileFormat);
    }

    final DateTime? modifiedOnDisk = File(fileNameAndPath).existsSync()
        ? await getFileModifiedTime(fileNameAndPath)
        : null;
    if (!_isUnchangedSinceLoaded(modifiedOnDisk)) {
      return false;
    }

    // _canSaveInPlace found its format
    final PendingChanges? changes = _changesWritten(
      await _whileSaving(
        fileNameAndPath,
        () => moneyFileFormatOf(fileNameAndPath)!.saveInPlace(Data(), fileNameAndPath),
      ),
    );
    if (changes == null) {
      return false;
    }
    _onWritten(changes, await getFileModifiedTime(fileNameAndPath));
    return true;
  }

  /// Writes all the data back into [browserFile], the open file, in its own format.
  Future<bool> _saveToBrowserFile(BrowserFile browserFile) async {
    // first, while the user's click still lets the browser ask
    if (!await browserFile.requestWriteAccess()) {
      _reportNotSaved(AppTranslationKeys.browserWriteDenied, browserFile.name);
      return false;
    }
    if (!_isUnchangedSinceLoaded(await browserFile.modifiedTime())) {
      return false;
    }
    final PendingChanges? changes = _changesWritten(
      await _whileSaving(currentLoadedFileName.value, () async {
        // the file opened, so its format is known
        final MoneyFileWritten written = await moneyFileFormatOf(browserFile.name)!.toBytes(Data());
        final Uint8List? bytes = written.bytes;
        if (bytes != null) {
          await browserFile.write(bytes);
        }
        return written;
      }),
    );
    if (changes == null) {
      return false;
    }
    _onWritten(changes, await browserFile.modifiedTime());
    return true;
  }

  /// Does the work of [onSaveAs].
  Future<bool> _saveAs(MoneyFileFormat format) async {
    final MoneyFileWritten written = await _whileSaving(currentLoadedFileName.value, () => format.toBytes(Data()));
    final PendingChanges? changes = _changesWritten(written);
    final Uint8List? bytes = written.bytes;
    if (changes == null || bytes == null) {
      return false;
    }

    final String? savedPath = await _saveBytesWithDialog(bytes: bytes, extension: format.extension);
    if (savedPath == null) {
      // cancelled: nothing was saved, every change is still pending
      return false;
    }
    // the copy just written is the file now, so a file opened in the browser is no longer saved into
    browserFiles?.close();
    if (savedPath.isEmpty) {
      _onWritten(changes, currentLoadedFileDateTime.value);
    } else {
      setCurrentFileName(savedPath);
      _onWritten(changes, await getFileModifiedTime(savedPath));
    }
    return true;
  }

  /// Returns the pending changes [written] holds; null, once the user is told why, when writing them failed.
  PendingChanges? _changesWritten(MoneyFileWritten written) {
    final String? error = written.error;
    if (error != null) {
      SnackBarService.displayError(autoDismiss: false, message: error);
    }
    return written.changes;
  }

  /// Marks [changes], now in the open file last changed at [modified], saved; every save path ends here.
  ///
  /// Edits made while the file was written stay pending, and the counts of the changes are taken from the data.
  void _onWritten(PendingChanges changes, DateTime? modified) {
    changes.markSaved();
    trackMutations.setCounts(Data().countMutations());
    currentLoadedFileDateTime.value = modified;
    notifyListeners();
  }

  /// True when the open file, last changed at [modifiedOnDisk] (null when it no longer exists), is unchanged since
  /// it was loaded or saved; otherwise tells the user why it is not saved.
  bool _isUnchangedSinceLoaded(DateTime? modifiedOnDisk) {
    if (modifiedOnDisk == null) {
      _reportNotSaved(AppTranslationKeys.fileNoLongerExists, currentLoadedFileName.value);
      return false;
    }
    if (currentLoadedFileDateTime.value != null && modifiedOnDisk != currentLoadedFileDateTime.value) {
      _reportNotSaved(AppTranslationKeys.fileChangedOnDisk, currentLoadedFileName.value);
      return false;
    }
    return true;
  }

  /// Tells the user, until dismissed, why [fileName] is not saved: the message of [translationKey].
  void _reportNotSaved(String translationKey, String fileName) {
    SnackBarService.displayError(
      autoDismiss: false,
      message: AppL10n.tr(translationKey, params: <String, String>{'fileName': fileName}),
    );
  }

  /// Runs [write] under a "Saving…" panel naming [filePath], so a slow disk or synced folder never looks frozen;
  /// without a screen to show it on, just runs [write].
  Future<T> _whileSaving<T>(String filePath, Future<T> Function() write) {
    final BuildContext? context = AppRouter.context;
    if (context == null) {
      return write();
    }
    return runWithBusyDialog(context, AppL10n.tr(AppTranslationKeys.savingFile), write, detail: p.basename(filePath));
  }

  /// True when [filePath] is a money file (see [moneyFileFormats]) on this computer that can be updated in place.
  ///
  /// On mobile the opened file is a cache copy the OS may purge, and the web only has the bytes of the opened file,
  /// so neither is ever updated in place.
  bool _canSaveInPlace(String filePath) {
    return !kIsWeb && hasRealFilePath && !isPlatformMobile() && moneyFileFormatOf(filePath) != null;
  }

  /// Lets the user pick where to save [bytes]; returns the saved file path, '' when the platform
  /// saved it somewhere without a file path (e.g. a mobile document provider, a web download), or null if cancelled;
  /// throws when the dialog fails.
  /// [extension] includes the leading dot.
  Future<String?> _saveBytesWithDialog({required Uint8List bytes, required String extension}) async {
    final String suggestedName = hasRealFilePath
        ? '${p.basenameWithoutExtension(currentLoadedFileName.value)}$extension'
        : 'mymoney$extension';
    final Uri? savedUri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: bytes,
      dialogTitle: AppL10n.tr(AppTranslationKeys.saveAs),
      initialDirectory: hasRealFilePath ? p.dirname(currentLoadedFileName.value) : null,
    );
    if (savedUri == null) {
      // the web downloads the file, which cannot be cancelled, and reports no location
      return kIsWeb ? '' : null;
    }
    return savedUri.isScheme(SharedStrings.uriSchemeFile) ? savedUri.toFilePath() : '';
  }

  /// Shows the current file location in system file manager.
  Future<void> onShowFileLocation() async {
    // if (isPlatformMobile()) {
    //   SnackBarService.displayInfo(
    //     message: AppL10n.tr(AppTranslationKeys.fileLocationNotSupportedOnMobile),
    //   );
    //   return;
    // }
    final String path = await generateNextFolderToSaveTo();
    showLocalFolder(path);
  }

  /// Sets the current loaded file name and updates MRU list.
  void setCurrentFileName(String filenameLoaded) {
    currentLoadedFileName.value = filenameLoaded;
    PreferenceController.to.addToMRU(filenameLoaded);
    notifyListeners();
  }

  /// Returns the singleton DataFileController instance.
  static DataFileController get to => instance ??= DataFileController();

  /// Shows a non-dismissing warning listing how many transfers are dangling.
  void _warnAboutDanglingTransfers(int danglingCount) {
    Timer(
      const Duration(milliseconds: DurationInMs.quick),
      () => SnackBarService.displayWarning(
        message: AppL10n.tr(
          AppTranslationKeys.danglingTransfersFound,
          params: <String, String>{'count': danglingCount.toString()},
        ),
        title: AppL10n.tr(AppTranslationKeys.danglingTransfers),
        autoDismiss: false,
      ),
    );
  }
}
