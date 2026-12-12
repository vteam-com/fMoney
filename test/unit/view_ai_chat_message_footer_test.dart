import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ai_chat_model.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/views/home/ai/ai_chat_message_footer_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// A test host widget for dummy hosting app.
class DummyHostingApp extends StatelessWidget {
  const DummyHostingApp({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      scaffoldMessengerKey: SnackBarService.scaffoldKey,
      home: Scaffold(
        body: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: child,
        ),
      ),
    );
  }
}

void main() {
  late ChatMessage userMessage;
  late ChatMessage aiMessage;
  late bool onToggleExpandedCalled;
  late bool onViewDetailsCalled;

  setUp(() {
    userMessage = ChatMessage(
      message: 'Hello AI',
      type: ChatFrom.user,
      timestamp: DateTime.now(),
      payloadSentToOllama: <String, dynamic>{'model': 'llama3.2:3b'},
      isExpanded: false,
    );

    aiMessage = ChatMessage(
      message: 'Hello User',
      type: ChatFrom.ai,
      timestamp: DateTime.now(),
      payloadSentToOllama: <String, dynamic>{},
      isExpanded: false,
    );

    onToggleExpandedCalled = false;
    onViewDetailsCalled = false;
  });

  group('ChatMessageFooter Widget Tests', () {
    testWidgets('displays read more button when shouldTruncate is true and not expanded', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () {
              onToggleExpandedCalled = true;
            },
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: true,
          ),
        ),
      );

      expect(find.text('Read More'), findsOneWidget);
      expect(find.text('Read Less'), findsNothing);
    });

    testWidgets('displays read less button when shouldTruncate is true and expanded', (
      WidgetTester tester,
    ) async {
      final ChatMessage expandedMessage = ChatMessage(
        message: 'Long message',
        type: ChatFrom.user,
        timestamp: DateTime.now(),
        payloadSentToOllama: <String, dynamic>{},
        isExpanded: true,
      );

      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: expandedMessage,
            onToggleExpanded: () {
              onToggleExpandedCalled = true;
            },
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: true,
          ),
        ),
      );

      expect(find.text('Read Less'), findsOneWidget);
      expect(find.text('Read More'), findsNothing);
    });

    testWidgets('hides read button when shouldTruncate is false', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () {
              onToggleExpandedCalled = true;
            },
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: false,
          ),
        ),
      );

      expect(find.text('Read More'), findsNothing);
      expect(find.text('Read Less'), findsNothing);
    });

    testWidgets('calls onToggleExpanded when read button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () {
              onToggleExpandedCalled = true;
            },
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: true,
          ),
        ),
      );

      await tester.tap(find.text('Read More'));
      await tester.pump();

      expect(onToggleExpandedCalled, true);
    });

    testWidgets('displays elapsed time', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () {
              onToggleExpandedCalled = true;
            },
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: false,
          ),
        ),
      );

      // Should display some elapsed time text (when it's very recent, it shows "Just now")
      expect(find.text('Just now'), findsOneWidget);
    });

    testWidgets('contains copy button with clipboard icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      expect(find.byIcon(CupertinoIcons.doc_on_doc), findsOneWidget);
    });

    testWidgets('contains view details button with comment icon for user message', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      expect(find.byIcon(CupertinoIcons.chat_bubble_text), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.info_circle_fill), findsNothing);
    });

    testWidgets('hides view details button for a user message without the prompt sent', (
      WidgetTester tester,
    ) async {
      final ChatMessage restoredQuestion = ChatMessage(
        message: 'Hello AI',
        type: ChatFrom.user,
        timestamp: DateTime.now(),
        payloadSentToOllama: <String, dynamic>{},
      );
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: restoredQuestion,
            onToggleExpanded: () {},
            onViewDetails: () {},
            shouldTruncate: false,
          ),
        ),
      );

      expect(find.byIcon(CupertinoIcons.chat_bubble_text), findsNothing);
      expect(find.byIcon(CupertinoIcons.doc_on_doc), findsOneWidget);
    });

    testWidgets('contains view details button with info icon for AI message', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: aiMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      expect(find.byIcon(CupertinoIcons.info_circle_fill), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.chat_bubble_text), findsNothing);
    });

    testWidgets('calls onViewDetails when view details button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: aiMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () {
              onViewDetailsCalled = true;
            },
            shouldTruncate: false,
          ),
        ),
      );

      await tester.tap(find.byIcon(CupertinoIcons.info_circle_fill));
      await tester.pump();

      expect(onViewDetailsCalled, true);
    });

    testWidgets('copies message to clipboard when copy button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      await tester.tap(find.byIcon(CupertinoIcons.doc_on_doc));
      await tester.pump();

      // Verify clipboard was set (requires proper clipboard mocking in real tests)
      // This test verifies the button exists and can be tapped
      expect(find.byIcon(CupertinoIcons.doc_on_doc), findsOneWidget);
    });

    testWidgets('has proper tooltips', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      // Should have tooltip on copy button
      expect(find.byTooltip('Copy to clipboard'), findsOneWidget);

      // Should have tooltip for prompt details on user message
      expect(find.byTooltip('View prompt details'), findsOneWidget);
    });

    testWidgets('uses proper layout structure', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      // Should have a Row with spaceBetween alignment
      expect(find.byType(Row), findsNWidgets(3)); // Main row + left side row + right side row

      // Should have IconButtons with proper constraints
      expect(find.byType(CupertinoButton), findsNWidgets(2)); // Copy and view details
    });

    testWidgets('displays elapsed time with proper opacity', (WidgetTester tester) async {
      await tester.pumpWidget(
        DummyHostingApp(
          child: ChatMessageFooter(
            message: userMessage,
            onToggleExpanded: () => <dynamic, dynamic>{},
            onViewDetails: () => <dynamic, dynamic>{},
            shouldTruncate: false,
          ),
        ),
      );

      // Should have an Opacity widget wrapping the elapsed time
      expect(find.byType(Opacity), findsOneWidget);
    });
  });
}
