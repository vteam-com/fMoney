import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/data_access_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/views/home/ai/mcp_server_service.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late McpServerService server;
  late int port;
  late List<String> confirmations;
  late HttpClient client;

  /// POSTs [message] to the server with [headers] and returns the status and the decoded reply, if any.
  Future<(int, Map<String, dynamic>?)> post(
    Map<String, Object?> message, {
    Map<String, String> headers = const <String, String>{},
  }) async {
    final HttpClientRequest request = await client.post(InternetAddress.loopbackIPv4.address, port, '/mcp');
    headers.forEach(request.headers.set);
    request.write(jsonEncode(message));
    final HttpClientResponse response = await request.close();
    final String body = await response.transform(utf8.decoder).join();
    return (response.statusCode, body.isEmpty ? null : jsonDecode(body) as Map<String, dynamic>);
  }

  /// Sends the request [method] with [params] and returns its reply.
  Future<Map<String, dynamic>> request(String method, [Map<String, Object?> params = const <String, Object?>{}]) async {
    return (await post(<String, Object?>{'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params})).$2!;
  }

  /// Calls the tool [name] with [arguments] and returns the MCP result.
  Future<Map<String, dynamic>> callTool(String name, [Map<String, Object> arguments = const <String, Object>{}]) async {
    final Map<String, dynamic> reply = await request('tools/call', <String, Object>{
      'name': name,
      'arguments': arguments,
    });
    return reply['result'] as Map<String, dynamic>;
  }

  setUp(() async {
    // The test binding fakes every HttpClient; these tests talk to a real loopback server.
    HttpOverrides.global = null;
    resetTestData();
    createTestAccount('Bank')
      ..fieldType.value = AccountType.checking
      ..isOpen = true;
    confirmations = <String>[];
    server = McpServerService(
      data: Data(),
      port: 0,
      confirm: ({required String summary, required List<String> details}) async {
        confirmations.add(summary);
        return true;
      },
    );
    client = HttpClient();
    port = (await server.start())!;
  });

  tearDown(() async {
    client.close(force: true);
    await server.stop();
  });

  test('initialize answers the client version, the tools capability and how to use the tools', () async {
    final Map<String, dynamic> result =
        (await request('initialize', <String, Object>{'protocolVersion': '2025-11-25'}))['result']
            as Map<String, dynamic>;

    expect(result['protocolVersion'], '2025-11-25');
    expect(result['capabilities'], <String, Object>{'tools': <String, Object>{}});
    expect(result['instructions'], contains('list_accounts'));
    expect(result['instructions'], contains('only propose a change'));
    expect(result['instructions'], isNot(contains('show_transactions')));
  });

  test('starting again while running, even at the same moment, keeps one server', () async {
    final McpServerService other = McpServerService(data: Data(), port: 0);
    final List<int?> ports = await Future.wait(<Future<int?>>[other.start(), other.start()]);
    await other.stop();

    expect(ports.first, isNotNull);
    expect(ports.last, ports.first);
    expect(await server.start(), port);
  });

  test('a notification gets no reply', () async {
    final (int status, Map<String, dynamic>? reply) = await post(<String, Object>{
      'jsonrpc': '2.0',
      'method': 'notifications/initialized',
    });

    expect(status, HttpStatus.accepted);
    expect(reply, isNull);
  });

  test('tools/list offers the read, analysis, change and event tools', () async {
    final List<dynamic> tools =
        ((await request('tools/list'))['result'] as Map<String, dynamic>)['tools'] as List<dynamic>;
    final List<String> names = tools.map((dynamic tool) => (tool as Map<String, dynamic>)['name'] as String).toList();

    expect(
      names,
      containsAll(<String>[
        'list_accounts',
        'find_statement_gaps',
        'find_bookkeeping_errors',
        'set_category',
        'merge_payees',
        'list_events',
        'add_event',
        'update_event',
      ]),
    );
    expect(((tools.first as Map<String, dynamic>)['inputSchema'] as Map<String, dynamic>)['type'], 'object');
  });

  test('a change asks the user in fMoney first, then stays a pending unsaved edit', () async {
    DataAccess.trackMutations.reset();

    final Map<String, dynamic> result = await callTool('add_event', <String, Object>{
      'name': 'Home:USA:Kirkland',
      'begin': '2022-05-02',
      'end': '2023-03-31',
    });

    expect(result['isError'], isFalse);
    expect(confirmations.single, contains('Home:USA:Kirkland'));
    expect(Data().events.iterableList().single.mutation, MutationType.inserted);
    expect(DataAccess.trackMutations.isMutated(), isTrue);
  });

  test('tools/call returns the result as JSON text, and errors flagged for the model', () async {
    final Map<String, dynamic> accounts = await callTool('list_accounts');
    final Map<String, dynamic> missingArgument = await callTool('get_transaction');
    final Map<String, dynamic> unknownTool = await callTool('drop_everything');

    expect(accounts['isError'], isFalse);
    expect(((accounts['content'] as List<dynamic>).single as Map<String, dynamic>)['text'], contains('Bank'));
    expect(missingArgument['isError'], isTrue);
    expect(unknownTool['isError'], isTrue);
  });

  test('an unknown method is a JSON-RPC error', () async {
    expect(((await request('resources/list'))['error'] as Map<String, dynamic>)['code'], -32601);
  });

  test('a request with malformed parameters still gets a JSON-RPC error', () async {
    final (_, Map<String, dynamic>? reply) = await post(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'tools/call',
      'params': 'none',
    });

    expect((reply!['error'] as Map<String, dynamic>)['code'], -32603);
  });

  test('refuses requests from web pages', () async {
    final (int status, _) = await post(
      <String, Object>{
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'ping',
      },
      headers: <String, String>{'origin': 'https://example.com'},
    );

    expect(status, HttpStatus.forbidden);
  });
}
