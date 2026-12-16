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
import 'package:money/shared/presentation/entity_widgets/entity_widget_providers_model.dart';
import 'package:money/shared/presentation/providers/merge_payee_provider.dart';
import 'package:money/shared/presentation/providers/suggestion_approval_provider.dart';
import 'package:money/shared/presentation/services/browser_file_access_model.dart';
import 'package:money/shared/presentation/services/browser_file_model.dart';
import 'package:money/shared/presentation/services/browser_file_reopen_failure_enum.dart';
import 'package:money/shared/presentation/services/browser_file_stub_service.dart'
    if (dart.library.html) 'package:money/shared/presentation/services/browser_file_web_service.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/shared/presentation/services/money_file_format_model.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/shared/simulation/data_simulator_service.dart';
import 'package:money/widgets/dialogs/unsaved_changes_dialog.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:path/path.dart' as p;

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
  BrowserFileAccess? browserFiles = browserFileAccessOfThisPlatform();

  /// The open file when it was opened through [browserFiles]: Save writes back into it.
  BrowserFile? _browserFile;

  /// True when Save downloads a copy of the file instead of writing it back: on the web, unless the open file
  /// came from [browserFiles].
  bool get savesByDownload => kIsWeb && _browserFile == null;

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
    isLoading.value = false;
    notifyListeners();
  }

  /// Resets file state to untitled when file is closed.
  void dataFileIsClosed() {
    _browserFile = null;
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
    isLoading.value = true;
    notifyListeners();
    DataSimulator().generateData();
    Data().recalculateBalances();
    isLoading.value = false;
    notifyListeners();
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
          params: <String, String>{'fileType': MyFileSystems.getFileExtension(source.filePath)},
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
    isLoading.value = true;
    notifyListeners();
    await letTheScreenPaint();

    try {
      final bool success = await _loadFromSource(Data(), dataSource);

      if (success) {
        setCurrentFileName(dataSource.filePath);
        currentLoadedFileDateTime.value = await MyFileSystems.getFileModifiedTime(
          dataSource.filePath,
        );
        notifyListeners();
        SchedulerBinding.instance.addPostFrameCallback((Duration _) {
          AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeHomePage);
        });
      }
      return success;
    } catch (e, stackTrace) {
      logger.e('Failed to load file: ${dataSource.filePath}', error: e, stackTrace: stackTrace);
      return false;
    } finally {
      isLoading.value = false;
      notifyListeners();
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
    final BrowserFileAccess? access = browserFiles;
    if (access != null) {
      final bool? reopened = await _reopenBrowserFile(access, dataSource.filePath, mayAsk: mayAsk);
      if (reopened != null) {
        return reopened;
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
      isLoading.value = false;
      notifyListeners();
      // queue changing screen after app loaded
      Future<void>.delayed(const Duration(milliseconds: DurationInMs.quick), () {
        AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeWelcomePage);
      });
    }
  }

  /// Loads the last saved file from preferences.
  Future<void> loadLastFileSaved() async {
    try {
      isLoading.value = true;
      notifyListeners();

      final List<String> mru = PreferenceController.to.mru;
      if (mru.isNotEmpty) {
        final bool loaded = await _reopenRecentFile(DataSource(filePath: mru.first), mayAsk: false);
        if (!loaded) {
          // a file the browser did not reopen never reached loadFile, which ends the loading; and a frame must come
          // for the welcome page to show
          isLoading.value = false;
          notifyListeners();
          SchedulerBinding.instance.ensureVisualUpdate();
          SchedulerBinding.instance.addPostFrameCallback((Duration _) {
            AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeWelcomePage);
          });
        }
        return;
      } else {
        // Once the file is loaded, navigate to the main screen
        isLoading.value = false;
        notifyListeners();

        SchedulerBinding.instance.addPostFrameCallback((Duration _) {
          AppRouter.pushReplacementNamed<dynamic, dynamic>(Constants.routeWelcomePage);
        });
      }
    } catch (e, stackTrace) {
      // Handle error
      logger.e('Error fetching data', error: e, stackTrace: stackTrace);
      isLoading.value = false;
      notifyListeners();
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
    final BrowserFileAccess? access = browserFiles;
    if (access != null) {
      return _openBrowserFile(access.pick);
    }
    PlatformFile? pickedFile;

    final List<String> supportedFileTypes = <String>[
      for (final MoneyFileFormat format in moneyFileFormats) format.extension.substring(1),
    ];

    try {
      // WEB
      if (kIsWeb) {
        pickedFile = await FilePicker.pickFile(type: FileType.any);
      } else
      // Mobile
      if (Platform.isAndroid || Platform.isIOS) {
        // See https://github.com/miguelpruivo/flutter_file_picker/issues/729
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
      logger.e(e.toString());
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
        logger.e(e.toString());
        SnackBarService.displayError(message: e.toString());
      }
    }
    return false;
  }

  /// Opens a file picked with [pickBrowserFile], which the browser can write back to: Save then updates it.
  Future<bool> _openBrowserFile(BrowserFilePicker pickBrowserFile) async {
    final BrowserFile? file;
    try {
      file = await pickBrowserFile(<String>[for (final MoneyFileFormat format in moneyFileFormats) format.extension]);
    } catch (e) {
      logger.e(e.toString());
      SnackBarService.displayError(message: e.toString());
      return false;
    }
    return file != null && await _loadBrowserFile(file);
  }

  /// Reopens the recent file [name] that the browser remembers, asking for access when needed and [mayAsk]
  /// (right after the user's click), which also reports why it did not reopen; null when it remembers no such file.
  Future<bool?> _reopenBrowserFile(BrowserFileAccess access, String name, {required bool mayAsk}) async {
    final BrowserFileReopening reopening;
    try {
      reopening = await access.reopen(name, mayAsk: mayAsk);
    } catch (e) {
      logger.e(e.toString());
      if (mayAsk) {
        SnackBarService.displayError(message: e.toString());
      }
      return false;
    }
    final BrowserFile? file = reopening.file;
    if (file != null) {
      return _loadBrowserFile(file);
    }
    final BrowserFileReopenFailure failure = reopening.failure ?? BrowserFileReopenFailure.missing;
    if (failure == BrowserFileReopenFailure.notRemembered) {
      return null;
    }
    // needsPermission comes only when not asking (startup): reopening from the recent files lets the browser ask
    if (mayAsk && failure != BrowserFileReopenFailure.needsPermission) {
      final String reason = failure == BrowserFileReopenFailure.denied
          ? AppTranslationKeys.browserOpenDenied
          : AppTranslationKeys.browserFileMissing;
      SnackBarService.displayError(message: AppL10n.tr(reason, params: <String, String>{'fileName': name}));
    }
    return false;
  }

  /// Loads [file], opened in the browser, and remembers it for the recent files; Save then writes back into it.
  Future<bool> _loadBrowserFile(BrowserFile file) async {
    if (moneyFileFormatOf(file.name) == null) {
      return false;
    }
    // a file that failed to load must not open as an empty "Untitled" file
    if (!await loadFile(DataSource(filePath: file.name, fileBytes: file.bytes))) {
      return false;
    }
    _browserFile = file;
    currentLoadedFileDateTime.value = await file.modifiedTime();
    notifyListeners();
    try {
      await file.remember();
    } catch (e) {
      // the file is open; only reopening it after a reload is lost
      logger.e(e.toString());
    }
    return true;
  }

  /// Saves the pending changes into the open file, in that file's own format (.mmdb or .mmcsv).
  ///
  /// A file opened in the browser through [browserFiles] is rewritten whole. Other new files and copies that
  /// cannot be written back (mobile, web) go through [onSaveAs], in the open file's format (SQLite for a new
  /// file); on the web that downloads the file.
  /// Refuses (and suggests Save As) when the file vanished or another app changed it since it was opened.
  Future<bool> onSave() async {
    final BrowserFile? browserFile = _browserFile;
    if (browserFile != null) {
      return _saveToBrowserFile(browserFile);
    }
    final String fileNameAndPath = currentLoadedFileName.value;
    if (!_canSaveInPlace(fileNameAndPath)) {
      return onSaveAs(moneyFileFormatOf(fileNameAndPath) ?? sqliteFileFormat);
    }

    final DateTime? modifiedOnDisk = File(fileNameAndPath).existsSync()
        ? await MyFileSystems.getFileModifiedTime(fileNameAndPath)
        : null;
    if (!_isUnchangedSinceLoaded(modifiedOnDisk)) {
      return false;
    }

    // _canSaveInPlace found its format
    final String? errorMessage = await moneyFileFormatOf(fileNameAndPath)!.saveInPlace(Data(), fileNameAndPath);
    if (errorMessage != null) {
      SnackBarService.displayError(autoDismiss: false, message: errorMessage);
      return false;
    }
    trackMutations.reset();
    currentLoadedFileDateTime.value = await MyFileSystems.getFileModifiedTime(fileNameAndPath);
    notifyListeners();
    return true;
  }

  /// Writes all the data back into [browserFile], the open file, in its own format.
  Future<bool> _saveToBrowserFile(BrowserFile browserFile) async {
    try {
      // first, while the user's click still lets the browser ask
      if (!await browserFile.requestWriteAccess()) {
        _reportNotSaved(AppTranslationKeys.browserWriteDenied, browserFile.name);
        return false;
      }
      if (!_isUnchangedSinceLoaded(await browserFile.modifiedTime())) {
        return false;
      }
      // the file opened, so its format is known
      final Uint8List? bytes = await _allDataAsBytes(moneyFileFormatOf(browserFile.name)!);
      if (bytes == null) {
        return false;
      }
      await browserFile.write(bytes);
      _markEverythingSaved();
      currentLoadedFileDateTime.value = await browserFile.modifiedTime();
    } catch (e) {
      SnackBarService.displayError(autoDismiss: false, message: e.toString());
      return false;
    }
    notifyListeners();
    return true;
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

  /// Returns all the data as the content of a file of [format]; null, once the user is told why, when it fails.
  Future<Uint8List?> _allDataAsBytes(MoneyFileFormat format) async {
    final MoneyFileBytes file = await format.toBytes(Data());
    if (file.bytes == null) {
      SnackBarService.displayError(autoDismiss: false, message: file.error ?? '');
    }
    return file.bytes;
  }

  /// Marks the data as matching the file just written: nothing is pending anymore.
  void _markEverythingSaved() {
    MoneyDataIO().markAllSaved(Data());
    trackMutations.reset();
  }

  /// Writes all the data as a new file of [format] at a location the user picks, which becomes the open file.
  Future<bool> onSaveAs(MoneyFileFormat format) async {
    final Uint8List? bytes = await _allDataAsBytes(format);
    if (bytes == null) {
      return false;
    }

    final String? savedPath = await _saveBytesWithDialog(bytes: bytes, extension: format.extension);
    if (savedPath == null) {
      // cancelled: nothing was saved, every change is still pending
      return false;
    }
    _markEverythingSaved();
    // the copy just written is the file now, so a file opened in the browser is no longer saved into
    _browserFile = null;
    if (savedPath.isNotEmpty) {
      setCurrentFileName(savedPath);
      currentLoadedFileDateTime.value = await MyFileSystems.getFileModifiedTime(savedPath);
    }
    return true;
  }

  /// True when [filePath] is a money file (see [moneyFileFormats]) on this computer that can be updated in place.
  ///
  /// On mobile the opened file is a cache copy the OS may purge, and the web only has the bytes of the opened file,
  /// so neither is ever updated in place.
  bool _canSaveInPlace(String filePath) {
    return !kIsWeb && hasRealFilePath && !isPlatformMobile() && moneyFileFormatOf(filePath) != null;
  }

  /// Lets the user pick where to save [bytes]; returns the saved file path, '' when the platform
  /// saved it somewhere without a file path (e.g. a mobile document provider, a web download), or null if cancelled.
  /// [extension] includes the leading dot.
  Future<String?> _saveBytesWithDialog({required Uint8List bytes, required String extension}) async {
    final String suggestedName = hasRealFilePath
        ? '${p.basenameWithoutExtension(currentLoadedFileName.value)}$extension'
        : 'mymoney$extension';
    try {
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
    } catch (e) {
      SnackBarService.displayError(autoDismiss: false, message: e.toString());
      return null;
    }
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
