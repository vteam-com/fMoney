// ignore: fcheck_hardcoded_strings
// JSON-RPC method names, keys and errors are read by the MCP client (Claude Desktop), never shown in fMoney.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:money/helpers/app_logger_helper.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/generated_app_version_data.dart';
import 'package:money/helpers/misc_helpers.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/home/ai/ai_change_confirm_dialog.dart';
import 'package:money/views/home/ai/tools/ai_analysis_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_data_tools_helper.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';
import 'package:money/views/home/ai/tools/ai_tool_prompt_helper.dart';
import 'package:money/views/home/ai/tools/ai_write_tools_helper.dart';
import 'package:money/widgets/state/preferences_controller.dart';

/// Loopback port of fMoney's MCP server; `mcp_bridge/bin/mcp_bridge_cli.dart` uses the same number.
const int mcpServerPort = 47811;

/// MCP protocol version answered when the client does not ask for one.
const String _protocolVersion = '2025-06-18';

/// JSON-RPC error: the body is not one JSON object.
const int _errorParse = -32700;

/// JSON-RPC error: the method is unknown.
const int _errorMethodNotFound = -32601;

/// JSON-RPC error: the request failed, such as parameters of the wrong type.
const int _errorInternal = -32603;

/// Serves fMoney's AI tools to Claude Desktop over MCP, on the loopback address only, while the user
/// allows it. Requests from web pages (they carry an `Origin`) are refused. Tools that change data ask
/// the user in fMoney through [confirm] and leave the change pending: nothing is ever saved.
class McpServerService {
  /// Creates a server whose tools work on [data], that listens on [port] (0 picks a free one) and asks before each
  /// change with [confirm] (by default fMoney's confirmation dialog).
  McpServerService({required Data data, this.port = mcpServerPort, AiConfirmChange confirm = _confirmInApp})
    : _tools = <String, AiTool>{
        for (final AiTool tool in <AiTool>[
          ...aiDataTools(data),
          ...aiAnalysisTools(data),
          ...aiWriteTools(data, confirm),
        ])
          tool.name: tool,
      };

  /// The server the app runs, over the app's data, started and stopped by [follow].
  static final McpServerService instance = McpServerService(data: Data());

  /// Port asked for when starting.
  final int port;

  /// The tools offered, by name.
  final Map<String, AiTool> _tools;

  /// The server starting or listening, while running, so overlapping starts bind only once.
  Future<HttpServer?>? _server;

  /// Runs the server while [preferences] allow Claude Desktop; does nothing outside desktop platforms.
  void follow(PreferenceController preferences) {
    if (!isPlatformDesktop()) {
      return;
    }
    void sync() => unawaited(preferences.allowClaudeDesktop ? start() : stop());
    preferences.addListener(sync);
    sync();
  }

  /// Starts listening, unless running or starting, and returns the port listened on; null when it cannot listen.
  Future<int?> start() async => (await (_server ??= _bind()))?.port;

  /// Stops listening; does nothing when stopped.
  Future<void> stop() async {
    final Future<HttpServer?>? server = _server;
    _server = null;
    await (await server)?.close(force: true);
  }

  /// Listens on [port] and answers each request; null when it cannot listen.
  Future<HttpServer?> _bind() async {
    try {
      return await HttpServer.bind(InternetAddress.loopbackIPv4, port)
        ..listen((HttpRequest request) => unawaited(_handle(request)));
    } catch (e) {
      AppLogger.error(module: 'mcp_server_service', operation: 'start', error: e);
      _server = null;
      return null;
    }
  }

  /// Answers one HTTP [request]: a JSON-RPC message POSTed by the bridge.
  Future<void> _handle(HttpRequest request) async {
    final HttpResponse response = request.response;
    if (request.method != 'POST' || request.headers.value('origin') != null) {
      response.statusCode = HttpStatus.forbidden;
    } else {
      final Map<String, Object?>? reply = await _reply(await utf8.decoder.bind(request).join());
      if (reply == null) {
        response.statusCode = HttpStatus.accepted;
      } else {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(reply));
      }
    }
    await response.close();
  }

  /// Returns the JSON-RPC reply to the message [body], or null for a notification.
  Future<Map<String, Object?>?> _reply(String body) async {
    final Object? message = _decode(body);
    if (message is! Map<String, dynamic>) {
      return _error(null, _errorParse, 'Expected one JSON-RPC message.');
    }
    final Object? id = message['id'];
    if (id == null) {
      return null;
    }
    try {
      return await _answer(id, message['method'], (message['params'] as Map<String, dynamic>?) ?? <String, dynamic>{});
    } catch (e) {
      // Every request gets a reply, or the client would wait for it forever.
      return _error(id, _errorInternal, e.toString());
    }
  }

  /// Returns the JSON-RPC reply to request [id] for [method] with [params].
  Future<Map<String, Object?>> _answer(Object id, Object? method, Map<String, dynamic> params) async {
    return switch (method) {
      'initialize' => _result(id, <String, Object>{
        'protocolVersion': params['protocolVersion'] as String? ?? _protocolVersion,
        'capabilities': <String, Object>{'tools': <String, Object>{}},
        'serverInfo': <String, String>{'name': 'fmoney', 'version': GeneratedAppVersionData.version},
        'instructions': aiMcpServerInstructions(),
      }),
      'ping' => _result(id, <String, Object>{}),
      'tools/list' => _result(id, <String, Object>{
        'tools': _tools.values.map((AiTool tool) => tool.toMcpJson()).toList(),
      }),
      'tools/call' => _result(id, await _callTool(params)),
      _ => _error(id, _errorMethodNotFound, 'Unknown method "$method".'),
    };
  }

  /// Runs the tool [params] names on its arguments and returns the MCP result: the tool's result as
  /// JSON text, or its error flagged so the model can read it and correct the call.
  Future<Map<String, Object>> _callTool(Map<String, dynamic> params) async {
    String text;
    bool isError = false;
    try {
      final AiTool? tool = _tools[params['name']];
      if (tool == null) {
        throw ArgumentError('Unknown tool "${params['name']}".');
      }
      text = jsonEncode(await tool.run((params['arguments'] as Map<String, dynamic>?) ?? <String, dynamic>{}));
    } on ArgumentError catch (e) {
      text = '${e.message}';
      isError = true;
    } catch (e) {
      text = e.toString();
      isError = true;
    }
    return <String, Object>{
      'content': <Map<String, String>>[
        <String, String>{'type': 'text', 'text': text},
      ],
      'isError': isError,
    };
  }

  /// Asks the user in fMoney's window whether to apply the change [summary] and [details] describe;
  /// false when no window can show the dialog.
  static Future<bool> _confirmInApp({required String summary, required List<String> details}) async {
    final BuildContext? context = AppRouter.context;
    if (context == null) {
      return false;
    }
    return showAiChangeConfirmDialog(context, summary: summary, details: details);
  }

  /// Returns [body] decoded from JSON, or null when it is not JSON.
  static Object? _decode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// Returns the JSON-RPC success reply to request [id] carrying [result].
  static Map<String, Object?> _result(Object id, Map<String, Object> result) {
    return <String, Object?>{'jsonrpc': '2.0', 'id': id, 'result': result};
  }

  /// Returns the JSON-RPC error reply to request [id] with [code] and [message].
  static Map<String, Object?> _error(Object? id, int code, String message) {
    return <String, Object?>{
      'jsonrpc': '2.0',
      'id': id,
      'error': <String, Object>{'code': code, 'message': message},
    };
  }
}
