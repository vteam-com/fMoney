import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/ai_chat_action_model.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/views/home/ai/ai_chat_actions_widget.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps the buttons for [actions] in a minimal app.
Future<void> _pumpActions(WidgetTester tester, List<AiChatAction> actions) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: AiChatActions(actions: actions)),
    ),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PreferenceController.instance = PreferenceController();
    NavigationController(preferences: PreferenceController.to);
    await PreferenceController.to.init();
  });

  tearDown(() {
    PreferenceController.instance = null;
    NavigationController.instance = null;
  });

  testWidgets('shows one button per action, labelled as the AI wrote it', (WidgetTester tester) async {
    await _pumpActions(tester, <AiChatAction>[
      AiChatAction(label: 'Condo fees', viewId: ViewId.viewTransactions),
      AiChatAction(label: 'Groceries', viewId: ViewId.viewCategories),
    ]);

    expect(find.byType(CupertinoButton), findsNWidgets(2));
    expect(find.text('Condo fees'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.byIcon(ViewId.viewCategories.getIconData()), findsOneWidget);
  });

  testWidgets('nothing navigates until the user clicks, then the view opens with its filter and caption', (
    WidgetTester tester,
  ) async {
    NavigationController.to.setView(ViewId.viewCashFlow);
    await _pumpActions(tester, <AiChatAction>[
      AiChatAction(label: 'Condo', viewId: ViewId.viewTransactions, selectedId: 42, textFilter: 'condo'),
    ]);
    expect(NavigationController.to.currentView, ViewId.viewCashFlow);

    await tester.tap(find.text('Condo'));
    await tester.pumpAndSettle();

    final PreferenceController preferences = PreferenceController.to;
    expect(NavigationController.to.currentView, ViewId.viewTransactions);
    expect(preferences.getString(ViewId.viewTransactions.getViewPreferenceId(settingKeyFilterText)), 'condo');
    expect(
      preferences.getString(ViewId.viewTransactions.getViewPreferenceId(settingKeyFilterCaption)),
      AppL10n.tr(AppTranslationKeys.aiListCaption, params: <String, String>{'label': 'Condo'}),
    );
    expect(preferences.getInt(ViewId.viewTransactions.getViewPreferenceId(settingKeySelectedListItemId)), 42);
  });
}
