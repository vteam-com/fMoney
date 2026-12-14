import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/helpers/category_type_helper.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/category_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/domain/transaction_entity.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/transfer/transfer_import_fields_model.dart';
import 'package:money/views/imports/transfer/transfer_import_panel.dart';
import 'package:money/views/imports/transfer/transfer_import_view.dart';
import 'package:money/widgets/pickers/edit_box_date_picker_widget.dart';
import 'package:money/widgets/pickers/edit_box_picker_widget.dart';
import 'package:money/widgets/pure/my_text_input_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Returns the text field of the [index]th account picker (0 = from, 1 = to).
Finder _accountField(int index) =>
    find.descendant(of: find.byKey(Constants.keyAccountPicker).at(index), matching: find.byType(CupertinoTextField));

/// Returns the text field of the plain text input hinted [hintKey] (amount or memo).
Finder _textInput(String hintKey) => find.descendant(
  of: find.byWidgetPredicate((Widget w) => w is MyTextInput && w.hintText == AppL10n.tr(hintKey)),
  matching: find.byType(CupertinoTextField),
);

/// Returns the text field of the date picker.
Finder _dateField() =>
    find.descendant(of: find.byType(PickerEditBoxDate), matching: find.byType(CupertinoTextField)).first;

/// Returns the text field of the category picker.
Finder _categoryField() => find.descendant(
  of: find.byWidgetPredicate((Widget w) => w is PickerEditBox && w.title == AppL10n.tr(AppTranslationKeys.category)),
  matching: find.byType(CupertinoTextField),
);

void main() {
  late AppServices services;
  late Account checking;
  late Account savings;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount('Checking');
    savings = createTestAccount('Savings');
  });

  tearDown(() => disposeTestServices(services));

  /// Builds transfer fields from [from] to [to] for [amount].
  ImportFieldsForTransfer fields(Account from, Account to, {double amount = 0}) => ImportFieldsForTransfer(
    accountFrom: from,
    accountTo: to,
    date: DateTime(2024, 6, 1),
    category: null,
    amount: amount,
    memo: '',
  );

  /// Opens the transfer dialog for [inputData] (the default fields when null) and settles.
  Future<void> openTransfer(WidgetTester tester, [ImportFieldsForTransfer? inputData]) async {
    await pumpTestApp(
      tester,
      services,
      ElevatedButton(
        onPressed: () => showImportTransfer(data: Data(), inputData: inputData),
        child: const Text('Launch'),
      ),
    );
    await tester.tap(find.text('Launch'));
    await tester.pumpAndSettle();
  }

  /// Taps the Record transfer button.
  Future<void> record(WidgetTester tester) async {
    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.recordTransfer)));
    await tester.pumpAndSettle();
  }

  testWidgets('the default transfer uses one account twice and cannot be recorded', (WidgetTester tester) async {
    await openTransfer(tester);

    expect(find.text(AppL10n.tr(AppTranslationKeys.pleaseSelectDifferentAccounts)), findsOneWidget);
    expect(_textInput(AppTranslationKeys.amount), findsNothing);

    await record(tester);

    expect(find.text(AppL10n.tr(AppTranslationKeys.selectValidAccounts)), findsOneWidget);
    expect(Data().transactions.length, 0);
    await dismissSnackBars(tester);
  });

  testWidgets('picking a different destination shows the transfer fields', (WidgetTester tester) async {
    final ImportFieldsForTransfer inputData = fields(checking, checking);
    await openTransfer(tester, inputData);

    await tester.enterText(_accountField(1), 'Savings');
    await tester.pumpAndSettle();

    expect(inputData.accountTo, same(savings));
    expect(find.text(AppL10n.tr(AppTranslationKeys.pleaseSelectDifferentAccounts)), findsNothing);
    expect(_textInput(AppTranslationKeys.amount), findsOneWidget);
    expect(_textInput(AppTranslationKeys.memo), findsOneWidget);

    await tester.enterText(_accountField(0), 'Savings');
    await tester.pumpAndSettle();

    expect(inputData.accountFrom, same(savings));
    expect(find.text(AppL10n.tr(AppTranslationKeys.pleaseSelectDifferentAccounts)), findsOneWidget);
  });

  testWidgets('an amount that is not a number is refused', (WidgetTester tester) async {
    final ImportFieldsForTransfer inputData = fields(checking, savings, amount: 10);
    await openTransfer(tester, inputData);

    await tester.enterText(_textInput(AppTranslationKeys.amount), 'abc');
    await tester.pumpAndSettle();
    expect(inputData.amount.isNaN, isTrue);

    await record(tester);

    expect(find.text(AppL10n.tr(AppTranslationKeys.importInvalidNumberEntered)), findsOneWidget);
    expect(Data().transactions.length, 0);
    await dismissSnackBars(tester);
  });

  testWidgets('records a linked pair of transactions with the typed fields', (WidgetTester tester) async {
    final Category moving = Data().categories.appendNewMoneyObject(
      Category(id: -1, name: 'Moving', type: CategoryType.expense),
      fireNotification: false,
    );
    final ImportFieldsForTransfer inputData = fields(checking, savings);
    await openTransfer(tester, inputData);

    await tester.enterText(
      _dateField(),
      '2024-07-04',
    );
    await tester.enterText(_categoryField(), 'Moving');
    await tester.enterText(_textInput(AppTranslationKeys.amount), '1,250.50');
    await tester.enterText(_textInput(AppTranslationKeys.memo), 'To savings');
    await tester.pumpAndSettle();

    expect(inputData.date, DateTime(2024, 7, 4));
    expect(inputData.category, same(moving));
    expect(inputData.amount, 1250.5);
    expect(inputData.memo, 'To savings');

    await record(tester);

    final List<Transaction> added = Data().transactions.iterableList().toList();
    expect(added.length, 2);
    final Transaction from = added.firstWhere((Transaction t) => t.fieldAccountId.value == checking.uniqueId);
    final Transaction to = added.firstWhere((Transaction t) => t.fieldAccountId.value == savings.uniqueId);
    expect(from.fieldAmount.value.asDouble(), -1250.5);
    expect(to.fieldAmount.value.asDouble(), 1250.5);
    expect(from.fieldMemo.value, 'To savings');
    expect(from.fieldCategoryId.value, moving.uniqueId);
    expect(from.fieldDateTime.value, DateTime(2024, 7, 4));
    expect(from.fieldTransfer.value, to.uniqueId);
    expect(find.byType(ImportFieldsForTransferPanel), findsNothing);
  });
}
