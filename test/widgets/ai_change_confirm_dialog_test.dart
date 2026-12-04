import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/views/home/ai/ai_change_confirm_dialog.dart';

/// Pumps a page whose button opens the confirm dialog for [summary] and [details], and records each answer
/// in [answers].
Future<void> _pumpOpener(WidgetTester tester, String summary, List<String> details, List<bool> answers) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () async =>
                answers.add(await showAiChangeConfirmDialog(context, summary: summary, details: details)),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the summary, each detail line and the pending note', (WidgetTester tester) async {
    final List<bool> answers = <bool>[];
    await _pumpOpener(tester, 'Set category of 2 transactions', <String>['Row A', 'Row B'], answers);

    expect(find.text(AppL10n.tr(AppTranslationKeys.aiConfirmChangeTitle)), findsOneWidget);
    expect(find.text('Set category of 2 transactions'), findsOneWidget);
    expect(find.text('Row A'), findsOneWidget);
    expect(find.text('Row B'), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.aiConfirmChangePendingNote)), findsOneWidget);
    expect(answers, isEmpty);
  });

  testWidgets('Apply closes the dialog and answers true', (WidgetTester tester) async {
    final List<bool> answers = <bool>[];
    await _pumpOpener(tester, 'Merge payees', <String>[], answers);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.apply)));
    await tester.pumpAndSettle();

    expect(answers, <bool>[true]);
    expect(find.text('Merge payees'), findsNothing);
  });

  testWidgets('Cancel closes the dialog and answers false', (WidgetTester tester) async {
    final List<bool> answers = <bool>[];
    await _pumpOpener(tester, 'Merge payees', <String>[], answers);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();

    expect(answers, <bool>[false]);
    expect(find.text('Merge payees'), findsNothing);
  });

  testWidgets('tapping outside does not dismiss the dialog', (WidgetTester tester) async {
    final List<bool> answers = <bool>[];
    await _pumpOpener(tester, 'Merge payees', <String>[], answers);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.text('Merge payees'), findsOneWidget);
    expect(answers, isEmpty);
  });
}
