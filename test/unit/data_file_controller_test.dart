import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/browser_file_access_model.dart';
import 'package:money/shared/presentation/services/browser_file_model.dart';
import 'package:money/shared/presentation/services/browser_file_reopen_failure_enum.dart';
import 'package:money/shared/presentation/services/browser_file_session_service.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/views/panels/dialogs/pending_changes_dialog.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

/// The channel url_launcher uses when no platform implementation is registered, as in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// The channel path_provider uses when no platform implementation is registered, as in tests.
const MethodChannel _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

/// The sample database each test works on a copy of.
const String _sampleFileName = 'integration_test/sample.mmdb';

/// A file the fake picker hands back: only its name and location are known.
final class _FakePickedFile extends PlatformFile {
  /// A picked file called [name] found at [uri].
  _FakePickedFile(this.name, this.uri);

  @override
  final String name;

  @override
  final Uri uri;

  /// The controller only reads the name and the path of a picked file.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A file on the user's disk opened through the fake browser: it records what the app does to it.
class _FakeBrowserDisk {
  /// A file called [name] holding [bytes].
  _FakeBrowserDisk(this.name, this.bytes);

  /// The file name the browser reports.
  final String name;

  /// The content of the file.
  Uint8List bytes;

  /// When the file last changed, null once it is deleted.
  DateTime? modified = DateTime(2024);

  /// Whether the user lets the page change the file.
  bool allowsWriting = true;

  /// Thrown by writing when set.
  Object? writeError;

  /// How many times the app wrote the file.
  int writeCount = 0;
}

/// A Chromium browser that opens [_FakeBrowserDisk] files and remembers them across reloads.
class _FakeBrowser {
  /// The files remembered by name, as the browser keeps them across reloads.
  final Map<String, _FakeBrowserDisk> remembered = <String, _FakeBrowserDisk>{};

  /// The file the user picks; null when the user cancels.
  _FakeBrowserDisk? toPick;

  /// Thrown by picking when set.
  Object? pickError;

  /// The answer to reopening a remembered file when set, instead of the file.
  BrowserFileReopenFailure? refusal;

  /// Thrown by reopening when set.
  Object? reopenError;

  /// Thrown by remembering when set.
  Object? rememberError;

  /// Whether the last reopening was allowed to ask the user.
  bool? lastMayAsk;

  /// The access the app gets to this browser's files.
  BrowserFileAccess get access => BrowserFileAccess(
    pick: (List<String> extensions) async {
      expect(extensions, <String>['.mmdb', '.mmcsv']);
      final Object? error = pickError;
      if (error != null) {
        throw error;
      }
      final _FakeBrowserDisk? disk = toPick;
      return disk == null ? null : _open(disk);
    },
    reopen: (String name, {required bool mayAsk}) async {
      lastMayAsk = mayAsk;
      final Object? error = reopenError;
      if (error != null) {
        throw error;
      }
      final BrowserFileReopenFailure? failure = refusal;
      if (failure != null) {
        return (file: null, failure: failure);
      }
      final _FakeBrowserDisk? disk = remembered[name];
      return disk == null
          ? (file: null, failure: BrowserFileReopenFailure.notRemembered)
          : (file: _open(disk), failure: null);
    },
  );

  /// Hands [disk] to the app as the browser does once the user picked it or allowed reopening it.
  BrowserFile _open(_FakeBrowserDisk disk) => BrowserFile(
    name: disk.name,
    bytes: disk.bytes,
    modifiedTime: () async => disk.modified,
    requestWriteAccess: () async => disk.allowsWriting,
    write: (Uint8List newBytes) async {
      final Object? error = disk.writeError;
      if (error != null) {
        throw error;
      }
      disk.bytes = newBytes;
      disk.writeCount++;
      disk.modified = disk.modified!.add(const Duration(minutes: 1));
    },
    remember: () async {
      final Object? error = rememberError;
      if (error != null) {
        throw error;
      }
      remembered[disk.name] = disk;
    },
  );
}

/// Preferences whose recent files cannot be read, as when the preferences store fails.
class _UnreadablePreferences extends PreferenceController {
  @override
  List<String> get mru => throw StateError('no preferences');
}

/// A file picker that answers with preset results and records what it was asked.
class _FakeFilePicker extends FilePickerPlatform {
  /// The file "picked" by the user, null when the user cancels.
  PlatformFile? fileToPick;

  /// Thrown by [pickFile] when set.
  Object? pickError;

  /// The extensions the last [pickFile] call allowed.
  List<String>? allowedExtensions;

  /// Where [saveFile] writes the bytes, null when the user cancels.
  Uri? saveTo;

  /// Thrown by [saveFile] when set.
  Object? saveError;

  /// The file name [saveFile] last suggested.
  String? suggestedName;

