// ignore: fcheck_hardcoded_strings
// File names, folders and JSON keys are read by Claude Desktop, never shown in fMoney.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Name of fMoney's entry among Claude Desktop's MCP servers.
const String _serverName = 'fmoney';

/// Key of the MCP servers in Claude Desktop's config.
const String _serversKey = 'mcpServers';

/// Key of the program Claude Desktop runs for a server.
const String _commandKey = 'command';

/// Points Claude Desktop at the bridge the app's build puts next to fMoney's executable (the macOS Runner's
/// "Build Claude Desktop Bridge" phase, the Windows and Linux CMake install), so Claude Desktop starts it and
/// reaches the running app over MCP.
class ClaudeDesktopSetupService {
  /// Creates the setup of the bridge at [bridgePath] in Claude Desktop's config at [configPath]; by default
  /// the bridge next to this app and the config where Claude Desktop reads it on this platform.
  ClaudeDesktopSetupService({String? bridgePath, String? configPath})
    : bridgePath = bridgePath ?? _shippedBridgePath(),
      configPath = configPath ?? _claudeDesktopConfigPath();

  /// The bridge Claude Desktop runs.
  final String bridgePath;

  /// Claude Desktop's config file.
  final String configPath;

  /// Whether this build ships the bridge; false when the app runs without its platform build, as in tests.
  bool get hasBridge => File(bridgePath).existsSync();

  /// Whether Claude Desktop's config runs this app's bridge; false when the config cannot be read.
  bool get isConnected {
    try {
      final Object? entry = _servers(_readConfig())[_serverName];
      return entry is Map<String, dynamic> && entry[_commandKey] == bridgePath;
    } on Exception {
      return false;
    }
  }

  /// Adds fMoney to Claude Desktop's MCP servers, or points its entry at this app's bridge, keeping
  /// everything else in the config. Throws a [FormatException] when the config is not a JSON object, leaving
  /// it as it is, and a [FileSystemException] when it cannot be read or written. Claude Desktop reads it when
  /// it starts.
  void connect() {
    final Map<String, dynamic> config = _readConfig();
    final Map<String, dynamic> servers = _servers(config);
    servers[_serverName] = <String, String>{_commandKey: bridgePath};
    config[_serversKey] = servers;
    final File file = File(configPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(config));
  }

  /// Returns Claude Desktop's config, empty when there is none; throws a [FormatException] when it is not a
  /// JSON object.
  Map<String, dynamic> _readConfig() {
    final File file = File(configPath);
    if (!file.existsSync()) {
      return <String, dynamic>{};
    }
    final Object? config = jsonDecode(file.readAsStringSync());
    if (config is! Map<String, dynamic>) {
      throw FormatException('Not a JSON object', configPath);
    }
    return config;
  }

  /// Returns the MCP servers of [config], empty when it has none; throws a [FormatException] when they are not
  /// a JSON object.
  Map<String, dynamic> _servers(Map<String, dynamic> config) {
    final Object? servers = config[_serversKey] ?? <String, dynamic>{};
    if (servers is! Map<String, dynamic>) {
      throw FormatException('"$_serversKey" is not a JSON object', configPath);
    }
    return servers;
  }

  /// Returns where the release build puts the bridge: next to the app's executable.
  static String _shippedBridgePath() =>
      p.join(p.dirname(Platform.resolvedExecutable), Platform.isWindows ? 'fmoney-mcp.exe' : 'fmoney-mcp');

  /// Returns where Claude Desktop reads its config on this platform.
  static String _claudeDesktopConfigPath() {
    final Map<String, String> environment = Platform.environment;
    final String folder = Platform.isWindows
        ? environment['APPDATA'] ?? ''
        : Platform.isMacOS
        ? p.join(environment['HOME'] ?? '', 'Library', 'Application Support')
        : environment['XDG_CONFIG_HOME'] ?? p.join(environment['HOME'] ?? '', '.config');
    return p.join(folder, 'Claude', 'claude_desktop_config.json');
  }
}
