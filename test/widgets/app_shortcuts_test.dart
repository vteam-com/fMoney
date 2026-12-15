import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/main.dart';
import 'package:money/views/imports/shared/transactions_import_panel.dart';
import 'package:money/views/screens/welcome_screen.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  setUp(resetTestData);

  /// Pumps the whole app and lets its startup settle.
  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(MyApp());
    await tester.pump();
    addTearDown(() async {
      // let the startup timers finish once the app is gone
      SnackBarService.clearQueue();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
    });
  }

  /// Presses Control + [key], the shortcut the app binds next to Command + [key].
  Future<void> pressShortcut(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pump();
  }

  testWidgets('zoom shortcuts grow, shrink and reset the text scale', (WidgetTester tester) async {
    await pumpApp(tester);

    await pressShortcut(tester, LogicalKeyboardKey.equal);
    expect(PreferenceController.to.textScale, closeTo(1.1, 0.001));

    await pressShortcut(tester, LogicalKeyboardKey.minus);
    await pressShortcut(tester, LogicalKeyboardKey.minus);
    expect(PreferenceController.to.textScale, closeTo(0.9, 0.001));

    await pressShortcut(tester, LogicalKeyboardKey.digit0);
    expect(PreferenceController.to.textScale, 1);
  });

  testWidgets('the rebalance shortcut runs and confirms the recalculation', (WidgetTester tester) async {
    await pumpApp(tester);

    await pressShortcut(tester, LogicalKeyboardKey.keyR);
    await tester.pump();

    expect(find.text(AppL10n.tr(AppTranslationKeys.rebalanceMenuItem)), findsOneWidget);
    expect(find.text(AppL10n.tr(AppTranslationKeys.success)), findsOneWidget);
  });

  testWidgets('the new transaction shortcut opens the text import', (WidgetTester tester) async {
    createTestAccount();
    await pumpApp(tester);
    expect(find.byType(ImportTransactionsPanel), findsNothing);

    await pressShortcut(tester, LogicalKeyboardKey.keyT);
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(ImportTransactionsPanel), findsOneWidget);
  });

  testWidgets('the new and open file shortcuts start File New and File Open', (WidgetTester tester) async {
    await pumpApp(tester);
    // the welcome page, once shown, replaces every route, the prompt included
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    for (final LogicalKeyboardKey key in <LogicalKeyboardKey>[LogicalKeyboardKey.keyN, LogicalKeyboardKey.keyO]) {
      // a pending change, so either command first asks about it
      createTestAccount();

      await pressShortcut(tester, key);
      await tester.pumpAndSettle();
      expect(find.text(AppL10n.tr(AppTranslationKeys.unsavedChanges)), findsOneWidget);

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.cancel)));
      await tester.pumpAndSettle();
    }
  });
}
