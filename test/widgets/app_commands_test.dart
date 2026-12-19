import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/app_bar_widget.dart';
import 'package:money/views/shell/app_commands_helper.dart';
import 'package:money/widgets/components/grouped_row_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

/// The channel url_launcher uses when no platform implementation is registered, as in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// The channel path_provider uses when no platform implementation is registered, as in tests.
const MethodChannel _pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

/// The sample database the Open command loads a copy of.
const String _sampleFileName = 'integration_test/sample.mmdb';

/// The key of the toolbar's file menu button.
const Key _fileMenuKey = Key('key_menu_button');

/// Narrow window width, as on a phone.
const double _narrowWidth = 360;

/// A file the fake picker hands back: only its name and location are known.
final class _FakePickedFile extends PlatformFile {
  /// A picked file called [name] found at [uri].
  _FakePickedFile(this.name, this.uri);

  @override
  final String name;

  @override
  final Uri uri;

  /// The app only reads the name and the path of a picked file.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A file picker that answers with preset results and records what it was asked.
class _FakeFilePicker extends FilePickerPlatform {
  /// The file "picked" by the user, null when the user cancels.
  PlatformFile? fileToPick;

  /// Where [saveFile] writes the bytes, null when the user cancels.
  Uri? saveTo;

  /// The file names [saveFile] suggested, one per call.
  final List<String> suggestedNames = <String>[];

  /// Answers the open dialog with [fileToPick].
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
  }) async => fileToPick;

  /// Answers the save dialog with [saveTo], writing the bytes there.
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
    suggestedNames.add(fileName);
    final Uri? destination = saveTo;
    if (destination != null) {
      File(destination.toFilePath()).writeAsBytesSync(bytes);
    }
    return destination;
  }
}

