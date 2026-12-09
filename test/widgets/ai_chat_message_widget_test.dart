import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/home/ai/ai_chat_actions_widget.dart';
import 'package:money/views/home/ai/ai_chat_message_widget.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// Returns a message of [type] with [text], the [payload] sent for it and the [actions] it offers.
ChatMessage _message(
  String text,
  ChatFrom type, {
  Map<String, dynamic> payload = const <String, dynamic>{},
  List<AiChatAction> actions = const <AiChatAction>[],
}) => ChatMessage(
  message: text,
  type: type,
  timestamp: DateTime(2024, 5, 1, 9, 30),
  payloadSentToOllama: payload,
  actions: actions,
);

/// Returns [count] lines, each `row-N-end` so no line's text is part of another's.
String _lines(int count) => List<String>.generate(count, (int i) => 'row-${i + 1}-end').join('\n');

/// Pumps [message] in a wide app; toggling flips its expanded state as the AI view does.
Future<void> _pumpMessage(WidgetTester tester, ChatMessage message) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      scaffoldMessengerKey: SnackBarService.scaffoldKey,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (BuildContext _, StateSetter setState) => SingleChildScrollView(
            child: ChatMessageWidget(
              message: message,
              onToggleExpanded: () => setState(() => message.isExpanded = !message.isExpanded),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Returns the markdown text the bubble shows.
String _shownMarkdown(WidgetTester tester) => tester.widget<MarkdownBody>(find.byType(MarkdownBody)).data;

/// Records every text the app copies to the clipboard into [copied].
void _captureClipboard(WidgetTester tester, List<String> copied) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
}

void main() {
  testWidgets('a short message is shown whole, trimmed, with no Read More', (WidgetTester tester) async {
    await _pumpMessage(tester, _message('  Hello there  \n', ChatFrom.ai));

    expect(_shownMarkdown(tester), 'Hello there');
    expect(find.text(AppL10n.tr(AppTranslationKeys.readMore)), findsNothing);
  });

  testWidgets('a message over 100 lines shows its first 50, and Read More / Read Less toggle the rest', (
    WidgetTester tester,
  ) async {
    await _pumpMessage(tester, _message(_lines(101), ChatFrom.ai));

    final String preview = _shownMarkdown(tester);
    expect(preview, startsWith('row-1-end\n'));
    expect(preview, contains('row-50-end'));
    expect(preview, isNot(contains('row-51-end')));
    expect(preview, endsWith(AppL10n.tr(AppTranslationKeys.chatTruncatedSuffix)));

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.readMore)));
    await tester.pump();
    expect(_shownMarkdown(tester), _lines(101));

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.readLess)));
    await tester.pump();
    expect(_shownMarkdown(tester), isNot(contains('row-101-end')));
  });

  testWidgets('a message of exactly 100 lines is not truncated', (WidgetTester tester) async {
    await _pumpMessage(tester, _message(_lines(100), ChatFrom.user));

    expect(_shownMarkdown(tester), _lines(100));
    expect(find.text(AppL10n.tr(AppTranslationKeys.readMore)), findsNothing);
  });

  testWidgets('the buttons the answer offers are shown only when it has some', (WidgetTester tester) async {
    await _pumpMessage(tester, _message('Plain', ChatFrom.ai));
    expect(find.byType(AiChatActions), findsNothing);

    await _pumpMessage(
      tester,
      _message(
        'See them',
        ChatFrom.ai,
        actions: <AiChatAction>[AiChatAction(label: 'Condo', viewId: ViewId.viewTransactions)],
      ),
    );
    expect(find.byType(AiChatActions), findsOneWidget);
    expect(find.text('Condo'), findsOneWidget);
  });

  testWidgets('AI details show the time, elapsed time and content, copy the message, and close', (
    WidgetTester tester,
  ) async {
    final List<String> copied = <String>[];
    _captureClipboard(tester, copied);
    final ChatMessage message = _message('The total is 42.', ChatFrom.ai);
    await _pumpMessage(tester, message);

    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.viewMessageDetails)));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.messageDetails)), findsOneWidget);
    expect(
      find.text(
        AppL10n.tr(
          AppTranslationKeys.timestampTimestamp,
          params: <String, String>{'timestamp': message.timestamp.toString()},
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(MyAlertDialog), matching: find.byType(SelectableText)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<SelectableText>(
            find.descendant(of: find.byType(MyAlertDialog), matching: find.byType(SelectableText)),
          )
          .data,
      'The total is 42.',
    );

    await tester.tap(
      find.descendant(
        of: find.byType(MyAlertDialog),
        matching: find.byTooltip(AppL10n.tr(AppTranslationKeys.copyToClipboard)),
      ),
    );
    await tester.pump();
    expect(copied, <String>['The total is 42.']);
    await tester.pump();
    expect(find.text(AppL10n.tr(AppTranslationKeys.copiedToClipboard)), findsOneWidget);

    await tester.tap(find.byKey(Constants.keyButtonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(MyAlertDialog), findsNothing);
  });

  testWidgets('user details show the prompt sent as indented JSON, copy it, and close', (WidgetTester tester) async {
    final List<String> copied = <String>[];
    _captureClipboard(tester, copied);
    final Map<String, dynamic> payload = <String, dynamic>{'model': 'llama', 'stream': false};
    await _pumpMessage(tester, _message('What did I spend?', ChatFrom.user, payload: payload));

    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.viewPromptDetails)));
    await tester.pumpAndSettle();

    final String expectedJson = const JsonEncoder.withIndent('  ').convert(payload);
    expect(find.text(AppL10n.tr(AppTranslationKeys.fullPromptSentToAi)), findsOneWidget);
    expect(
      tester
          .widget<SelectableText>(
            find.descendant(of: find.byType(MyAlertDialog), matching: find.byType(SelectableText)),
          )
          .data,
      expectedJson,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(MyAlertDialog),
        matching: find.byTooltip(AppL10n.tr(AppTranslationKeys.copyToClipboard)),
      ),
    );
    await tester.pump();
    expect(copied, <String>[expectedJson]);
    await tester.pump();
    expect(find.text(AppL10n.tr(AppTranslationKeys.copiedToClipboard)), findsOneWidget);

    await tester.tap(find.byKey(Constants.keyButtonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(MyAlertDialog), findsNothing);
  });
}
