import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/data/models/mutation_type_enum.dart';
import 'package:money/data/services/ollama_service.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/string_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/suggestion_group_model.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/ai_view.dart';
import 'package:money/views/home/ai/suggestions/bookkeeping_advisor_service.dart';
import 'package:money/widgets/pure/my_button_widget.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/ai_tools_fixture_helper.dart';
import '../helpers/fake_ollama_server_helper.dart';
import '../helpers/test_fixtures_helper.dart';

/// The method channel url_launcher falls back to in tests.
const MethodChannel _urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Model that Ollama says cannot call tools, so the view sends one prompt with the accounts' data.
const String _plainModel = 'plain-model';

/// Model that Ollama says can call tools, so the view runs a tool conversation.
const String _toolsModel = 'tools-model';

/// Preference key of the model the user picked last.
const String _selectedModelKey = 'selected_ollama_model';

/// Path of Ollama's single-prompt endpoint.
const String _generatePath = '/api/generate';

/// Path of Ollama's chat endpoint, which can call tools.
const String _chatPath = '/api/chat';

/// A scripted local Ollama server: answers each endpoint from what the test sets, and records the requests.
class _FakeOllama {
  /// Creates the scripted server on top of the shared in-memory [FakeOllamaServer].
  _FakeOllama() {
    server = FakeOllamaServer(_reply);
  }

  /// The in-memory server that records requests and serves [_reply].
  late final FakeOllamaServer server;

  /// Replies to `/api/chat`, consumed in order.
  final List<Map<String, dynamic>> chatReplies = <Map<String, dynamic>>[];

  /// Reply to `/api/generate`.
  Map<String, dynamic> generateReply = <String, dynamic>{'response': 'An answer.', 'prompt_eval_count': 0};

  /// HTTP status of `/api/generate`; anything but 200 makes the service throw.
  int generateStatus = HttpStatus.ok;

  /// When true, `/api/generate` waits until its connection is force-closed (the user cancels).
  bool holdGenerate = false;

  /// Returns the JSON bodies sent to [path], in order.
  List<Map<String, dynamic>> bodiesTo(String path) =>
      server.requests.where((FakeOllamaRequest r) => r.uri.path == path).map((FakeOllamaRequest r) => r.json).toList();

  /// Answers [request] from the scripted replies.
  Future<FakeOllamaReply> _reply(FakeOllamaRequest request) {
    switch (request.uri.path) {
      case '/api/show':
        final bool tools = request.json['model'] == _toolsModel;
        return Future<FakeOllamaReply>.value(
          FakeOllamaReply.json(<String, dynamic>{
            'capabilities': <String>['completion', if (tools) 'tools'],
          }),
        );
      case _chatPath:
        return Future<FakeOllamaReply>.value(FakeOllamaReply.json(chatReplies.removeAt(0)));
      case _generatePath:
        if (holdGenerate) {
          // Never answered: the shared client fails it when the view force-closes the connection.
          return Completer<FakeOllamaReply>().future;
        }
        return Future<FakeOllamaReply>.value(FakeOllamaReply(generateStatus, jsonEncode(generateReply)));
    }
    return Future<FakeOllamaReply>.value(const FakeOllamaReply(HttpStatus.notFound, '{}'));
  }
}

/// A chat reply that calls the tool [name] with [arguments].
Map<String, dynamic> _toolCall(String name, Map<String, dynamic> arguments) => <String, dynamic>{
  'message': <String, dynamic>{
    'role': 'assistant',
    'content': '',
    'tool_calls': <Map<String, dynamic>>[
      <String, dynamic>{
        'function': <String, dynamic>{'name': name, 'arguments': arguments},
      },
    ],
  },
};

/// A chat reply that answers [content], having read [promptTokens] tokens.
Map<String, dynamic> _chatAnswer(String content, [int promptTokens = 0]) => <String, dynamic>{
  'message': <String, dynamic>{'role': 'assistant', 'content': content},
  'prompt_eval_count': promptTokens,
};

/// Creates and appends an open account named [name], as the app's Add Account does.
Account _openAccount(String name) => createTestAccount(name)..isOpen = true;