  /// The folder [saveFile] last opened in.
  String? initialDirectory;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.allowedExtensions = allowedExtensions;
    final Object? error = pickError;
    if (error != null) {
      throw error;
    }
    return fileToPick;
  }

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    suggestedName = fileName;
    this.initialDirectory = initialDirectory;
    final Object? error = saveError;
    if (error != null) {
      throw error;
    }
    final Uri? destination = saveTo;
    if (destination != null && destination.isScheme('file')) {
      File(destination.toFilePath()).writeAsBytesSync(bytes);
    }
    return destination;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late String samplePath;
  late PreferenceController preferences;
  late DataFileController controller;
  late _FakeFilePicker picker;
  late FilePickerPlatform originalPicker;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = PreferenceController();
    NavigationController(preferences: preferences);
    await preferences.init();
    controller = DataFileController();
    Data().clearExistingData();
    folder = Directory.systemTemp.createTempSync('data_file_controller');
    samplePath = '${folder.path}/sample.mmdb';
    File(_sampleFileName).copySync(samplePath);
    originalPicker = FilePickerPlatform.instance;
    picker = _FakeFilePicker();
    FilePickerPlatform.instance = picker;
  });

  tearDown(() {
    FilePickerPlatform.instance = originalPicker;
    SnackBarService.clearQueue();
    Data().clearExistingData();
    folder.deleteSync(recursive: true);
    PreferenceController.instance = null;
    NavigationController.instance = null;
    DataFileController.instance = null;
  });

  /// Pumps an app with the home and welcome routes, starting on a blank page.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: AppRouter.navigatorKey,
        scaffoldMessengerKey: SnackBarService.scaffoldKey,
        routes: <String, WidgetBuilder>{
          Constants.routeHomePage: (BuildContext _) => const Scaffold(body: SizedBox(key: Key('home'))),
          Constants.routeWelcomePage: (BuildContext _) => const Scaffold(body: SizedBox(key: Key('welcome'))),
        },
        home: const Scaffold(body: SizedBox(key: Key('start'))),
      ),
    );
  }

  /// Runs [action] with real I/O, then lets the app react to it.
  Future<T> run<T>(WidgetTester tester, Future<T> Function() action) async {
    final T result = (await tester.runAsync(action)) as T;
    await tester.pumpAndSettle();
    return result;
  }

  /// Loads the sample copy as the open file.
  Future<void> loadSample(WidgetTester tester) async {
    expect(await run(tester, () => controller.loadFile(DataSource(filePath: samplePath))), isTrue);
  }

  /// Makes one pending change by adding an account named [name].
  Account addAccount([String name = 'Added by test']) {
    final Account account = Data().accounts.addNewAccount(name);
    expect(controller.trackMutations.isMutated(), isTrue);
    return account;
  }

  /// Answers the unsaved changes dialog with the button labeled by [buttonKey].
  Future<void> answerUnsavedChanges(WidgetTester tester, String buttonKey) async {
    await tester.pumpAndSettle();
    expect(find.text(AppL10n.tr(AppTranslationKeys.unsavedChanges)), findsOneWidget);
    await tester.tap(find.text(AppL10n.tr(buttonKey)));
    await tester.pumpAndSettle();
  }

  /// Lets real I/O and the app run until [pending] is done, then returns its result.
  Future<bool> finish(WidgetTester tester, Future<bool> pending) async {
    bool done = false;
    unawaited(pending.whenComplete(() => done = true));
    for (int attempt = 0; attempt < 200 && !done; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(done, isTrue, reason: 'the action never finished');
    await tester.pumpAndSettle();
    return pending;
  }

  /// Records the URLs the app asks the platform to open.
  List<String> recordLaunchedUrls(WidgetTester tester) {
    final List<String> launched = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, (MethodCall call) async {
      launched.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, null));
    return launched;
  }

  /// Makes path_provider report [path] as the temporary folder.
  void useTemporaryFolder(WidgetTester tester, String path) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _pathProviderChannel,
      (MethodCall call) async => path,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProviderChannel, null));
  }

  /// True when the snack bar shows [text].
  bool showsMessage(String text) => find.textContaining(text).evaluate().isNotEmpty;

  group('file state', () {
    test('a new "Untitled" file has no real path to save to', () {
      expect(controller.hasRealFilePath, isFalse);

      controller.setCurrentFileName('/data/mymoney.mmdb');
      expect(controller.hasRealFilePath, isTrue);
      expect(preferences.mru.first, '/data/mymoney.mmdb');
    });

    test('the next save folder is the open database or archive folder, else the current folder', () async {
      expect(await controller.generateNextFolderToSaveTo(), '.');

      controller.setCurrentFileName('/data/mymoney.mmdb');
      expect(await controller.generateNextFolderToSaveTo(), '/data');

      controller.setCurrentFileName('/archive/mymoney.mmcsv');
      expect(await controller.generateNextFolderToSaveTo(), '/archive');

      controller.setCurrentFileName('/import/mymoney.json');
      expect(await controller.generateNextFolderToSaveTo(), '.');
    });

    test('closing resets the name, date, pending changes and data', () {
      int notifications = 0;
      controller.addListener(() => notifications++);
      controller.setCurrentFileName('/data/mymoney.mmdb');
      controller.currentLoadedFileDateTime.value = DateTime(2024);
      Data().accounts.addNewAccount('Checking');

      controller.closeFile();

      expect(controller.currentLoadedFileName.value, Constants.untitledFileName);
      expect(controller.currentLoadedFileDateTime.value, isNull);
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.isLoading.value, isFalse);
      expect(Data().accounts.isEmpty, isTrue);
      expect(notifications, greaterThan(1));
    });

    test('the data layer reaches the controller through its hooks', () {
      int notifications = 0;
      controller.addListener(() => notifications++);
      controller.setCurrentFileName('/data/mymoney.mmdb');

      DataAccess.onDataChanged();
      expect(notifications, 2);

      DataAccess.onFileClosed();
      expect(controller.currentLoadedFileName.value, Constants.untitledFileName);
      expect(DataFileController.to, same(controller));
      expect(controller.lastUpdateAsString, '${controller.trackMutations.lastDateTimeChanged}');
    });

    test('a controller is created on first use', () {
      DataFileController.instance = null;
      final DataFileController created = DataFileController.to;
      expect(DataFileController.instance, same(created));
      expect(DataFileController.to, same(created));
    });

    test('demo data fills the accounts and stops loading', () async {
      await controller.loadDemoData();

      expect(Data().accounts.isEmpty, isFalse);
      expect(Data().transactions.isEmpty, isFalse);
      expect(controller.isLoading.value, isFalse);
    });
  });

  group('open', () {
    testWidgets('loading a database names it, dates it and shows the home page', (WidgetTester tester) async {
      await pumpApp(tester);
      // the spinner shows before any table loads, and goes once the file is open
      final List<(bool, bool)> loadingAndHasAccounts = <(bool, bool)>[];
      void recordLoading() => loadingAndHasAccounts.add((controller.isLoading.value, Data().accounts.isNotEmpty));
      controller.isLoading.addListener(recordLoading);
      addTearDown(() => controller.isLoading.removeListener(recordLoading));

      await loadSample(tester);

      expect(loadingAndHasAccounts, contains((true, false)));
      expect(loadingAndHasAccounts.last, (false, true));
      expect(controller.currentLoadedFileName.value, samplePath);
      expect(controller.currentLoadedFileDateTime.value, File(samplePath).statSync().modified);
      expect(preferences.mru.first, samplePath);
      expect(Data().accounts.isEmpty, isFalse);
      expect(controller.isLoading.value, isFalse);
      expect(find.byKey(const Key('home')), findsOneWidget);
    });

    testWidgets('an unsupported file does not open', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(await run(tester, () => controller.loadFile(DataSource(filePath: '${folder.path}/x.txt'))), isFalse);

      expect(controller.hasRealFilePath, isFalse);
      expect(find.byKey(const Key('start')), findsOneWidget);
      expect(
        showsMessage(
          AppL10n.tr(AppTranslationKeys.unsupportedFileType, params: <String, String>{'fileType': '.txt'}),
        ),
        isTrue,
      );
    });

    testWidgets('at launch, with no recent file, the welcome page shows', (WidgetTester tester) async {
      await pumpApp(tester);

      await run(tester, controller.loadLastFileSaved);

      expect(controller.isLoading.value, isFalse);
      expect(find.byKey(const Key('welcome')), findsOneWidget);
    });

    testWidgets('at launch, the most recent file opens', (WidgetTester tester) async {
      await pumpApp(tester);
      preferences.addToMRU(samplePath);

      await run(tester, () => controller.start(preferences));

      expect(controller.currentLoadedFileName.value, samplePath);
      expect(find.byKey(const Key('home')), findsOneWidget);
    });

    testWidgets('at launch, a recent file that is gone leads to the welcome page', (WidgetTester tester) async {
      await pumpApp(tester);
      preferences.addToMRU('${folder.path}/gone.mmdb');

      await run(tester, controller.loadLastFileSaved);

      expect(controller.hasRealFilePath, isFalse);
      expect(find.byKey(const Key('welcome')), findsOneWidget);
    });

    testWidgets('at launch, a failure reading the recent files leads to the welcome page', (WidgetTester tester) async {
      await pumpApp(tester);
      _UnreadablePreferences();
      addTearDown(() => PreferenceController.instance = preferences);

      await run(tester, controller.loadLastFileSaved);

      expect(controller.isLoading.value, isFalse);
      expect(find.byKey(const Key('welcome')), findsOneWidget);
    });

    testWidgets('opening a picked database loads it, the picker limited to data files', (WidgetTester tester) async {
      await pumpApp(tester);
      picker.fileToPick = _FakePickedFile('sample.mmdb', Uri.file(samplePath));

      expect(await run(tester, controller.onFileOpen), isTrue);

      expect(picker.allowedExtensions, containsAll(<String>['mmdb', 'mmcsv']));
      expect(controller.currentLoadedFileName.value, samplePath);
    });

    testWidgets('opening does nothing when the user cancels or picks another kind of file', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      expect(await run(tester, controller.onFileOpen), isFalse);

      picker.fileToPick = _FakePickedFile('notes.json', Uri.file('${folder.path}/notes.json'));
      expect(await run(tester, controller.onFileOpen), isFalse);
      expect(controller.hasRealFilePath, isFalse);
    });

    testWidgets('a picker failure is reported', (WidgetTester tester) async {
      await pumpApp(tester);
      picker.pickError = Exception('picker broke');

      expect(await run(tester, controller.onFileOpen), isFalse);

      expect(showsMessage('picker broke'), isTrue);
    });

    testWidgets('opening a recent file loads it', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(await run(tester, () => controller.loadFileFromPath(DataSource(filePath: samplePath))), isTrue);

      expect(controller.currentLoadedFileName.value, samplePath);
    });
  });

  group('unsaved changes', () {
    test('with no app to ask in, pending changes are kept', () async {
      addAccount();

      expect(await controller.confirmUnsavedChanges(), isFalse);
      expect(await MyWindowManager.confirmClose(), isFalse);
    });

    testWidgets('Cancel keeps the open file and its changes', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      final Future<bool> opening = controller.loadFileFromPath(DataSource(filePath: samplePath));
      await answerUnsavedChanges(tester, AppTranslationKeys.cancel);

      expect(await finish(tester, opening), isFalse);
      expect(controller.trackMutations.isMutated(), isTrue);
      expect(Data().accounts.getByName('Added by test'), isNotNull);
    });

    testWidgets('Discard drops the changes and closes the file', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      final Future<bool> closing = controller.onFileClose();
      await answerUnsavedChanges(tester, AppTranslationKeys.discardChanges);

      expect(await finish(tester, closing), isTrue);
      expect(controller.hasRealFilePath, isFalse);
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(Data().accounts.isEmpty, isTrue);
    });

    testWidgets('Save writes the changes into the open file before continuing', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      final Future<bool> closing = controller.onFileClose();
      await answerUnsavedChanges(tester, AppTranslationKeys.save);

      expect(await finish(tester, closing), isTrue);
      expect(controller.hasRealFilePath, isFalse);

      await loadSample(tester);
      expect(Data().accounts.getByName('Added by test'), isNotNull);
    });

    testWidgets('closing with nothing pending closes right away', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);

      expect(await run(tester, controller.onFileClose), isTrue);

      expect(controller.hasRealFilePath, isFalse);
      expect(find.text(AppL10n.tr(AppTranslationKeys.unsavedChanges)), findsNothing);
    });

    testWidgets('a new file starts with one bank account, shown in the accounts view', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);

      expect(await run(tester, controller.onFileNew), isTrue);
      // the jump to the accounts view finishes once its preferences are stored
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));

      expect(controller.hasRealFilePath, isFalse);
      expect(Data().accounts.iterableList().map((Account a) => a.fieldName.value), <String>[
        AppL10n.tr(AppTranslationKeys.newBankAccount),
      ]);
      expect(NavigationController.to.currentView, ViewId.viewAccounts);
    });

    testWidgets('a new file is not started when the user cancels', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      final Future<bool> creating = controller.onFileNew();
      await answerUnsavedChanges(tester, AppTranslationKeys.cancel);

      expect(await finish(tester, creating), isFalse);
      expect(controller.currentLoadedFileName.value, samplePath);

      final Future<bool> opening = controller.onFileOpen();
      await answerUnsavedChanges(tester, AppTranslationKeys.cancel);
      expect(await finish(tester, opening), isFalse);
    });
  });

  group('save', () {
    /// Saves the loaded data with Save As CSV-ZIP into the test folder and returns the archive path.
    Future<String> saveAsArchive(WidgetTester tester) async {
      final String archivePath = '${folder.path}/archive.mmcsv';
      picker.saveTo = Uri.file(archivePath);
      expect(await run(tester, () => controller.onSaveAs(csvZipFileFormat)), isTrue);
      return archivePath;
    }

    testWidgets('saving updates the open database in place', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      expect(await run(tester, controller.onSave), isTrue);

      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.currentLoadedFileDateTime.value, File(samplePath).statSync().modified);
      final Data reloaded = Data();
      reloaded.clearExistingData();
      expect(
        await run(tester, () => MoneyDataIO().loadFromSql(reloaded, filePath: samplePath, fileBytes: Uint8List(0))),
        isTrue,
      );
      expect(reloaded.accounts.getByName('Added by test'), isNotNull);
    });

    testWidgets('saving shows its progress, and a second save waits for the one running', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await loadSample(tester);
      final Account added = addAccount();
      final Finder progress = find.text(AppL10n.tr(AppTranslationKeys.savingFile));
      // another app holds the file for now, as a sync client may: the save waits for it, showing its progress
      final Database otherApp = sqlite3.open(samplePath)..execute('BEGIN EXCLUSIVE');

      final Future<bool> saving = controller.onSave();
      // pressed again while the first save runs: it waits, so the same rows are not written twice
      final Future<bool> savingAgain = controller.onSave();
      for (int attempt = 0; attempt < 200 && progress.evaluate().isEmpty; attempt++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump();
      }
      expect(progress, findsOneWidget);
      expect(find.text('sample.mmdb'), findsOneWidget);

      // an edit made while the file is written is not in it, so it stays pending
      added.recordEdit(() => added.fieldName.value = 'Renamed while saving');
      otherApp
        ..execute('COMMIT')
        ..close();
      expect(await finish(tester, saving), isTrue);
      expect(added.mutation, MutationType.changed);
      expect(controller.trackMutations.changed, 1);

      expect(await finish(tester, savingAgain), isTrue);
      expect(progress, findsNothing);
      expect(controller.trackMutations.isMutated(), isFalse);
      final Database saved = sqlite3.open(samplePath);
      expect(
        saved.select('SELECT Name FROM Accounts WHERE Id = ${added.uniqueId}').single['Name'],
        'Renamed while saving',
      );
      saved.close();
    });

    testWidgets('saving without a window still writes the file, with no progress to show', (
      WidgetTester tester,
    ) async {
      await loadSample(tester);
      addAccount();
      expect(AppRouter.context, isNull);

      expect(await run(tester, controller.onSave), isTrue);

      expect(controller.trackMutations.isMutated(), isFalse);
    });

    testWidgets('Save in the review of the changes closes it, then saves', (WidgetTester tester) async {
      // a desktop window, tall enough for the review and its buttons
      tester.view
        ..physicalSize = const Size(1100, 1000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();
      PendingChangesDialog.show(tester.element(find.byKey(const Key('home'))));
      await tester.pumpAndSettle();
      expect(find.byType(PendingChangesDialog), findsOneWidget);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.save)));
      // past its closing animation; the save's progress keeps turning, so the app never settles meanwhile
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PendingChangesDialog), findsNothing);

      for (int attempt = 0; attempt < 200 && controller.trackMutations.isMutated(); attempt++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(controller.trackMutations.isMutated(), isFalse);
    });

    testWidgets('saving refuses when the file is gone', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();
      File(samplePath).deleteSync();

      expect(await run(tester, controller.onSave), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(
        showsMessage(
          AppL10n.tr(AppTranslationKeys.fileNoLongerExists, params: <String, String>{'fileName': samplePath}),
        ),
        isTrue,
      );
    });

    testWidgets('saving refuses when another app changed the file', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();
      controller.currentLoadedFileDateTime.value = DateTime(2000);

      expect(await run(tester, controller.onSave), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(
        showsMessage(
          AppL10n.tr(AppTranslationKeys.fileChangedOnDisk, params: <String, String>{'fileName': samplePath}),
        ),
        isTrue,
      );
    });

    testWidgets('saving a new file asks where, and the saved file becomes the open file', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      addAccount('Fresh');
      final String savedPath = '${folder.path}/saved.mmdb';
      picker.saveTo = Uri.file(savedPath);

      expect(await run(tester, controller.onSave), isTrue);

      expect(picker.suggestedName, 'mymoney.mmdb');
      expect(picker.initialDirectory, isNull);
      expect(controller.currentLoadedFileName.value, savedPath);
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(folder.listSync().where((FileSystemEntity e) => e.path.contains('fmoney_')), isEmpty);
      final Data reloaded = Data();
      reloaded.clearExistingData();
      expect(
        await run(tester, () => MoneyDataIO().loadFromSql(reloaded, filePath: savedPath, fileBytes: Uint8List(0))),
        isTrue,
      );
      expect(reloaded.accounts.getByName('Fresh'), isNotNull);
    });

    testWidgets('Save As suggests the open file name and folder', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      await loadSample(tester);
      picker.saveTo = Uri.file('${folder.path}/copy.mmdb');

      expect(await run(tester, () => controller.onSaveAs(sqliteFileFormat)), isTrue);

      expect(picker.suggestedName, 'sample.mmdb');
      expect(picker.initialDirectory, folder.path);
      expect(controller.currentLoadedFileName.value, '${folder.path}/copy.mmdb');
    });

    testWidgets('Save As keeps the changes pending when the user cancels', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      addAccount();

      expect(await run(tester, () => controller.onSaveAs(sqliteFileFormat)), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(controller.hasRealFilePath, isFalse);
    });

    testWidgets('Save As to a location without a path saves but keeps the file name', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      addAccount();
      picker.saveTo = Uri.parse('content://documents/mymoney.mmdb');

      expect(await run(tester, () => controller.onSaveAs(sqliteFileFormat)), isTrue);

      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.hasRealFilePath, isFalse);
    });

    testWidgets('a save dialog failure is reported and nothing is saved', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      addAccount();
      picker.saveError = Exception('dialog broke');

      expect(await run(tester, () => controller.onSaveAs(sqliteFileFormat)), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(showsMessage('dialog broke'), isTrue);
    });

    testWidgets('Save As CSV-ZIP writes an archive that becomes the open file', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      addAccount();

      final String archivePath = await saveAsArchive(tester);

      expect(picker.suggestedName, 'sample.mmcsv');
      expect(controller.currentLoadedFileName.value, archivePath);
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.currentLoadedFileDateTime.value, File(archivePath).statSync().modified);
      expect(await run(tester, () => controller.loadFile(DataSource(filePath: archivePath))), isTrue);
      expect(Data().accounts.getByName('Added by test'), isNotNull);
    });

    testWidgets('Save As CSV-ZIP keeps the changes pending when the user cancels', (WidgetTester tester) async {
      await pumpApp(tester);
      addAccount();

      expect(await run(tester, () => controller.onSaveAs(csvZipFileFormat)), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(controller.hasRealFilePath, isFalse);
    });

    testWidgets('saving an open archive updates it in place and keeps a backup', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      final String archivePath = await saveAsArchive(tester);
      final List<int> firstSave = File(archivePath).readAsBytesSync();
      picker.saveTo = null;
      addAccount();

      expect(await run(tester, controller.onSave), isTrue);

      expect(picker.suggestedName, 'sample.mmcsv', reason: 'saving in place must not ask where');
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.currentLoadedFileDateTime.value, File(archivePath).statSync().modified);
      expect(File('$archivePath.bak').readAsBytesSync(), firstSave);
      expect(File('$archivePath.tmp').existsSync(), isFalse);
      expect(await run(tester, () => controller.loadFile(DataSource(filePath: archivePath))), isTrue);
      expect(Data().accounts.getByName('Added by test'), isNotNull);
    });

    testWidgets('saving an open archive refuses when another app changed it', (WidgetTester tester) async {
      await pumpApp(tester);
      await loadSample(tester);
      final String archivePath = await saveAsArchive(tester);
      final List<int> savedBytes = File(archivePath).readAsBytesSync();
      addAccount();
      controller.currentLoadedFileDateTime.value = DateTime(2000);

      expect(await run(tester, controller.onSave), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(File(archivePath).readAsBytesSync(), savedBytes);
      expect(
        showsMessage(
          AppL10n.tr(AppTranslationKeys.fileChangedOnDisk, params: <String, String>{'fileName': archivePath}),
        ),
        isTrue,
      );
    });
  });

  group('browser file', () {
    late _FakeBrowser browser;

    setUp(() {
      browser = _FakeBrowser();
      controller.browserFiles = BrowserFileSession(browser.access);
    });

    /// Opens, through the fake browser, a file called [name] holding the sample as a CSV-ZIP archive (or [bytes]),
    /// and returns it; [opened] is what opening it should answer.
    Future<_FakeBrowserDisk> openInBrowser(
      WidgetTester tester, {
      String name = 'budget.mmcsv',
      Uint8List? bytes,
      bool opened = true,
    }) async {
      await loadSample(tester);
      final _FakeBrowserDisk disk = _FakeBrowserDisk(
        name,
        bytes ?? (await tester.runAsync(() => MoneyDataIO().csvZipBytes(Data())))!.bytes!,
      );
      browser.toPick = disk;
      expect(await run(tester, controller.onFileOpen), opened);
      return disk;
    }

    /// Reads [disk] back as a CSV-ZIP archive into fresh data.
    Future<Data> reread(WidgetTester tester, _FakeBrowserDisk disk) async {
      final Data reloaded = Data();
      reloaded.clearExistingData();
      await run(tester, () => MoneyDataIO().loadFromZippedCsv(reloaded, '', disk.bytes));
      return reloaded;
    }

    /// True when the message of [translationKey] about budget.mmcsv, the file [openInBrowser] opens, is shown.
    bool showsMessageAboutBudget(String translationKey) =>
        showsMessage(AppL10n.tr(translationKey, params: <String, String>{'fileName': 'budget.mmcsv'}));

    /// Reopens budget.mmcsv from the recent files, as the user does by clicking it; returns whether it opened.
    Future<bool> reopenBudget(WidgetTester tester) =>
        run(tester, () => controller.loadFileFromPath(DataSource(filePath: 'budget.mmcsv')));

    testWidgets('a file opened in the browser loads, and saving writes it back whole', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);

      expect(controller.currentLoadedFileName.value, 'budget.mmcsv');
      expect(controller.currentLoadedFileDateTime.value, disk.modified);
      expect(controller.savesByDownload, isFalse);
      addAccount();

      expect(await run(tester, controller.onSave), isTrue);

      expect(disk.writeCount, 1);
      expect(controller.trackMutations.isMutated(), isFalse);
      expect(controller.currentLoadedFileDateTime.value, disk.modified);
      expect((await reread(tester, disk)).accounts.getByName('Added by test'), isNotNull);

      // a second save is accepted too: the file changed only by the app's own save
      addAccount('Second');
      expect(await run(tester, controller.onSave), isTrue);
      expect(disk.writeCount, 2);
    });

    testWidgets('a SQLite file opened in the browser is written back as SQLite', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      final _FakeBrowserDisk disk = await openInBrowser(
        tester,
        name: samplePath,
        bytes: File(samplePath).readAsBytesSync(),
      );
      addAccount();

      expect(await run(tester, controller.onSave), isTrue);

      expect(String.fromCharCodes(disk.bytes.take(6)), 'SQLite');
      expect(controller.trackMutations.isMutated(), isFalse);
    });

    testWidgets('a SQLite file that cannot be written is reported and nothing is saved', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, '${folder.path}/no_such_folder');
      final _FakeBrowserDisk disk = await openInBrowser(
        tester,
        name: samplePath,
        bytes: File(samplePath).readAsBytesSync(),
      );
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
      expect(controller.trackMutations.isMutated(), isTrue);
    });

    testWidgets('cancelling the browser picker opens nothing', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(await run(tester, controller.onFileOpen), isFalse);

      expect(controller.hasRealFilePath, isFalse);
    });

    testWidgets('a browser picker failure is reported', (WidgetTester tester) async {
      await pumpApp(tester);
      browser.pickError = Exception('picker broke');

      expect(await run(tester, controller.onFileOpen), isFalse);

      expect(showsMessage('picker broke'), isTrue);
    });

    testWidgets('a picked file that is no money file is not opened', (WidgetTester tester) async {
      await pumpApp(tester);
      await openInBrowser(tester, name: 'notes.txt', opened: false);

      expect(controller.savesByDownload, isFalse);
      expect(controller.currentLoadedFileName.value, samplePath);
    });

    testWidgets('a damaged file is not opened, nor written back later', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      final _FakeBrowserDisk disk = await openInBrowser(
        tester,
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        opened: false,
      );
      addAccount();
      picker.saveTo = null;

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
    });

    testWidgets('saving refuses when the browser is not allowed to change the file', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      disk.allowsWriting = false;
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
      expect(controller.trackMutations.isMutated(), isTrue);
      expect(showsMessageAboutBudget(AppTranslationKeys.browserWriteDenied), isTrue);
    });

    testWidgets('saving refuses when the opened file is gone', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      disk.modified = null;
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
      expect(showsMessageAboutBudget(AppTranslationKeys.fileNoLongerExists), isTrue);
    });

    testWidgets('saving refuses when another app changed the opened file', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      disk.modified = DateTime(2030);
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
      expect(showsMessageAboutBudget(AppTranslationKeys.fileChangedOnDisk), isTrue);
    });

    testWidgets('a failed write is reported and the changes stay pending', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      disk.writeError = Exception('disk full');
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(controller.trackMutations.isMutated(), isTrue);
      expect(showsMessage('disk full'), isTrue);
    });

    testWidgets('after closing, the opened file is no longer written back', (WidgetTester tester) async {
      await pumpApp(tester);
      useTemporaryFolder(tester, folder.path);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      controller.closeFile();
      addAccount();

      expect(await run(tester, controller.onSave), isFalse);

      expect(disk.writeCount, 0);
    });

    /// Opens the sample through the fake browser, then forgets the open file and data, as when the page reloads.
    Future<_FakeBrowserDisk> openThenReload(WidgetTester tester) async {
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      expect(browser.remembered.keys, <String>['budget.mmcsv']);
      expect(preferences.mru.first, 'budget.mmcsv');
      controller.closeFile();
      return disk;
    }

    testWidgets('a recent file opened in the browser reopens after a reload and saves back', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openThenReload(tester);

      expect(await reopenBudget(tester), isTrue);

      expect(browser.lastMayAsk, isTrue);
      expect(controller.currentLoadedFileName.value, 'budget.mmcsv');
      expect(controller.savesByDownload, isFalse);
      addAccount();
      expect(await run(tester, controller.onSave), isTrue);
      expect(disk.writeCount, 1);
    });

    testWidgets('at launch, the last file reopens when the browser still allows it, without asking', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openThenReload(tester);

      await run(tester, controller.loadLastFileSaved);

      expect(browser.lastMayAsk, isFalse);
      expect(controller.currentLoadedFileName.value, 'budget.mmcsv');
      expect(find.byKey(const Key('home')), findsOneWidget);
    });

    testWidgets('at launch, a file the browser must ask for again waits on the welcome page', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openThenReload(tester);
      browser.refusal = BrowserFileReopenFailure.needsPermission;

      await run(tester, controller.loadLastFileSaved);

      expect(controller.hasRealFilePath, isFalse);
      expect(find.byKey(const Key('welcome')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('at launch, a failure reopening the last file leads quietly to the welcome page', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await openThenReload(tester);
      browser.reopenError = Exception('store broke');

      await run(tester, controller.loadLastFileSaved);

      expect(find.byKey(const Key('welcome')), findsOneWidget);
      expect(showsMessage('store broke'), isFalse);
    });

    testWidgets('reopening a recent file the user does not allow is reported', (WidgetTester tester) async {
      await pumpApp(tester);
      await openThenReload(tester);
      browser.refusal = BrowserFileReopenFailure.denied;

      expect(await reopenBudget(tester), isFalse);

      expect(showsMessageAboutBudget(AppTranslationKeys.browserOpenDenied), isTrue);
    });

    testWidgets('reopening a recent file that is gone is reported', (WidgetTester tester) async {
      await pumpApp(tester);
      await openThenReload(tester);
      browser.refusal = BrowserFileReopenFailure.missing;

      expect(await reopenBudget(tester), isFalse);

      expect(showsMessageAboutBudget(AppTranslationKeys.browserFileMissing), isTrue);
    });

    testWidgets('a failure reopening a recent file is reported', (WidgetTester tester) async {
      await pumpApp(tester);
      await openThenReload(tester);
      browser.reopenError = Exception('store broke');

      expect(await reopenBudget(tester), isFalse);

      expect(showsMessage('store broke'), isTrue);
    });

    testWidgets('a recent file the browser does not remember opens from its path', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(await run(tester, () => controller.loadFileFromPath(DataSource(filePath: samplePath))), isTrue);

      expect(controller.currentLoadedFileName.value, samplePath);
      expect(controller.savesByDownload, isFalse);
    });

    testWidgets('a file the browser cannot remember still opens', (WidgetTester tester) async {
      await pumpApp(tester);
      browser.rememberError = Exception('store full');

      await openInBrowser(tester);

      expect(browser.remembered, isEmpty);
      expect(controller.currentLoadedFileName.value, 'budget.mmcsv');
    });

    testWidgets('after Save As, saving goes to the copy, not the opened file', (WidgetTester tester) async {
      await pumpApp(tester);
      final _FakeBrowserDisk disk = await openInBrowser(tester);
      final String copyPath = '${folder.path}/copy.mmcsv';
      picker.saveTo = Uri.file(copyPath);
      expect(await run(tester, () => controller.onSaveAs(csvZipFileFormat)), isTrue);
      addAccount();

      expect(await run(tester, controller.onSave), isTrue);

      expect(disk.writeCount, 0);
      expect(controller.currentLoadedFileName.value, copyPath);
    });
  });

  testWidgets('showing the file location opens the folder of the open file', (WidgetTester tester) async {
    final List<String> launched = recordLaunchedUrls(tester);
    await pumpApp(tester);
    controller.setCurrentFileName(samplePath);

    await run(tester, controller.onShowFileLocation);

    expect(launched, <String>[Uri.file(folder.path).toString()]);
  });

  testWidgets('dangling transfers found while loading are reported in a lasting warning', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    Data().onDanglingTransfersFound!(3);
    await tester.pump(const Duration(milliseconds: DurationInMs.quick));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(AppL10n.tr(AppTranslationKeys.danglingTransfers)), findsOneWidget);
    expect(
      showsMessage(AppL10n.tr(AppTranslationKeys.danglingTransfersFound, params: <String, String>{'count': '3'})),
      isTrue,
    );
  });
}
