import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/views/home/ai/claude_desktop_setup_service.dart';

void main() {
  late Directory folder;
  late File bridge;
  late File config;
  late ClaudeDesktopSetupService setup;

  /// Returns Claude Desktop's config as written.
  Map<String, dynamic> readConfig() => jsonDecode(config.readAsStringSync()) as Map<String, dynamic>;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('claude_desktop_setup');
    bridge = File('${folder.path}/fmoney-mcp');
    config = File('${folder.path}/Claude/claude_desktop_config.json');
    setup = ClaudeDesktopSetupService(bridgePath: bridge.path, configPath: config.path);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  test('knows whether this build ships the bridge', () {
    expect(setup.hasBridge, isFalse);

    bridge.writeAsStringSync('');

    expect(setup.hasBridge, isTrue);
  });

  test('connect writes the config, and its folder, when Claude Desktop has none yet', () {
    expect(setup.isConnected, isFalse);

    setup.connect();

    expect(readConfig(), <String, Object>{
      'mcpServers': <String, Object>{
        'fmoney': <String, String>{'command': bridge.path},
      },
    });
    expect(setup.isConnected, isTrue);
  });

  test('connect keeps the other servers and settings, and points an old fMoney entry at this bridge', () {
    config
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode(<String, Object>{
          'globalShortcut': 'Alt+Space',
          'mcpServers': <String, Object>{
            'files': <String, Object>{
              'command': 'files-server',
              'args': <String>['--root', '/tmp'],
            },
            'fmoney': <String, String>{'command': '/old/place/fmoney-mcp'},
          },
        }),
      );
    expect(setup.isConnected, isFalse);

    setup.connect();

    expect(readConfig(), <String, Object>{
      'globalShortcut': 'Alt+Space',
      'mcpServers': <String, Object>{
        'files': <String, Object>{
          'command': 'files-server',
          'args': <String>['--root', '/tmp'],
        },
        'fmoney': <String, String>{'command': bridge.path},
      },
    });
    expect(setup.isConnected, isTrue);
  });

  test('connect leaves a config it cannot read as it is', () {
    for (final String unreadable in <String>['{ not json', '[]', '{"mcpServers": "none"}']) {
      config
        ..createSync(recursive: true)
        ..writeAsStringSync(unreadable);

      expect(setup.connect, throwsFormatException, reason: unreadable);
      expect(config.readAsStringSync(), unreadable);
      expect(setup.isConnected, isFalse, reason: unreadable);
    }
  });
}