/// Returns a chat message of [type] with [text], sent just now.
ChatMessage _saved(String text, ChatFrom type) => ChatMessage(
  message: text,
  type: type,
  timestamp: DateTime.now(),
  payloadSentToOllama: <String, dynamic>{},
);

/// Pumps a few frames, enough for the fake server's futures and the view's state changes to land.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Returns the user-visible "Questions: n | Tokens: t" line for [questions] and [tokens].
String _headerCounts(int questions, int tokens) => AppL10n.tr(
  AppTranslationKeys.questionsQuestioncountTokensTokencount,
  params: <String, String>{'questionCount': '$questions', 'tokenCount': formatByteSize(tokens)},
);

/// Returns the single-prompt text sent in a `/api/generate` [body].
String _promptOf(Map<String, dynamic> body) => body['prompt'] as String;

/// Finds the account menu item labelled [label]; its text ignores pointers, so taps must target the item itself.
Finder _accountMenuItem(String label) => find.widgetWithText(CheckedPopupMenuItem<String>, label);

void main() {
  late AppServices services;
  late _FakeOllama server;
  late OllamaStatus status;
  late int statusChecks;
  HttpOverrides? previousOverrides;

  /// Starts the app on [model] with preferences [prefs], and Ollama answering with [status].
  Future<void> startOn(String model, [Map<String, Object> prefs = const <String, Object>{}]) async {
    SharedPreferences.setMockInitialValues(<String, Object>{_selectedModelKey: model, ...prefs});
    await services.preferenceController.init();
  }

  /// Pumps the AI view and lets its startup (model, status, conversation) finish.
  Future<void> pumpView(WidgetTester tester) async {
    await pumpTestApp(tester, services, ViewAI(data: Data()));
    await _settle(tester);
  }

  /// Types [text] in the prompt box and sends it with the Send button.
  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(CupertinoTextField), text);
    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.send)));
    await _settle(tester);
  }

  setUp(() {
    resetTestData();
    services = createTestServices();
    BookkeepingAdvisor.instance.reset();
    server = _FakeOllama();
    previousOverrides = HttpOverrides.current;
    HttpOverrides.global = server.server.overrides;
    status = OllamaStatus(isInstalled: true, isRunning: true);
    statusChecks = 0;
    OllamaService.selectedModel = '';
    OllamaService.availableModels.clear();
    OllamaService.statusCheckOverride = () async {
      statusChecks++;
      return status;
    };
  });

  tearDown(() {
    OllamaService.statusCheckOverride = null;
    OllamaService.availableModels.clear();
    HttpOverrides.global = previousOverrides;
    disposeTestServices(services);
  });

  group('Ollama status', () {
    testWidgets('shows the check in progress, then the welcome once Ollama runs', (WidgetTester tester) async {
      await startOn(_plainModel);
      final Completer<OllamaStatus> check = Completer<OllamaStatus>();
      OllamaService.statusCheckOverride = () => check.future;

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: MaterialApp(
            home: Scaffold(body: ViewAI(data: Data())),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(AppL10n.tr(AppTranslationKeys.checkingOllamaStatus)), findsOneWidget);

      check.complete(OllamaStatus(isInstalled: true, isRunning: true));
      await _settle(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.checkingOllamaStatus)), findsNothing);
      expect(find.text(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);
    });

    testWidgets('explains how to install Ollama when it is missing, and checks again on request', (
      WidgetTester tester,
    ) async {
      await startOn(_plainModel);
      status = OllamaStatus(isInstalled: false, isRunning: false);
      await pumpView(tester);

      expect(
        find.text(AppL10n.tr(AppTranslationKeys.ollamaIsRequiredToUseTheAiAssistantClickBelowToInstallIt)),
        findsOneWidget,
      );
      expect(find.byType(CupertinoTextField), findsNothing);

      status = OllamaStatus(isInstalled: true, isRunning: true);
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.runOllama)));
      await _settle(tester);

      expect(statusChecks, 2);
      expect(find.text(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)), findsOneWidget);
    });

    testWidgets('a failing status check is shown as Ollama not available', (WidgetTester tester) async {
      await startOn(_plainModel);
      OllamaService.statusCheckOverride = () async => throw const SocketException('refused');
      await pumpView(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.runOllama)), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);
    });
  });

  group('conversation', () {
    testWidgets('restores the saved conversation of the selected model', (WidgetTester tester) async {
      await startOn(_plainModel);
      OllamaService.selectedModel = _plainModel;
      await OllamaService.saveChatHistory(<ChatMessage>[
        _saved('How much on rent?', ChatFrom.user),
        _saved('You spent 1200 on rent.', ChatFrom.ai),
      ]);
      await pumpView(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)), findsNothing);
      expect(find.text('How much on rent?'), findsOneWidget);
      expect(find.text('You spent 1200 on rent.'), findsOneWidget);
      expect(find.text(_headerCounts(1, 0)), findsOneWidget);
    });

    testWidgets('a model without tools gets one prompt with the accounts data, and its answer is shown and saved', (
      WidgetTester tester,
    ) async {
      final Account bank = _openAccount('Bank');
      createTestTransaction(bank, 'Hydro Quebec');
      await startOn(_plainModel);
      server.generateReply = <String, dynamic>{'response': '  You paid Hydro Quebec.  ', 'prompt_eval_count': 2048};
      await pumpView(tester);

      await ask(tester, 'Who did I pay?');

      final String prompt = _promptOf(server.bodiesTo(_generatePath).single);
      expect(prompt, contains('Who did I pay?'));
      expect(prompt, contains('"account_name":"Bank"'));
      expect(prompt, contains('"payee_name":"Hydro Quebec"'));
      expect(prompt, isNot(contains('Earlier messages in this conversation')));
      expect(find.text('Who did I pay?'), findsOneWidget);
      expect(find.text('You paid Hydro Quebec.'), findsOneWidget);
      expect(tester.widget<CupertinoTextField>(find.byType(CupertinoTextField)).controller!.text, isEmpty);
      expect(find.text(_headerCounts(1, 2048)), findsOneWidget);

      final List<ChatMessage> saved = await OllamaService.loadChatHistory();
      expect(saved.map((ChatMessage m) => m.message), <String>['Who did I pay?', 'You paid Hydro Quebec.']);
    });

    testWidgets('a follow-up question recaps the earlier messages in its prompt', (WidgetTester tester) async {
      await startOn(_plainModel);
      await pumpView(tester);

      await ask(tester, 'First question');
      await ask(tester, 'And then?');

      final String followUp = _promptOf(server.bodiesTo(_generatePath).last);
      expect(followUp, contains('Earlier messages in this conversation'));
      expect(followUp, contains('User: First question'));
      expect(followUp, contains('Assistant: An answer.'));
      expect(followUp, contains('No selected account data is available.'));
    });

    testWidgets('an account with over 250 transactions sends only its latest 250, marked as truncated', (
      WidgetTester tester,
    ) async {
      final Account bank = _openAccount('Bank');
      for (int day = 1; day <= 250; day++) {
        createAiTestTransaction(
          bank,
          payee: 'Shop',
          amount: -1,
          date: DateTime(2024, 1, 1).add(Duration(days: day)),
        );
      }
      // Added last but dated first, so only date order drops it.
      createAiTestTransaction(bank, payee: 'Shop', amount: -1, date: DateTime(2023, 1, 1), memo: 'oldest-one');
      await startOn(_plainModel);
      await pumpView(tester);

      await ask(tester, 'Spending?');

      final String prompt = _promptOf(server.bodiesTo(_generatePath).single);
      expect(prompt, contains('"total_transactions":251'));
      expect(prompt, contains('"included_transactions":250'));
      expect(prompt, contains('"is_truncated":true'));
      expect(prompt, isNot(contains('oldest-one')));
    });

    testWidgets('an unreadable saved conversation starts an empty one', (WidgetTester tester) async {
      await startOn(_plainModel, <String, Object>{'ollama_chat_history_$_plainModel': 'not json'});
      await pumpView(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);
    });

    testWidgets('a suggestion button sends its question right away', (WidgetTester tester) async {
      await startOn(_plainModel);
      await pumpView(tester);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.accountNames)));
      await _settle(tester);

      expect(_promptOf(server.bodiesTo(_generatePath).single), contains(AppL10n.tr(AppTranslationKeys.accountNames)));
      expect(find.text('An answer.'), findsOneWidget);
    });

    testWidgets('a reply without a response says Ollama answered something invalid', (WidgetTester tester) async {
      await startOn(_plainModel);
      server.generateReply = <String, dynamic>{'error': 'model not loaded'};
      await pumpView(tester);

      await ask(tester, 'Hello?');

      expect(find.text(AppL10n.tr(AppTranslationKeys.errorInvalidResponseFromOllama)), findsOneWidget);
    });

    testWidgets('a failed request shows the error and lets the user ask again', (WidgetTester tester) async {
      await startOn(_plainModel);
      server
        ..generateStatus = HttpStatus.internalServerError
        ..generateReply = <String, dynamic>{'error': 'boom'};
      await pumpView(tester);

      await ask(tester, 'Hello?');

      expect(
        find.textContaining(AppL10n.tr(AppTranslationKeys.errorWithReason, params: <String, String>{'reason': ''})),
        findsOneWidget,
      );
      expect(find.textContaining('HTTP 500'), findsOneWidget);
      expect(find.byTooltip(AppL10n.tr(AppTranslationKeys.send)), findsOneWidget);
      expect(find.byTooltip(AppL10n.tr(AppTranslationKeys.stop)), findsNothing);
    });

    testWidgets('Stop cancels the request in flight and drops its late failure', (WidgetTester tester) async {
      await startOn(_plainModel);
      server.holdGenerate = true;
      await pumpView(tester);

      await ask(tester, 'Slow question');
      expect(find.text(AppL10n.tr(AppTranslationKeys.thinking)), findsOneWidget);

      await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.stop)));
      await _settle(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.requestWasCancelled)), findsOneWidget);
      expect(find.textContaining('Connection closed'), findsNothing);
      expect(find.text(AppL10n.tr(AppTranslationKeys.thinking)), findsNothing);
      expect(find.byTooltip(AppL10n.tr(AppTranslationKeys.send)), findsOneWidget);
      final List<ChatMessage> saved = await OllamaService.loadChatHistory();
      expect(saved.last.message, AppL10n.tr(AppTranslationKeys.requestWasCancelled));
    });

    testWidgets('clearing the conversation asks first, then empties it and its saved history', (
      WidgetTester tester,
    ) async {
      await startOn(_plainModel);
      await pumpView(tester);
      await ask(tester, 'Keep me?');
      expect(find.text('Keep me?'), findsOneWidget);

      await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.clearConversation)));
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.tr(AppTranslationKeys.clearConversationQuestion)), findsOneWidget);
      expect(find.text('Keep me?'), findsOneWidget);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.clearConversation)).last);
      await _settle(tester);

      expect(find.text('Keep me?'), findsNothing);
      expect(find.text(AppL10n.tr(AppTranslationKeys.welcomeToYourAiAccountant)), findsOneWidget);
      expect(await OllamaService.loadChatHistory(), isEmpty);
    });

    testWidgets('Read More on a long answer shows all of it', (WidgetTester tester) async {
      final String longAnswer = List<String>.generate(120, (int i) => 'line-${i + 1}-end').join('\n\n');
      await startOn(_plainModel);
      OllamaService.selectedModel = _plainModel;
      await OllamaService.saveChatHistory(<ChatMessage>[_saved(longAnswer, ChatFrom.ai)]);
      await pumpView(tester);
      expect(find.text('line-25-end'), findsOneWidget);
      expect(find.text('line-26-end'), findsNothing);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.readMore)));
      await _settle(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.readLess)), findsOneWidget);
      expect(find.text('line-120-end'), findsOneWidget);
    });
  });

  group('models with tools', () {
    testWidgets('the AI proposes a change, the user applies it, and it stays a pending edit', (
      WidgetTester tester,
    ) async {
      final Account bank = _openAccount('Bank');
      final Category utilities = createTestCategory('Utilities');
      final Transaction hydro = createAiTestTransaction(
        bank,
        payee: 'Hydro Quebec',
        amount: -80,
        date: DateTime(2024, 5, 1),
      );
      await startOn(_toolsModel);
      server.chatReplies.addAll(<Map<String, dynamic>>[
        _toolCall('set_category', <String, dynamic>{
          'transaction_ids': <int>[hydro.uniqueId],
          'category': 'Utilities',
        }),
        _chatAnswer('Hydro Quebec is now in Utilities.', 512),
      ]);
      await pumpView(tester);

      await ask(tester, 'Categorize Hydro');

      expect(find.text(AppL10n.tr(AppTranslationKeys.aiConfirmChangeTitle)), findsOneWidget);
      expect(hydro.fieldCategoryId.value, -1);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
      await _settle(tester);

      expect(hydro.fieldCategoryId.value, utilities.uniqueId);
      expect(hydro.mutation, MutationType.changed);
      expect(find.text('Hydro Quebec is now in Utilities.'), findsOneWidget);
      expect(find.text(_headerCounts(1, 512)), findsOneWidget);
      expect(server.bodiesTo(_generatePath), isEmpty);
      final List<dynamic> firstMessages = server.bodiesTo(_chatPath).first['messages'] as List<dynamic>;
      expect((firstMessages.last as Map<String, dynamic>)['content'], 'Categorize Hydro');
    });

    testWidgets('declining the proposed change leaves the data as it was', (WidgetTester tester) async {
      final Account bank = _openAccount('Bank');
      createTestCategory('Utilities');
      final Transaction hydro = createAiTestTransaction(
        bank,
        payee: 'Hydro Quebec',
        amount: -80,
        date: DateTime(2024, 5, 1),
      );
      await startOn(_toolsModel);
      server.chatReplies.addAll(<Map<String, dynamic>>[
        _toolCall('set_category', <String, dynamic>{
          'transaction_ids': <int>[hydro.uniqueId],
          'category': 'Utilities',
        }),
        _chatAnswer('OK, left as is.'),
      ]);
      await pumpView(tester);

      await ask(tester, 'Categorize Hydro');
      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
      await _settle(tester);

      expect(hydro.fieldCategoryId.value, -1);
      expect(hydro.mutation, MutationType.none);
      expect(find.text('OK, left as is.'), findsOneWidget);
    });

    testWidgets('an answer that found transactions offers a button to show them', (WidgetTester tester) async {
      final Account bank = _openAccount('Bank');
      createAiTestTransaction(bank, payee: 'Condo Board', amount: -400, date: DateTime(2024, 4, 1));
      createAiTestTransaction(bank, payee: 'Condo Board', amount: -400, date: DateTime(2024, 5, 1));
      await startOn(_toolsModel);
      server.chatReplies.addAll(<Map<String, dynamic>>[
        _toolCall('search_transactions', <String, dynamic>{'text': 'condo'}),
        _chatAnswer('You paid the condo board twice.'),
      ]);
      await pumpView(tester);

      await ask(tester, 'Condo payments?');

      final String buttonLabel = AppL10n.tr(
        AppTranslationKeys.aiShowFoundTransactions,
        params: <String, String>{'count': '2'},
      );
      expect(find.text('You paid the condo board twice.'), findsOneWidget);
      expect(find.widgetWithText(CupertinoButton, buttonLabel), findsOneWidget);

      await tester.tap(find.text(buttonLabel));
      await _settle(tester);
      expect(NavigationController.to.currentView, ViewId.viewTransactions);
    });
  });

  group('header and input', () {
    testWidgets('picking another model shows that model conversation and remembers the choice', (
      WidgetTester tester,
    ) async {
      await startOn(_plainModel);
      OllamaService.selectedModel = _toolsModel;
      await OllamaService.saveChatHistory(<ChatMessage>[_saved('Tools model chat', ChatFrom.user)]);
      OllamaService.availableModels.addAll(<Map<String, dynamic>>[
        <String, dynamic>{'name': _plainModel, 'size': 1000},
        <String, dynamic>{'name': _toolsModel, 'size': 2000},
      ]);
      await pumpView(tester);
      expect(find.text('Tools model chat'), findsNothing);

      await tester.tap(find.text(_plainModel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_toolsModel).last);
      await _settle(tester);

      expect(OllamaService.selectedModel, _toolsModel);
      expect((await SharedPreferences.getInstance()).getString(_selectedModelKey), _toolsModel);
      expect(find.text('Tools model chat'), findsOneWidget);
    });

    testWidgets('narrowing the accounts sends only those, and is remembered', (WidgetTester tester) async {
      final Account bank = _openAccount('Bank');
      _openAccount('Savings');
      await startOn(_plainModel);
      await pumpView(tester);
      final String allCaption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      expect(find.text(allCaption), findsOneWidget);

      await tester.tap(find.text(allCaption));
      await tester.pumpAndSettle();
      await tester.tap(_accountMenuItem('Bank'));
      await tester.pumpAndSettle();

      expect(find.text('1 ${AppL10n.tr(AppTranslationKeys.account).toLowerCase()}'), findsOneWidget);
      final PreferenceController preferences = PreferenceController.to;
      expect(preferences.getBool(ViewId.viewAI.getViewPreferenceId('aiAllAccountsSelected')), isFalse);
      expect(preferences.getString(ViewId.viewAI.getViewPreferenceId('aiSelectedAccountIds')), '${bank.uniqueId}');

      await ask(tester, 'Balance?');
      final String prompt = _promptOf(server.bodiesTo(_generatePath).single);
      expect(prompt, contains('"account_name":"Bank"'));
      expect(prompt, isNot(contains('"account_name":"Savings"')));
    });

    testWidgets('unchecking the last selected account, or picking All, selects every account again', (
      WidgetTester tester,
    ) async {
      final Account bank = _openAccount('Bank');
      final Account savings = _openAccount('Savings');
      await startOn(_plainModel, <String, Object>{
        ViewId.viewAI.getViewPreferenceId('aiAllAccountsSelected'): false,
        ViewId.viewAI.getViewPreferenceId('aiSelectedAccountIds'): '${bank.uniqueId},${savings.uniqueId},999',
      });
      await pumpView(tester);
      final String allCaption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      final String accounts = AppL10n.tr(AppTranslationKeys.accounts).toLowerCase();
      expect(find.text('2 $accounts'), findsOneWidget);

      await tester.tap(find.text('2 $accounts'));
      await tester.pumpAndSettle();
      await tester.tap(_accountMenuItem('Savings'));
      await tester.pumpAndSettle();
      expect(find.text('1 ${AppL10n.tr(AppTranslationKeys.account).toLowerCase()}'), findsOneWidget);

      await tester.tap(find.text('1 ${AppL10n.tr(AppTranslationKeys.account).toLowerCase()}'));
      await tester.pumpAndSettle();
      await tester.tap(_accountMenuItem('Savings'));
      await tester.pumpAndSettle();
      expect(find.text('2 $accounts'), findsOneWidget);

      await tester.tap(find.text('2 $accounts'));
      await tester.pumpAndSettle();
      await tester.tap(_accountMenuItem(AppL10n.tr(AppTranslationKeys.allLabel)));
      await tester.pumpAndSettle();
      expect(find.text(allCaption), findsOneWidget);
      expect(PreferenceController.to.getBool(ViewId.viewAI.getViewPreferenceId('aiAllAccountsSelected')), isTrue);
    });

    testWidgets('a saved selection whose accounts are all gone falls back to every account', (
      WidgetTester tester,
    ) async {
      _openAccount('Bank');
      await startOn(_plainModel, <String, Object>{
        ViewId.viewAI.getViewPreferenceId('aiAllAccountsSelected'): false,
        ViewId.viewAI.getViewPreferenceId('aiSelectedAccountIds'): '999',
      });
      await pumpView(tester);

      expect(
        find.text(
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the prompt draft is restored, saved after a pause in typing, and cleared once sent', (
      WidgetTester tester,
    ) async {
      final String draftKey = ViewId.viewAI.getViewPreferenceId(settingKeyAiPromptDraftText);
      await startOn(_plainModel, <String, Object>{draftKey: 'Half written'});
      await pumpView(tester);
      expect(tester.widget<CupertinoTextField>(find.byType(CupertinoTextField)).controller!.text, 'Half written');

      await tester.enterText(find.byType(CupertinoTextField), 'Rewritten draft');
      await tester.pump(const Duration(seconds: 5));
      expect(PreferenceController.to.getString(draftKey), 'Rewritten draft');

      await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.send)));
      await _settle(tester);
      expect(PreferenceController.to.getString(draftKey), isEmpty);
    });

    testWidgets('leaving the view saves the draft still waiting for a pause', (WidgetTester tester) async {
      final String draftKey = ViewId.viewAI.getViewPreferenceId(settingKeyAiPromptDraftText);
      await startOn(_plainModel);
      await pumpView(tester);

      await tester.enterText(find.byType(CupertinoTextField), 'Unsent');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(PreferenceController.to.getString(draftKey), 'Unsent');
    });
  });

  group('segments', () {
    final String modeKey = ViewId.viewAI.getViewPreferenceId('aiSelectedMode');
    final Finder chatSegment = find.text(AppL10n.tr(AppTranslationKeys.assistantChatTab));
    final Finder clearChatButton = find.byTooltip(AppL10n.tr(AppTranslationKeys.clearConversation));

    /// Finds the segment captioned [captionKey] counting [count] findings.
    Finder segment(String captionKey, int count) =>
        find.text(AppL10n.tr(captionKey, params: <String, String>{'count': '$count'}));

    /// Adds two unlinked sides of one transfer, which the Transfers group flags.
    void addTransferPair() {
      final Category misc = Data().categories.addNewCategory(name: 'Misc', type: CategoryType.expense);
      createTestTransaction(_openAccount('Checking'), 'Bank', category: misc)
        ..fieldAmount.value.setAmount(-500)
        ..fieldDateTime.value = DateTime(2024, 6, 3);
      createTestTransaction(_openAccount('Savings'), 'Bank', category: misc)
        ..fieldAmount.value.setAmount(500)
        ..fieldDateTime.value = DateTime(2024, 6, 4);
    }

    /// Adds a closed card without charges in April and May 2024, which the Statements group flags.
    void addCardMissingTwoMonths() {
      final Category food = Data().categories.addNewCategory(name: 'Food', type: CategoryType.expense);
      final Account card = createTestAccount('Visa')
        ..fieldType.value = AccountType.credit
        ..isOpen = false;
      for (final int month in <int>[1, 2, 3, 6, 7, 8, 9, 10, 11, 12]) {
        createTestTransaction(card, 'Grocer', category: food)
          ..fieldAmount.value.setAmount(-10)
          ..fieldDateTime.value = DateTime(2024, month, 15);
      }
      card.balance = -100;
    }

    final List<String> launchedUrls = <String>[];

    setUp(() {
      launchedUrls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _urlLauncherChannel,
        (MethodCall call) async {
          launchedUrls.add((call.arguments as Map<Object?, Object?>)['url']! as String);
          return true;
        },
      );
    });

    tearDown(() {
      OllamaService.isAvailableOnThisPlatform = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        _urlLauncherChannel,
        null,
      );
    });

    /// Pumps the Assistant where the chat cannot run, at [size], on a device of [platform], opening on the Chat.
    Future<void> pumpWithoutChat(WidgetTester tester, Size size, TargetPlatform platform) async {
      OllamaService.isAvailableOnThisPlatform = false;
      debugDefaultTargetPlatformOverride = platform;
      addTransferPair();
      await startOn(_plainModel, <String, Object>{modeKey: SuggestionGroup.values.length});
      await pumpTestApp(tester, services, ViewAI(data: Data()), size: size);
      await _settle(tester);
    }

    for (final Size size in <Size>[testWindowSize, const Size(360, 700)]) {
      for (final (TargetPlatform, String, String) device in <(TargetPlatform, String, String)>[
        (TargetPlatform.macOS, AppTranslationKeys.platformMacos, 'mymoney-app-macos.zip'),
        (TargetPlatform.windows, AppTranslationKeys.platformWindows, 'mymoney-app-windows.zip'),
      ]) {
        testWidgets('in a browser on ${device.$1}, Chat offers that desktop app at ${size.width}', (
          WidgetTester tester,
        ) async {
          await pumpWithoutChat(tester, size, device.$1);

          expect(tester.takeException(), isNull);
          expect(find.text(AppL10n.tr(AppTranslationKeys.navAssistant)), findsOneWidget);
          expect(find.text(AppL10n.tr(AppTranslationKeys.assistantChatDesktopOnlyTitle)), findsOneWidget);
          expect(clearChatButton, findsNothing);
          expect(statusChecks, 0);

          await tester.tap(
            find.text(
              AppL10n.tr(
                AppTranslationKeys.assistantInstallOnPlatform,
                params: <String, String>{'platform': AppL10n.tr(device.$2)},
              ),
            ),
          );
          await tester.pump();
          expect(launchedUrls, <String>['https://github.com/vteam-com/fMoney/releases/latest/download/${device.$3}']);
          debugDefaultTargetPlatformOverride = null;
        });
      }
    }

    for (final TargetPlatform platform in <TargetPlatform>[TargetPlatform.linux, TargetPlatform.iOS]) {
      testWidgets('on $platform, Chat says it is in the desktop app without offering one', (WidgetTester tester) async {
        await pumpWithoutChat(tester, const Size(360, 700), platform);

        expect(tester.takeException(), isNull);
        expect(find.text(AppL10n.tr(AppTranslationKeys.assistantChatDesktopOnlyMessage)), findsOneWidget);
        expect(find.byType(MyButton), findsNothing);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('where the chat cannot run and nothing is found, the Assistant says the books look tidy', (
      WidgetTester tester,
    ) async {
      OllamaService.isAvailableOnThisPlatform = false;
      await startOn(_plainModel);
      await pumpView(tester);

      expect(find.text(AppL10n.tr(AppTranslationKeys.assistantNoSuggestions)), findsOneWidget);
      expect(chatSegment, findsNothing);
    });

    testWidgets('with nothing found, the Assistant opens on the chat without a selector', (WidgetTester tester) async {
      await startOn(_plainModel, <String, Object>{modeKey: SuggestionGroup.transfers.index});
      await pumpView(tester);

      expect(clearChatButton, findsOneWidget);
      expect(chatSegment, findsNothing);
    });

    for (final Size size in <Size>[testWindowSize, const Size(360, 700)]) {
      testWidgets('only groups with findings are offered at ${size.width}, and the one picked is remembered', (
        WidgetTester tester,
      ) async {
        addTransferPair();
        addCardMissingTwoMonths();
        await startOn(_plainModel, <String, Object>{modeKey: SuggestionGroup.statements.index});
        await pumpTestApp(tester, services, ViewAI(data: Data()), size: size);
        await _settle(tester);

        expect(tester.takeException(), isNull);
        expect(segment(AppTranslationKeys.assistantTransfersTab, 1), findsOneWidget);
        expect(segment(AppTranslationKeys.assistantStatementsTab, 1), findsOneWidget);
        expect(segment(AppTranslationKeys.assistantAssetsAndLoansTab, 0), findsNothing);
        expect(segment(AppTranslationKeys.assistantCategoriesTab, 0), findsNothing);

        await tester.ensureVisible(chatSegment);
        await tester.tap(chatSegment);
        await _settle(tester);
        expect(clearChatButton, findsOneWidget);
        expect(PreferenceController.to.getInt(modeKey), SuggestionGroup.values.length);

        await tester.ensureVisible(segment(AppTranslationKeys.assistantStatementsTab, 1));
        await tester.tap(segment(AppTranslationKeys.assistantStatementsTab, 1));
        await _settle(tester);
        expect(find.text('Visa'), findsOneWidget);
        expect(clearChatButton, findsNothing);
        expect(PreferenceController.to.getInt(modeKey), SuggestionGroup.statements.index);

        await tester.pumpWidget(const SizedBox());
        await pumpView(tester);
        expect(find.text('Visa'), findsOneWidget);
      });
    }

    testWidgets('when its last finding is gone, a group leaves the selector for the next one', (
      WidgetTester tester,
    ) async {
      addTransferPair();
      addCardMissingTwoMonths();
      await startOn(_plainModel, <String, Object>{modeKey: SuggestionGroup.transfers.index});
      await pumpView(tester);
      expect(find.text('Visa'), findsNothing);

      await BookkeepingAdvisor.instance.dismiss(
        BookkeepingAdvisor.instance.suggestionsOf(SuggestionGroup.transfers).single,
      );
      await _settle(tester);

      expect(segment(AppTranslationKeys.assistantTransfersTab, 0), findsNothing);
      expect(segment(AppTranslationKeys.assistantStatementsTab, 1), findsOneWidget);
      expect(find.text('Visa'), findsOneWidget);
    });
  });
}
