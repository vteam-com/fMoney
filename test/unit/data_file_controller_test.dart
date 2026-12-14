import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/data_source_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/money_data_io_service.dart';
import 'package:money/shared/presentation/services/money_file_formats_helper.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

      await loadSample(tester);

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
