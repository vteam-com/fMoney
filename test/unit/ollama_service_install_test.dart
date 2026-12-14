import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/services/ollama_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_ollama_server_helper.dart';

/// File names the service looks for when resolving the Ollama executable.
const Set<String> _ollamaExecutableNames = <String>{'ollama', 'ollama.exe', 'ollama.cmd', 'ollama.bat'};

/// A common install folder of Ollama on macOS and Linux, searched even when PATH lacks it.
const String _commonUnixOllamaPath = '/usr/local/bin/ollama';

/// A file whose existence is decided by [_FakeFileSystem] instead of the disk.
class _FakeFile extends Fake implements File {
  /// Creates a fake file at [path] answered by [fileSystem].
  _FakeFile(this.path, this.fileSystem);

  @override
  final String path;

  /// The fake file system that records and answers existence checks.
  final _FakeFileSystem fileSystem;

  @override
  Future<bool> exists() async {
    fileSystem.checkedPaths.add(path);
    return fileSystem.isPresent(path);
  }
}

/// Decides which files exist, so executable lookups behave the same whether or not Ollama is installed.
class _FakeFileSystem {
  /// Creates a file system where only the paths [isPresent] accepts exist.
  _FakeFileSystem(this.isPresent);

  /// Returns true when the file at a path exists.
  final bool Function(String path) isPresent;

  /// Every path checked for existence, in order.
  final List<String> checkedPaths = <String>[];

  /// Runs [body] with every `File` it creates answered by this file system.
  Future<T> run<T>(Future<T> Function() body) {
    return IOOverrides.runZoned<Future<T>>(body, createFile: (String path) => _FakeFile(path, this));
  }
}

/// A launched process that does nothing.
class _FakeProcess extends Fake implements Process {}

/// One process launch asked of [OllamaService.startProcess].
class _Launch {
  /// Records a launch of [executable] with [arguments] in [mode].
  _Launch(this.executable, this.arguments, this.mode);

  /// Path of the launched executable.
  final String executable;

  /// Arguments it was launched with.
  final List<String> arguments;

  /// How it was launched.
  final ProcessStartMode mode;
}

/// The channel url_launcher uses when no platform implementation is registered, as in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Returns true when [path] names an Ollama executable, in any folder.
bool _isOllamaExecutable(String path) => _ollamaExecutableNames.contains(path.split(Platform.pathSeparator).last);

