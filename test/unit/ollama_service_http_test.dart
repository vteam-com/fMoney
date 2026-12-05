import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/services/ollama_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_ollama_server_helper.dart';

/// Preference key under which the selected Ollama model is saved.
const String _selectedModelKey = 'selected_ollama_model';

/// Returns an Ollama `/api/tags` reply listing [names], in that order.
FakeOllamaReply _tagsReply(List<String> names) => FakeOllamaReply.json(<String, dynamic>{
  'models': <Map<String, dynamic>>[
    for (final String name in names) <String, dynamic>{'name': name},
  ],
});

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    OllamaService.selectedModel = '';
    OllamaService.availableModels.clear();
  });

  group('OllamaService.checkIfOllamaRunning', () {
    test('is true when the model list answers 200', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>[]));

      expect(await server.run(OllamaService.checkIfOllamaRunning), isTrue);
      expect(server.requests.single.method, 'GET');
      expect(server.requests.single.uri.toString(), 'http://localhost:11434/api/tags');
    });

    test('is false when the server answers an error status', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(503, 'busy'));

      expect(await server.run(OllamaService.checkIfOllamaRunning), isFalse);
    });

    test('is false when the connection fails', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => throw const SocketException('refused'));

      expect(await server.run(OllamaService.checkIfOllamaRunning), isFalse);
    });
  });

  group('OllamaService.startOllama', () {
    test('launches nothing when the server already responds', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>[]));

      await server.run(OllamaService.startOllama);

      expect(server.requests, hasLength(1));
      expect(server.requests.single.uri.path, '/api/tags');
    });
  });

  group('OllamaService.loadAvailableModels', () {
    test('returns the models sorted by name and selects the first one Ollama listed when none is selected', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>['qwen3:30b', 'gemma3:4b']));

      final List<Map<String, dynamic>> models = await server.run(OllamaService.loadAvailableModels);

      expect(models.map((Map<String, dynamic> model) => model['name']), <String>['gemma3:4b', 'qwen3:30b']);
      expect(OllamaService.availableModels, hasLength(2));
      expect(OllamaService.selectedModel, 'qwen3:30b');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_selectedModelKey), 'qwen3:30b');
    });

    test('keeps a selected model that is still installed, without saving it again', () async {
      OllamaService.selectedModel = 'gemma3:4b';
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>['qwen3:30b', 'gemma3:4b']));

      await server.run(OllamaService.loadAvailableModels);

      expect(OllamaService.selectedModel, 'gemma3:4b');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(_selectedModelKey), isFalse);
    });

    test('replaces and saves a selected model that is no longer installed', () async {
      OllamaService.selectedModel = 'removed:1b';
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>['qwen3:30b']));

      await server.run(OllamaService.loadAvailableModels);

      expect(OllamaService.selectedModel, 'qwen3:30b');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_selectedModelKey), 'qwen3:30b');
    });

    test('clears and saves the selection when no model is installed any more', () async {
      OllamaService.selectedModel = 'removed:1b';
      final FakeOllamaServer server = FakeOllamaServer((_) => _tagsReply(<String>[]));

      final List<Map<String, dynamic>> models = await server.run(OllamaService.loadAvailableModels);

      expect(models, isEmpty);
      expect(OllamaService.selectedModel, isEmpty);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_selectedModelKey), isEmpty);
    });

    test('returns nothing and keeps the selection when the server answers an error status', () async {
      OllamaService.selectedModel = 'gemma3:4b';
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(500, 'oops'));

      expect(await server.run(OllamaService.loadAvailableModels), isEmpty);
      expect(OllamaService.selectedModel, 'gemma3:4b');
    });

    test('returns nothing when the reply is not JSON', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(200, 'not json'));

      expect(await server.run(OllamaService.loadAvailableModels), isEmpty);
      expect(OllamaService.selectedModel, isEmpty);
    });
  });

  group('OllamaService selected model preference', () {
    test('saves the model and loads it back', () async {
      await OllamaService.saveSelectedModel('gemma3:4b');
      OllamaService.selectedModel = 'other';

      await OllamaService.getLastUserSelectedModel();

      expect(OllamaService.selectedModel, 'gemma3:4b');
    });

    test('keeps the current model when none was saved', () async {
      OllamaService.selectedModel = 'current';

      await OllamaService.getLastUserSelectedModel();

      expect(OllamaService.selectedModel, 'current');
    });
  });

  group('OllamaService.sendPayload', () {
    test('posts a payload without messages to the generate API unchanged', () async {
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => FakeOllamaReply.json(<String, dynamic>{'response': 'ok'}),
      );
      final Map<String, dynamic> payload = <String, dynamic>{'model': 'm', 'prompt': 'Hi', 'stream': false};

      final Map<String, dynamic> reply = await server.run(() => OllamaService.sendPayload(payload));

      expect(reply, <String, dynamic>{'response': 'ok'});
      final FakeOllamaRequest request = server.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), 'http://localhost:11434/api/generate');
      expect(request.contentType?.mimeType, 'application/json');
      expect(request.json, payload);
    });

    test('folds chat messages into one role-prefixed prompt, skipping unknown roles', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => FakeOllamaReply.json(<String, dynamic>{}));

      await server.run(
        () => OllamaService.sendPayload(<String, dynamic>{
          'model': 'gemma3:4b',
          'messages': <Map<String, String>>[
            <String, String>{'role': 'system', 'content': 'Be brief.'},
            <String, String>{'role': 'user', 'content': 'Hello'},
            <String, String>{'role': 'assistant', 'content': 'Hi!'},
            <String, String>{'role': 'tool', 'content': 'ignored'},
          ],
        }),
      );

      const String expectedPrompt = 'System: Be brief.\n\nUser: Hello\n\nAssistant: Hi!\n\n';
      expect(server.requests.single.json, <String, dynamic>{
        'model': 'gemma3:4b',
        'prompt': expectedPrompt,
        'stream': false,
        'options': <String, dynamic>{'num_ctx': OllamaService.contextWindowFor(expectedPrompt)},
      });
    });

    test('sizes the context window from the combined prompt', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => FakeOllamaReply.json(<String, dynamic>{}));

      await server.run(
        () => OllamaService.sendPayload(<String, dynamic>{
          'model': 'm',
          'messages': <Map<String, String>>[
            <String, String>{'role': 'user', 'content': 'x' * 40000},
          ],
        }),
      );

      expect((server.requests.single.json['options'] as Map<String, dynamic>)['num_ctx'], 32768);
    });

    test('throws with the status and body when Ollama answers an error', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(404, 'model not found'));

      await expectLater(
        server.run(() => OllamaService.sendPayload(<String, dynamic>{'model': 'm', 'prompt': 'Hi'})),
        throwsA(
          isA<Exception>().having((Exception e) => e.toString(), 'message', contains('HTTP 404: model not found')),
        ),
      );
    });
  });

  group('OllamaService.sendChat', () {
    test('posts the messages, tools, window and a low temperature for the selected model', () async {
      OllamaService.selectedModel = 'qwen3:30b';
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => FakeOllamaReply.json(<String, dynamic>{
          'message': <String, dynamic>{'role': 'assistant', 'content': 'Done'},
        }),
      );
      final List<Map<String, dynamic>> messages = <Map<String, dynamic>>[
        <String, dynamic>{'role': 'user', 'content': 'Spending?'},
      ];
      final List<Map<String, dynamic>> tools = <Map<String, dynamic>>[
        <String, dynamic>{'type': 'function', 'name': 'list_accounts'},
      ];

      final Map<String, dynamic> reply = await server.run(
        () => OllamaService.sendChat(messages: messages, tools: tools, contextWindow: 16384),
      );

      expect((reply['message'] as Map<String, dynamic>)['content'], 'Done');
      final FakeOllamaRequest request = server.requests.single;
      expect(request.uri.toString(), 'http://localhost:11434/api/chat');
      expect(request.json, <String, dynamic>{
        'model': 'qwen3:30b',
        'messages': messages,
        'tools': tools,
        'stream': false,
        'options': <String, dynamic>{'num_ctx': 16384, 'temperature': 0.1},
      });
    });

    test('leaves out the tools key when no tool is offered', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => FakeOllamaReply.json(<String, dynamic>{}));

      await server.run(
        () => OllamaService.sendChat(
          messages: <Map<String, dynamic>>[],
          tools: <Map<String, dynamic>>[],
          contextWindow: 8192,
        ),
      );

      expect(server.requests.single.json.containsKey('tools'), isFalse);
    });
  });

  group('OllamaService.cancelPayload', () {
    test('aborts the chat request in flight', () async {
      final Completer<FakeOllamaReply> neverAnswered = Completer<FakeOllamaReply>();
      final FakeOllamaServer server = FakeOllamaServer((_) => neverAnswered.future);

      final Future<Map<String, dynamic>> pending = server.run(
        () => OllamaService.sendChat(
          messages: <Map<String, dynamic>>[],
          tools: <Map<String, dynamic>>[],
          contextWindow: 8192,
        ),
      );
      await pumpEventQueue();
      expect(server.requests, hasLength(1));

      OllamaService.cancelPayload();

      await expectLater(pending, throwsA(isA<HttpException>()));
      expect(server.forcedCloses, 1);
    });
  });

  group('OllamaService.supportsTools', () {
    test('is true when the model lists the tools capability, and remembers the answer', () async {
      final FakeOllamaServer server = FakeOllamaServer(
        (_) => FakeOllamaReply.json(<String, dynamic>{
          'capabilities': <String>['completion', 'tools'],
        }),
      );

      expect(await server.run(() => OllamaService.supportsTools('tools-model')), isTrue);
      expect(await server.run(() => OllamaService.supportsTools('tools-model')), isTrue);

      expect(server.requests, hasLength(1));
      expect(server.requests.single.uri.toString(), 'http://localhost:11434/api/show');
      expect(server.requests.single.json, <String, dynamic>{'model': 'tools-model'});
    });

    test('is false when the model lists no capabilities', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => FakeOllamaReply.json(<String, dynamic>{}));

      expect(await server.run(() => OllamaService.supportsTools('plain-model')), isFalse);
    });

    test('is false when Ollama cannot say, and asks again next time', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(500, 'down'));

      expect(await server.run(() => OllamaService.supportsTools('unknown-model')), isFalse);
      expect(await server.run(() => OllamaService.supportsTools('unknown-model')), isFalse);

      expect(server.requests, hasLength(2));
    });

    test('is false without asking Ollama when no model is selected', () async {
      final FakeOllamaServer server = FakeOllamaServer((_) => const FakeOllamaReply(400, 'model is required'));

      expect(await server.run(() => OllamaService.supportsTools('')), isFalse);

      expect(server.requests, isEmpty);
    });
  });
}
