import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/shared_strings_helper.dart';
import 'package:money/widgets/pure/chat_input_area_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/pure/pop_up_button_face_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// A test host widget for dummy hosting app.
class DummyHostingApp extends StatelessWidget {
  const DummyHostingApp({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: child,
      ),
    );
  }
}

void main() {
  late TextEditingController inputController;
  late bool onSendPromptCalled;
  late bool onCancelCalled;
  late bool onToggleSelectAllCalled;
  late int? toggledAccountId;
  late String sentPromptText;

  setUp(() {
    inputController = TextEditingController();
    onSendPromptCalled = false;
    onCancelCalled = false;
    onToggleSelectAllCalled = false;
    toggledAccountId = null;
    sentPromptText = '';
  });

  tearDown(() {
    inputController.dispose();
  });

  /// Creates the chat input area under test with overridable callbacks and state.
  Widget buildWidget({
    bool processing = false,
    Map<String, Map<int, String>> accountGroupsByLabel = const <String, Map<int, String>>{
      'Banking': <int, String>{
        1: 'Checking',
        2: 'Savings',
      },
      'Credit': <int, String>{
        3: 'Visa',
      },
    },
    Set<int> selectedAccountIds = const <int>{},
    bool selectAllAccounts = true,
  }) {
    return DummyHostingApp(
      child: ChatInputArea(
        inputController: inputController,
        onSendPrompt: (String prompt) {
          onSendPromptCalled = true;
          sentPromptText = prompt;
        },
        isProcessing: processing,
        onCancel: () {
          onCancelCalled = true;
        },
        accountGroupsByLabel: accountGroupsByLabel,
        selectedAccountIds: selectedAccountIds,
        selectAllAccounts: selectAllAccounts,
        onToggleAccountSelection: (int accountId) {
          toggledAccountId = accountId;
        },
        onToggleSelectAllAccounts: () {
          onToggleSelectAllCalled = true;
        },
      ),
    );
  }

  group('ChatInputArea Widget Tests', () {
    for (final double width in <double>[1100, 360]) {
      testWidgets('the accounts menu is the app\'s pop-up button, as tall as a MyDropdown, at $width wide', (
        WidgetTester tester,
      ) async {
        setTestWindowSize(tester, Size(width, 800));
        await tester.pumpWidget(
          DummyHostingApp(
            child: Center(
              child: MyDropdown<int>(value: 1, items: const <int, String>{1: 'All'}, onChanged: (int _) {}),
            ),
          ),
        );
        final double dropdownHeight = tester.getSize(find.byType(PopUpButtonFace)).height;

        await tester.pumpWidget(buildWidget());

        expect(tester.getSize(find.byType(PopUpButtonFace)).height, dropdownHeight);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('displays preset buttons', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.text(AppL10n.tr(AppTranslationKeys.accountNames)), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.largestTransactions)), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.analyzeSpending)), findsOneWidget);
      expect(find.text(AppL10n.tr(AppTranslationKeys.expensePredictions)), findsOneWidget);
    });

    testWidgets('displays all accounts in dropdown caption when selecting all', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      final String caption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      expect(find.text(caption), findsOneWidget);
    });

    testWidgets('displays selected account count in dropdown caption', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildWidget(
          selectAllAccounts: false,
          selectedAccountIds: const <int>{1},
        ),
      );

      final String caption = '1 ${AppL10n.tr(AppTranslationKeys.account).toLowerCase()}';
      expect(find.text(caption), findsOneWidget);
    });

    testWidgets('opens account menu and selects all', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      final String caption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      await tester.tap(find.text(caption));
      await tester.pumpAndSettle();

      final Finder allMenuItem = find
          .widgetWithText(CheckedPopupMenuItem<String>, AppL10n.tr(AppTranslationKeys.allLabel))
          .last;
      await tester.ensureVisible(allMenuItem);
      await tester.tap(allMenuItem);
      await tester.pumpAndSettle();

      expect(onToggleSelectAllCalled, true);
    });

    testWidgets('opens account menu and shows grouped account headings', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      final String caption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      await tester.tap(find.text(caption));
      await tester.pumpAndSettle();

      expect(find.text('Banking').last, findsOneWidget);
      expect(find.text('Credit').last, findsOneWidget);
    });

    testWidgets('opens account menu and selects one account', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget(selectAllAccounts: false));

      await tester.tap(find.text('0 ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}'));
      await tester.pumpAndSettle();

      final Finder checkingMenuItem = find.widgetWithText(CheckedPopupMenuItem<String>, 'Checking').last;
      await tester.ensureVisible(checkingMenuItem);
      await tester.tap(checkingMenuItem);
      await tester.pumpAndSettle();

      expect(toggledAccountId, 1);
    });

    testWidgets('displays text input field with proper hint', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(find.text(SharedStrings.aiAssistantHint), findsOneWidget);
    });

    testWidgets('shows send button when not processing', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget(processing: false));

      expect(find.byIcon(CupertinoIcons.paperplane), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.xmark_circle_fill), findsNothing);
    });

    testWidgets('shows cancel button when processing', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget(processing: true));

      expect(find.byIcon(CupertinoIcons.xmark_circle_fill), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.paperplane), findsNothing);
    });

    testWidgets('calls onSendPrompt when account names button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.accountNames)));
      await tester.pump();

      expect(onSendPromptCalled, true);
      expect(sentPromptText, AppL10n.tr(AppTranslationKeys.accountNames));
    });

    testWidgets('calls onSendPrompt when largest transactions button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.largestTransactions)));
      await tester.pump();

      expect(onSendPromptCalled, true);
      expect(sentPromptText, AppL10n.tr(AppTranslationKeys.largestTransactions));
    });

    testWidgets('calls onSendPrompt with text field content when send button is tapped', (
      WidgetTester tester,
    ) async {
      const String testText = 'Test prompt';
      await tester.pumpWidget(buildWidget());

      await tester.enterText(find.byType(CupertinoTextField), testText);
      await tester.tap(find.byIcon(CupertinoIcons.paperplane));
      await tester.pump();

      expect(onSendPromptCalled, true);
      expect(sentPromptText, testText);
    });

    testWidgets('does not call onSendPrompt when send button is tapped with empty text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(find.byIcon(CupertinoIcons.paperplane));
      await tester.pump();

      expect(onSendPromptCalled, false);
    });

    testWidgets('calls onSendPrompt when enter is pressed in text field', (WidgetTester tester) async {
      const String testText = 'Test prompt from enter';
      await tester.pumpWidget(buildWidget());

      await tester.enterText(find.byType(CupertinoTextField), testText);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(onSendPromptCalled, true);
      expect(sentPromptText, testText);
    });

    testWidgets('does not call onSendPrompt when shift+enter is pressed in text field', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.enterText(find.byType(CupertinoTextField), 'First line');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(onSendPromptCalled, false);
    });

    testWidgets('text field accepts multiple lines', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      final CupertinoTextField field = tester.widget<CupertinoTextField>(find.byType(CupertinoTextField));
      expect(field.maxLines, greaterThan(1));
      expect(field.textInputAction, TextInputAction.newline);
    });

    testWidgets('does not call onSendPrompt when enter is pressed with blank text', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.enterText(find.byType(CupertinoTextField), '   ');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(onSendPromptCalled, false);
    });

    for (final double width in <double>[1200, 360]) {
      testWidgets('multi-line prompt does not overflow at width $width', (WidgetTester tester) async {
        setTestWindowSize(tester, Size(width, 800));
        await tester.pumpWidget(buildWidget());

        await tester.enterText(
          find.byType(CupertinoTextField),
          List<String>.filled(10, 'A long line of prompt text').join('\n'),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('calls onCancel when cancel button is tapped', (WidgetTester tester) async {
      await tester.pumpWidget(buildWidget(processing: true));

      await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
      await tester.pump();

      expect(onCancelCalled, true);
    });

    testWidgets('shows no-account message in menu when there are no account options', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(
          accountGroupsByLabel: const <String, Map<int, String>>{},
        ),
      );

      final String caption =
          '${AppL10n.tr(AppTranslationKeys.allLabel)} ${AppL10n.tr(AppTranslationKeys.accounts).toLowerCase()}';
      await tester.tap(find.text(caption));
      await tester.pumpAndSettle();

      expect(find.text(AppL10n.tr(AppTranslationKeys.noAccounts)), findsOneWidget);
    });
  });
}