void main() {
  late AppServices services;
  late Directory folder;
  late _FakeFilePicker picker;
  late FilePickerPlatform originalPicker;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    resetTestData();
    services = createTestServices();
    await services.preferenceController.init();
    folder = Directory.systemTemp.createTempSync('app_commands');
    originalPicker = FilePickerPlatform.instance;
    picker = _FakeFilePicker();
    FilePickerPlatform.instance = picker;
  });

  tearDown(() {
    FilePickerPlatform.instance = originalPicker;
    folder.deleteSync(recursive: true);
    disposeTestServices(services);
  });

  /// Pumps the home toolbar in a window [width] wide; every other route is a page showing its name.
  Future<void> pumpToolbar(WidgetTester tester, {double width = 1100}) async {
    setTestWindowSize(tester, Size(width, 700));
    await tester.pumpWidget(
      AppScope(
        services: services,
        // the app's keyboard shortcuts, as main.dart binds them
        child: CallbackShortcuts(
          bindings: appCommandShortcuts(),
          child: Focus(
            autofocus: true,
            child: MaterialApp(
              navigatorKey: AppRouter.navigatorKey,
              navigatorObservers: <NavigatorObserver>[AppRouter.routeObserver],
              scaffoldMessengerKey: SnackBarService.scaffoldKey,
              theme: services.themeController.themeData,
              home: const Scaffold(appBar: MyAppBar(), body: SizedBox()),
              onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(
                settings: settings,
                builder: (BuildContext _) => Scaffold(body: Text(settings.name ?? '')),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Presses [key] while holding [modifier] (Ctrl or Cmd), then lets the app settle.
  Future<void> pressShortcut(WidgetTester tester, LogicalKeyboardKey modifier, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(modifier);
    await tester.pumpAndSettle();
  }

  /// Opens the menu behind [menuButton] and picks the item captioned by the translation of [captionKey], then lets
  /// the app settle; without [settle], only one frame passes, for a command whose spinner turns until real I/O ends.
  Future<void> choose(WidgetTester tester, Finder menuButton, String captionKey, {bool settle = true}) async {
    await tester.tap(menuButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.tr(captionKey)).last);
    await (settle ? tester.pumpAndSettle() : tester.pump());
  }

  /// Lets real I/O and the app run until [isDone] holds.
  Future<void> waitFor(WidgetTester tester, bool Function() isDone) async {
    for (int attempt = 0; attempt < 300 && !isDone(); attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(isDone(), isTrue, reason: 'the command never finished');
    await tester.pumpAndSettle();
  }

  /// Makes path_provider report [folder] as the temporary folder.
  void useTemporaryFolder(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      _pathProviderChannel,
      (MethodCall call) async => folder.path,
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pathProviderChannel, null));
  }

  testWidgets('New drops the open data, after asking, for an untitled file with one new account', (
    WidgetTester tester,
  ) async {
    createTestAccount('Old');
    await pumpToolbar(tester);

    await choose(tester, find.byKey(_fileMenuKey), AppTranslationKeys.newMenuItem);
    // The old file has a pending change: the user drops it
    expect(find.text(AppL10n.tr(AppTranslationKeys.unsavedChanges)), findsOneWidget);
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.discardChanges)));
    await tester.pumpAndSettle();

    expect(find.text(Constants.routeHomePage), findsOneWidget);
    expect(
      Data().accounts.iterableList().map((Account a) => a.fieldName.value),
      <String>[AppL10n.tr(AppTranslationKeys.newBankAccount)],
    );
  });

  testWidgets('Open loads the picked database and shows the home page', (WidgetTester tester) async {
    final String samplePath = '${folder.path}/sample.mmdb';
    File(_sampleFileName).copySync(samplePath);
    picker.fileToPick = _FakePickedFile('sample.mmdb', Uri.file(samplePath));
    await pumpToolbar(tester);

    await choose(tester, find.byKey(_fileMenuKey), AppTranslationKeys.openMenuItem);
    await waitFor(tester, () => find.text(Constants.routeHomePage).evaluate().isNotEmpty);

    expect(DataFileController.to.currentLoadedFileName.value, samplePath);
    expect(Data().accounts.iterableList(), isNotEmpty);
  });

  testWidgets('File location shows the folder files are saved to', (WidgetTester tester) async {
    final List<String> launched = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, (MethodCall call) async {
      launched.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, null));
    await pumpToolbar(tester);

    await choose(tester, find.byKey(_fileMenuKey), AppTranslationKeys.fileLocationMenuItem);

    expect(launched, <String>[Uri.file('.').toString()]);
  });

  testWidgets('Add transactions opens the import wizard', (WidgetTester tester) async {
    await pumpToolbar(tester);

    await choose(tester, find.byKey(_fileMenuKey), AppTranslationKeys.addTransactionsMenuItem);

    expect(find.byType(GroupedRow), findsWidgets);
  });

  testWidgets('Rebalance recomputes the account balances', (WidgetTester tester) async {
    final Account checking = createTestAccount();
    final Transaction t = createTestTransaction(checking, 'Shop')..fieldAmount.value.setAmount(-25);
    Data().recalculateBalances();
    t.fieldAmount.value.setAmount(-40);
    await pumpToolbar(tester);
    expect(checking.balance, -25);

    await choose(tester, find.byKey(_fileMenuKey), AppTranslationKeys.rebalanceMenuItem);

    expect(checking.balance, -40);
  });

  testWidgets('the file menu shows the shortcuts of its commands as this platform writes them', (
    WidgetTester tester,
  ) async {
    await pumpToolbar(tester);

    await tester.tap(find.byKey(_fileMenuKey));
    await tester.pumpAndSettle();

    for (final String shortcut in <String>['Ctrl+N', 'Ctrl+O', 'Ctrl+R']) {
      expect(find.text(shortcut), findsOneWidget, reason: shortcut);
    }
    // Save's shortcut is the macOS menu bar's alone
    expect(find.text('Ctrl+S'), findsNothing);
  });

  testWidgets('keyboard shortcuts zoom and add transactions as text, with Ctrl or Cmd', (WidgetTester tester) async {
    // the text input adds to an account
    createTestAccount();
    await pumpToolbar(tester);
    final double initialScale = services.preferenceController.textScale;

    await pressShortcut(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.equal);
    expect(services.preferenceController.textScale, greaterThan(initialScale));
    await pressShortcut(tester, LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.minus);
    expect(services.preferenceController.textScale, initialScale);
    await pressShortcut(tester, LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.minus);
    await pressShortcut(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.digit0);
    expect(services.preferenceController.textScale, 1);

    // no Ctrl+S outside the macOS menu bar: nothing is saved
    await pressShortcut(tester, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyS);
    expect(picker.suggestedNames, isEmpty);

    await pressShortcut(tester, LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.keyT);
    expect(find.text(AppL10n.tr(AppTranslationKeys.importWord)), findsOneWidget);
  });

  testWidgets('Save and both Save As commands write the data where the user picks', (WidgetTester tester) async {
    useTemporaryFolder(tester);
    createTestAccount();
    await pumpToolbar(tester);

    for (final (String captionKey, String fileName) in <(String, String)>[
      // An untitled file has nowhere to save in place: Save asks where, as a database
      (AppTranslationKeys.save, 'saved.mmdb'),
      (AppTranslationKeys.saveAsSqlite, 'copy.mmdb'),
      (AppTranslationKeys.saveAsCsvZip, 'copy.mmcsv'),
    ]) {
      final File file = File('${folder.path}/$fileName');
      picker.saveTo = Uri.file(file.path);
      // the save shows its progress until the file is written
      await choose(tester, find.byKey(_fileMenuKey), captionKey, settle: false);
      await waitFor(tester, () => DataFileController.to.currentLoadedFileName.value == file.path);
      expect(file.existsSync(), isTrue, reason: captionKey);
    }
    expect(picker.suggestedNames, <String>['mymoney.mmdb', 'saved.mmdb', 'copy.mmcsv']);
  });

  testWidgets('Check for updates says so when GitHub cannot be reached', (WidgetTester tester) async {
    await pumpToolbar(tester);

    // widget tests answer every HTTP request with an error status
    await choose(tester, find.byKey(Constants.keySettingsButton), AppTranslationKeys.checkForUpdatesMenuItem);
    final Finder failed = find.text(AppL10n.tr(AppTranslationKeys.updateCheckFailed));
    await waitFor(tester, () => failed.evaluate().isNotEmpty);

    expect(failed, findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('About opens the about page, in a wide and a narrow window', (WidgetTester tester) async {
    for (final double width in <double>[1100, _narrowWidth]) {
      await pumpToolbar(tester, width: width);

      await choose(tester, find.byKey(Constants.keySettingsButton), AppTranslationKeys.aboutMenuItem);

      expect(find.text(Constants.routeAboutPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      AppRouter.navigator!.pop();
      await tester.pumpAndSettle();
    }
  });
}