void main() {
  /// Every process launch asked during the current test; none really starts.
  late List<_Launch> launches;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    OllamaService.selectedModel = '';
    OllamaService.availableModels.clear();
    OllamaService.statusCheckOverride = null;

    launches = <_Launch>[];
    final Future<Process> Function(
      String executable,
      List<String> arguments, {
      Map<String, String>? environment,
      ProcessStartMode mode,
    })
    startProcess = OllamaService.startProcess;
    final Duration startupWait = OllamaService.startupWait;
    OllamaService.startProcess =
        (String executable, List<String> arguments, {Map<String, String>? environment, ProcessStartMode? mode}) async {
          launches.add(_Launch(executable, arguments, mode!));
          return _FakeProcess();
        };
    OllamaService.startupWait = Duration.zero;
    addTearDown(() {
      OllamaService.startProcess = startProcess;
      OllamaService.startupWait = startupWait;
    });
  });

  group('OllamaService.checkIfOllamaInstalled', () {
    test('is false when no executable exists, after looking in PATH and the common install folders', () async {
      final _FakeFileSystem files = _FakeFileSystem((_) => false);

      expect(await files.run(OllamaService.checkIfOllamaInstalled), isFalse);

      expect(files.checkedPaths, isNotEmpty);
      if (!Platform.isWindows) {
        expect(files.checkedPaths, contains(_commonUnixOllamaPath));
      }
    });

    test('is true when an Ollama executable exists', () async {
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      expect(await files.run(OllamaService.checkIfOllamaInstalled), isTrue);
    });

    test('is false when the folders cannot be searched', () async {
      final _FakeFileSystem files = _FakeFileSystem((String path) => throw FileSystemException('denied', path));

      expect(await files.run(OllamaService.checkIfOllamaInstalled), isFalse);
    });
  });

  testWidgets('installing Ollama opens its download page', (WidgetTester tester) async {
    final List<String> opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, (MethodCall call) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map<Object?, Object?>)['url']! as String);
      }
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_urlLauncherChannel, null));

    await OllamaService.installOllama();

    expect(opened, <String>['https://ollama.com/download']);
  });

  group('OllamaService.startOllama', () {
    test('launches nothing when the server is down and no executable exists', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => throw const SocketException('refused'));
      final _FakeFileSystem files = _FakeFileSystem((_) => false);

      await server.run(() => files.run(OllamaService.startOllama));

      // Only the first health check: no launch, so no wait and no second check.
      expect(server.requests, hasLength(1));
      expect(launches, isEmpty);
    });

    test('serves the executable found in the background, then checks the server again', () async {
      int checks = 0;
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => checks++ == 0
            ? throw const SocketException('refused')
            : FakeOllamaReply.json(<String, dynamic>{'models': <dynamic>[]}),
      );
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      await server.run(() => files.run(OllamaService.startOllama));

      expect(launches, hasLength(1));
      expect(_isOllamaExecutable(launches.single.executable), isTrue);
      expect(launches.single.arguments, <String>['serve']);
      expect(launches.single.mode, ProcessStartMode.detached);
      expect(server.requests, hasLength(2));
    });

    test('still checks once more when the launched server answers with an error', () async {
      int checks = 0;
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => checks++ == 0 ? throw const SocketException('refused') : const FakeOllamaReply(500, 'starting'),
      );
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      await server.run(() => files.run(OllamaService.startOllama));

      expect(launches, hasLength(1));
      expect(server.requests, hasLength(2));
    });

    test('does not wait for a server that could not be launched', () async {
      OllamaService.startProcess = (
        String executable,
        List<String> arguments, {
        Map<String, String>? environment,
        ProcessStartMode? mode,
      }) => throw ProcessException(executable, arguments, 'not executable');
      final FakeOllamaServer server = FakeOllamaServer((_) => throw const SocketException('refused'));
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      await server.run(() => files.run(OllamaService.startOllama));

      expect(server.requests, hasLength(1));
    });
  });

  group('OllamaService.checkOllamaStatus', () {
    test('reports not installed, without asking the server, when no executable exists', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => FakeOllamaReply.json(<String, dynamic>{}));
      final _FakeFileSystem files = _FakeFileSystem((_) => false);

      final OllamaStatus status = await server.run(() => files.run(OllamaService.checkOllamaStatus));

      expect(status.isInstalled, isFalse);
      expect(status.isRunning, isFalse);
      expect(server.requests, isEmpty);
    });

    test('reports installed and running, and loads the models, when the server answers', () async {
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => FakeOllamaReply.json(<String, dynamic>{
          'models': <Map<String, dynamic>>[
            <String, dynamic>{'name': 'gemma3:4b'},
          ],
        }),
      );
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      final OllamaStatus status = await server.run(() => files.run(OllamaService.checkOllamaStatus));

      expect(status.isInstalled, isTrue);
      expect(status.isRunning, isTrue);
      expect(server.requests.map((FakeOllamaRequest request) => request.uri.path), <String>['/api/tags', '/api/tags']);
      expect(OllamaService.selectedModel, 'gemma3:4b');
    });

    test('starts an installed server that is not running, then loads its models', () async {
      int checks = 0;
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => checks++ < 2
            ? throw const SocketException('refused')
            : FakeOllamaReply.json(<String, dynamic>{
                'models': <Map<String, dynamic>>[
                  <String, dynamic>{'name': 'gemma3:4b'},
                ],
              }),
      );
      final _FakeFileSystem files = _FakeFileSystem(_isOllamaExecutable);

      final OllamaStatus status = await server.run(() => files.run(OllamaService.checkOllamaStatus));

      expect(status.isInstalled, isTrue);
      expect(status.isRunning, isTrue);
      expect(launches, hasLength(1));
      expect(OllamaService.selectedModel, 'gemma3:4b');
    });

    test('uses the status override when one is set', () async {
      OllamaService.statusCheckOverride = () async => OllamaStatus(isInstalled: true, isRunning: false);
      addTearDown(() => OllamaService.statusCheckOverride = null);

      final OllamaStatus status = await OllamaService.checkOllamaStatus();

      expect(status.isInstalled, isTrue);
      expect(status.isRunning, isFalse);
    });
  });
}
