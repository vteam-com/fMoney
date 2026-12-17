import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/payee_entity.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/dialogs/merge_payees_dialog.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/dialogs/merge_categories_dialog.dart';
import 'package:money/views/panels/dialogs/reconcile_dialog.dart';
import 'package:money/views/screens/about_screen.dart';
import 'package:money/widgets/pure/name_value_flow_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Expects every label of [labelKeys] to show, in one [NameValueFlow], with nothing overflowing.
  void expectLabelsInOneFlow(WidgetTester tester, List<String> labelKeys) {
    expect(tester.takeException(), isNull);
    expect(find.byType(NameValueFlow), findsOneWidget);
    for (final String key in labelKeys) {
      expect(
        find.descendant(of: find.byType(NameValueFlow), matching: find.text(AppL10n.tr(key))),
        findsOneWidget,
        reason: key,
      );
    }
  }

  for (final Size size in <Size>[const Size(360, 800), const Size(1200, 800)]) {
    group('at ${size.width.toInt()} wide', () {
      testWidgets('the About page lists its version details', (WidgetTester tester) async {
        await pumpTestApp(tester, services, const AboutPage(), size: size);

        expectLabelsInOneFlow(tester, <String>[
          AppTranslationKeys.versionLabel,
          AppTranslationKeys.buildNumberLabel,
          AppTranslationKeys.packageNameLabel,
        ]);
      });

      testWidgets('the reconcile dialog lists the account state and the statement inputs', (
        WidgetTester tester,
      ) async {
        final Account checking = createTestAccount();
        await pumpDialogOpener(
          tester,
          (BuildContext context) => showReconcileDialog(
            context: context,
            account: checking,
            data: Data(),
            onStart: (_) {},
          ),
          size: size,
        );

        expectLabelsInOneFlow(tester, <String>[
          AppTranslationKeys.lastReconciled,
          AppTranslationKeys.reconciledBalance,
          AppTranslationKeys.statementDate,
          AppTranslationKeys.aiStatementBalance,
        ]);
      });

      testWidgets('the category merge dialog shows the category to move and the pick', (WidgetTester tester) async {
        final Category food = createTestCategory('Food');
        await pumpTestApp(
          tester,
          services,
          MergeCategoriesTransactionsDialog(categoryToMove: food, data: Data()),
          size: size,
        );

        expectLabelsInOneFlow(tester, <String>[AppTranslationKeys.fromCategory, AppTranslationKeys.toCategory]);
        expect(find.descendant(of: find.byType(NameValueFlow), matching: find.text('Food')), findsWidgets);
      });

      testWidgets('the payee merge dialog shows the payee to move and the pick', (WidgetTester tester) async {
        final Transaction transaction = createTestTransaction(createTestAccount(), 'Coffee');
        final Payee coffee = Data().payees.getByName('Coffee')!;
        await pumpTestApp(
          tester,
          services,
          MergeTransactionsDialog(
            currentPayee: coffee,
            transactions: <Transaction>[transaction],
            data: Data(),
          ),
          size: size,
        );

        expectLabelsInOneFlow(tester, <String>[AppTranslationKeys.fromPayee, AppTranslationKeys.toPayee]);
      });
    });
  }
}
