import 'package:flutter_test/flutter_test.dart';
import 'package:money/views/home/ai/tools/ai_tool_model.dart';

/// Returns a tool called [name] that runs [run].
AiTool _tool(String name, AiToolHandler run) =>
    AiTool(name: name, description: name, parameters: <String, Map<String, Object>>{}, run: run);

void main() {
  final Map<String, AiTool> tools = <String, AiTool>{
    'echo': _tool('echo', (Map<String, dynamic> args) async => args),
    'refuses': _tool('refuses', (Map<String, dynamic> _) async => throw ArgumentError('Give an id.')),
    'breaks': _tool('breaks', (Map<String, dynamic> _) async => throw StateError('broken')),
  };

  group('aiRunTool', () {
    test('returns the result as JSON, from arguments given as an object or as JSON text', () async {
      expect(await aiRunTool(tools, 'echo', <String, dynamic>{'n': 1}), (text: '{"n":1}', isError: false));
      expect(await aiRunTool(tools, 'echo', '{"n":2}'), (text: '{"n":2}', isError: false));
      expect(await aiRunTool(tools, 'echo', null), (text: '{}', isError: false));
    });

    test('returns an error for an unknown tool, a refused argument, bad JSON or a failing tool', () async {
      expect(await aiRunTool(tools, 'missing', null), (text: 'Unknown tool "missing".', isError: true));
      expect(await aiRunTool(tools, 'refuses', null), (text: 'Give an id.', isError: true));
      expect((await aiRunTool(tools, 'echo', '{not json')).isError, isTrue);
      expect(await aiRunTool(tools, 'breaks', null), (text: 'Bad state: broken', isError: true));
    });
  });
}
