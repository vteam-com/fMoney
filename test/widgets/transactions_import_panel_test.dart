import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/shared/transactions_import_panel.dart';
import 'package:money/widgets/columns/value_parser.dart';
import 'package:money/widgets/columns/value_quality.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Records what [ImportTransactionsPanel] reports through its callbacks.
class _PanelProbe {
  /// Last parser reported by the panel.
  ValuesParser? parser;

  /// Accounts picked in the panel, in order.
  final List<Account> pickedAccounts = <Account>[];

  /// Amounts of the last parsed rows.
  List<double> get amounts => parser!.lines.map((ValuesQuality v) => v.amount.asAmount()).toList();

  /// Dates of the last parsed rows.
  List<DateTime?> get dates => parser!.lines.map((ValuesQuality v) => v.date.asDate()).toList();
}

void main() {
  late AppServices services;
  late Account checking;

  setUp(() {
    resetTestData();
    services = createTestServices();
    checking = createTestAccount('Checking');
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps the panel for [account] with [text] and an optional [preferredCurrencyCode]; returns its probe.
  Future<_PanelProbe> pumpPanel(
    WidgetTester tester, {
    required String text,
    Account? account,
    String? preferredCurrencyCode,
  }) async {
    final _PanelProbe probe = _PanelProbe();
    await pumpTestApp(
      tester,
      services,
      ImportTransactionsPanel(
        account: account ?? checking,
        inputText: text,
        preferredCurrencyCode: preferredCurrencyCode,
        onAccountChanged: probe.pickedAccounts.add,
        onTransactionsFound: (ValuesParser parser) => probe.parser = parser,
        data: Data(),
      ),
    );
    return probe;
  }

  /// Returns the selected value of the [index]th segmented button.
  int selectedSegment(WidgetTester tester, int index) =>
      tester.widget<MySegmentedControl>(find.byType(MySegmentedControl).at(index)).groupValue;

  testWidgets('typing in the free style box parses the new rows', (WidgetTester tester) async {
    final _PanelProbe probe = await pumpPanel(tester, text: '');
    expect(probe.parser!.lines, isEmpty);
    expect(find.text(AppL10n.tr(AppTranslationKeys.noTransactions)), findsOneWidget);

    await tester.tap(find.byKey(const Key('key_import_tab_free_style')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(of: find.byKey(const Key('key_input_value')), matching: find.byType(TextField)),
      '2024-06-03; Coffee; -4.50',
    );
    // The input box reports its text after a debounce delay.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(probe.amounts, <double>[-4.5]);
    expect(find.text('Coffee'), findsWidgets);
  });

  testWidgets('the Debit choice reverses the amounts', (WidgetTester tester) async {
    final _PanelProbe probe = await pumpPanel(tester, text: '2024-06-03; Coffee; 4.50');
    expect(probe.amounts, <double>[4.5]);

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.debit)));
    await tester.pumpAndSettle();

    expect(probe.amounts, <double>[-4.5]);
  });

  testWidgets('a date that no format reads is flagged', (WidgetTester tester) async {
    await pumpPanel(tester, text: '2024-99-99; Coffee; 4.50');

    expect(find.text(AppL10n.tr(AppTranslationKeys.badDateFormat)), findsOneWidget);
    expect(find.byType(MyDropdown<String>), findsNothing);
  });

  testWidgets('picking another date format parses the dates again', (WidgetTester tester) async {
    final _PanelProbe probe = await pumpPanel(tester, text: '01/02/2024; Coffee; 4.50');
    expect(probe.dates, <DateTime>[DateTime(2024, 1, 2)]);

    await tester.tap(find.byType(MyDropdown<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('dd/MM/yyyy').last);
    await tester.pumpAndSettle();

    expect(probe.dates, <DateTime>[DateTime(2024, 2, 1)]);
  });

  testWidgets('picking another account reports it and parses with its currency', (WidgetTester tester) async {
    final Account euro = createTestAccount('Euro')..fieldCurrency.value = 'EUR';
    final _PanelProbe probe = await pumpPanel(tester, text: '2024-06-03; Coffee; 4.50');
    expect(find.byType(MySegmentedControl), findsNWidgets(2));

    await tester.enterText(
      find.descendant(of: find.byKey(Constants.keyAccountPicker), matching: find.byType(CupertinoTextField)),
      'Euro',
    );
    await tester.pumpAndSettle();

    expect(probe.pickedAccounts, <Account>[euro]);
    // A non USD account offers both the account currency and USD amount formats (next to the input mode switch).
    expect(find.byType(MySegmentedControl), findsNWidgets(3));
  });

  group('amount format', () {
    /// Pumps the panel for a EUR account with [text] and [preferredCurrencyCode].
    Future<_PanelProbe> pumpEuro(WidgetTester tester, String text, {String? preferredCurrencyCode}) {
      final Account euro = createTestAccount('Euro')..fieldCurrency.value = 'EUR';
      return pumpPanel(tester, text: text, account: euro, preferredCurrencyCode: preferredCurrencyCode);
    }

    testWidgets('a euro sign selects the account currency', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Café; €4,50', preferredCurrencyCode: 'USD');
      expect(selectedSegment(tester, 2), 0);
    });

    testWidgets('a dollar sign selects USD', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Coffee; \$4.50', preferredCurrencyCode: 'EUR');
      expect(selectedSegment(tester, 2), 1);
    });

    testWidgets('European digit grouping selects the account currency', (WidgetTester tester) async {
      final _PanelProbe probe = await pumpEuro(tester, '2024-06-03; Rent; 1234,56', preferredCurrencyCode: 'USD');
      expect(selectedSegment(tester, 2), 0);
      expect(probe.amounts, <double>[1234.56]);
    });

    testWidgets('European thousands dot selects the account currency', (WidgetTester tester) async {
      final _PanelProbe probe = await pumpEuro(tester, '2024-06-03; Rent; 1.234,56', preferredCurrencyCode: 'USD');
      expect(selectedSegment(tester, 2), 0);
      expect(probe.amounts, <double>[1234.56]);
    });

    testWidgets('an ungrouped decimal point selects USD', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Rent; 1234.56', preferredCurrencyCode: 'EUR');
      expect(selectedSegment(tester, 2), 1);
    });

    testWidgets('US digit grouping selects USD', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Rent; 1,234.56');
      expect(selectedSegment(tester, 2), 1);
    });

    testWidgets('without a detectable format the preferred currency is used', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Rent; 12', preferredCurrencyCode: ' usd ');
      expect(selectedSegment(tester, 2), 1);
    });

    testWidgets('a blank preferred currency keeps the account currency', (WidgetTester tester) async {
      await pumpEuro(tester, '2024-06-03; Rent; 12', preferredCurrencyCode: '  ');
      expect(selectedSegment(tester, 2), 0);
    });

    testWidgets('choosing USD sticks even when the text says otherwise', (WidgetTester tester) async {
      final _PanelProbe probe = await pumpEuro(tester, '2024-06-03; Rent; 1234,56');
      expect(selectedSegment(tester, 2), 0);
      expect(probe.parser!.lines.single.amount.currency, 'EUR');

      await tester.tap(find.text('USD'));
      await tester.pumpAndSettle();
      expect(selectedSegment(tester, 2), 1);
      expect(probe.parser!.lines.single.amount.currency, 'USD');

      await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.debit)));
      await tester.pumpAndSettle();
      expect(selectedSegment(tester, 2), 1);
    });
  });
}
