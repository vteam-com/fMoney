import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/pure/center_message_widget.dart';

void main() {
  testWidgets('the empty-state factories state what is missing, as no-data messages', (WidgetTester tester) async {
    final CenterMessage noItems = CenterMessage.noItems();
    expect(noItems.message, AppL10n.tr(AppTranslationKeys.noItems));
    expect(noItems.kind, CenterMessageKind.noData);

    final CenterMessage noData = CenterMessage.noData();
    expect(noData.message, AppL10n.tr(AppTranslationKeys.noDataToDisplay));
    expect(noData.kind, CenterMessageKind.noData);

    const Text action = Text('Add');
    final CenterMessage noTransaction = CenterMessage.noTransaction(hint: 'Import a file', child: action);
    expect(noTransaction.message, AppL10n.tr(AppTranslationKeys.noTransactions));
    expect(noTransaction.kind, CenterMessageKind.noData);
    expect(noTransaction.hint, 'Import a file');
    expect(noTransaction.child, same(action));
  });

  testWidgets('a list with no items shows its message under the no-data icon', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CenterMessage.noItems())));

    expect(find.text(AppL10n.tr(AppTranslationKeys.noItems)), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.tray), findsOneWidget);
  });
}
