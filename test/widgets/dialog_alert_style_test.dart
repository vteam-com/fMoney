import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/dialogs/confirmation_dialog.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

/// Pumps a window wide enough for the desktop dialog frame, with a button that runs [open] to show a dialog.
Future<void> _pumpOpener(WidgetTester tester, void Function(BuildContext) open) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(onPressed: () => open(context), child: const Text('open')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

/// Presses and releases Return, then lets the dialog close.
Future<void> _pressReturn(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Return runs the default action of a confirmation', (WidgetTester tester) async {
    bool confirmed = false;
    await _pumpOpener(
      tester,
      (BuildContext context) => showConfirmationDialog(
        context: context,
        title: 'Apply',
        question: 'Apply the fix?',
        buttonText: 'Apply fix',
        onConfirmation: () => confirmed = true,
      ),
    );

    await _pressReturn(tester);

    expect(confirmed, isTrue);
    expect(find.text('Apply the fix?'), findsNothing);
  });

  testWidgets('Return cancels a destructive confirmation, which is a compact alert', (WidgetTester tester) async {
    bool deleted = false;
    await _pumpOpener(
      tester,
      (BuildContext context) => showConfirmationDialog(
        context: context,
        title: 'Delete',
        question: 'Delete 3 payees?',
        buttonText: 'Delete',
        isDestructive: true,
        onConfirmation: () => deleted = true,
      ),
    );

    expect(tester.widget<MyAlertDialog>(find.byType(MyAlertDialog)).isCompact, isTrue);
    await _pressReturn(tester);

    expect(deleted, isFalse);
    expect(find.text('Delete 3 payees?'), findsNothing);
  });

  testWidgets('a confirmation answers true when confirmed and false when cancelled', (WidgetTester tester) async {
    final List<bool> answers = <bool>[];
    await _pumpOpener(
      tester,
      (BuildContext context) async =>
          answers.add(await showConfirmationDialog(context: context, title: 'Apply', buttonText: 'Apply fix')),
    );
    await tester.tap(find.text('Apply fix'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
    await tester.pumpAndSettle();

    expect(answers, <bool>[true, false]);
  });

  testWidgets('Return in a focused text field is left to the field', (WidgetTester tester) async {
    final List<String> submitted = <String>[];
    await _pumpOpener(
      tester,
      (BuildContext context) => showDialog<void>(
        context: context,
        builder: (BuildContext dialogContext) => MyAlertDialog(
          title: 'Name',
          onReturn: () => submitted.add('dialog'),
          child: MyTextInput(onFieldSubmitted: (String _) => submitted.add('field')),
        ),
      ),
    );

    await tester.showKeyboard(find.byType(MyTextInput));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(submitted, isNot(contains('dialog')));
    expect(find.byType(MyAlertDialog), findsOneWidget);
  });

  testWidgets('a dialog with an icon still shows its title', (WidgetTester tester) async {
    await _pumpOpener(
      tester,
      (BuildContext context) => showDialog<void>(
        context: context,
        builder: (BuildContext _) => const MyAlertDialog(title: 'Title', icon: Icons.info_outline, child: Text('Body')),
      ),
    );

    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
  });

  testWidgets('the unsaved-changes "Don\'t Save" wording is localized', (WidgetTester tester) async {
    expect(AppL10n.tr(AppTranslationKeys.discardChanges), "Don't Save");
  });
}
