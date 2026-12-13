// ignore: fcheck_hardcoded_strings
// The error is read in Claude Desktop, outside fMoney, where the app's translations are not available.
import 'dart:convert';
import 'dart:io';

/// Loopback port of fMoney's MCP server; the same number as `mcpServerPort` in the app.
const int _port = 47811;

/// JSON-RPC error code of the reply when fMoney cannot be reached.
const int _errorNotReachable = -32000;

/// Lets Claude Desktop, which talks MCP over stdin and stdout, use the running fMoney app: forwards
/// each JSON-RPC line to fMoney's loopback server and prints the reply.
/// The app's platform build compiles it next to the app's executable, where Settings finds it.
Future<void> main() async {
  final HttpClient client = HttpClient();
  await for (final String line in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    String reply;
    try {
      final HttpClientRequest request = await client.post(
        InternetAddress.loopbackIPv4.address,
        _port,
        '/mcp',
      );
      request.write(line);
      reply = await (await request.close()).transform(utf8.decoder).join();
    } on IOException {
      final Object? id = (jsonDecode(line) as Map<String, dynamic>)['id'];
      reply = id == null
          ? ''
          : jsonEncode(<String, Object?>{
              'jsonrpc': '2.0',
              'id': id,
              'error': <String, Object>{
                'code': _errorNotReachable,
                'message': 'Open fMoney and turn on Settings > Claude Desktop access.',
              },
            });
    }
    if (reply.isNotEmpty) {
      stdout.writeln(reply);
    }
  }
  client.close();
}
