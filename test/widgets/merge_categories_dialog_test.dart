import 'package:flutter_test/flutter_test.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/dialogs/merge_categories_dialog.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/my_button_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// The button that opens the dialog, as the Categories view's Merge button does.
const Key _openDialogKey = Key('open_merge_categories_dialog');

void main() {
  late AppServices services;
  late Category food;

  setUp(() {
    resetTestData();
    services = createTestServices();
    Data().categories.getOrCreate('Food:Groceries', CategoryType.expense);
    Data().categories.getOrCreate('Home', CategoryType.expense);
    food = Data().categories.getByName('Food')!;
  });

  tearDown(() => disposeTestServices(services));

  /// Opens the dialog moving [food].
  Future<void> openDialog(WidgetTester tester) async {
    await pumpTestApp(
      tester,
      services,
      Builder(
        builder: (BuildContext context) => MyButton(
          key: _openDialogKey,
          text: '',
          onPressed: () => adaptiveScreenSizeDialog(
            context: context,
            child: MergeCategoriesTransactionsDialog(categoryToMove: food, data: Data()),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(_openDialogKey));
    await tester.pumpAndSettle();
  }

  /// Opens the dialog moving [food], then picks from its category list the one whose name ends with [leafName]:
  /// the list shows each level of a name apart.
  Future<void> openAndPick(WidgetTester tester, String leafName) async {
    await openDialog(tester);
    await tester.tap(find.byKey(const Key('key_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(leafName).last);
    await tester.pumpAndSettle();
  }

  /// Taps the dialog's action button captioned by [captionKey].
  Future<void> tapAction(WidgetTester tester, String captionKey) async {
    await tester.tap(find.widgetWithText(MyButton, AppL10n.tr(captionKey)));
    await tester.pumpAndSettle();
  }

  testWidgets('until another category is picked, the dialog asks for one instead of offering actions', (
    WidgetTester tester,
  ) async {
    await openDialog(tester);

    expect(
      find.text(AppL10n.tr(AppTranslationKeys.pickDifferentCategoryThan, params: <String, String>{'category': 'Food'})),
      findsOneWidget,
    );
    expect(find.widgetWithText(MyButton, AppL10n.tr(AppTranslationKeys.append)), findsNothing);
  });

  testWidgets('Append moves the category under the one picked and closes the dialog', (WidgetTester tester) async {
    await openAndPick(tester, 'Home');
    await tapAction(tester, AppTranslationKeys.append);

    expect(find.byType(MergeCategoriesTransactionsDialog), findsNothing);
    expect(food.fieldParentId.value, Data().categories.getByName('Home')!.uniqueId);
    expect(Data().categories.getByName('Home:Food:Groceries'), isNotNull);
  });

  for (final String captionKey in <String>[AppTranslationKeys.append, AppTranslationKeys.merge]) {
    testWidgets('$captionKey refuses to move a category under its own child, and keeps the dialog open', (
      WidgetTester tester,
    ) async {
      await openAndPick(tester, 'Groceries');
      await tapAction(tester, captionKey);

      expect(find.text(AppL10n.tr(AppTranslationKeys.cannotMoveCategoryUnderItself)), findsOneWidget);
      expect(find.byType(MergeCategoriesTransactionsDialog), findsOneWidget);
      expect(food.fieldParentId.value, -1);
      await dismissSnackBars(tester);
    });
  }
}
