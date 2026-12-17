// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/data/models/account_types_enum.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/domain/account_entity.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/cashflow/cashflow_view.dart';
import 'package:money/views/panels/charts/net_worth_distribution_panel.dart';
import 'package:money/widgets/pickers/number_picker_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';
import 'package:money/widgets/timeline/years_range_selector.dart';

import '../helpers/test_fixtures_helper.dart';

/// A test host widget for dummy hosting app.
class DummyHostingApp extends StatefulWidget {
  const DummyHostingApp({super.key});

  @override
  DummyHostingAppState createState() => DummyHostingAppState();
}

/// State used by dummy hosting app in tests.
class DummyHostingAppState extends State<DummyHostingApp> {
  final PreferenceController preferenceController = PreferenceController();
  final ThemeController themeController = ThemeController();

  @override
  void initState() {
    super.initState();
    PreferenceController.instance = preferenceController;
    ThemeController.instance = themeController;
  }

  @override
  void dispose() {
    PreferenceController.instance = null;
    ThemeController.instance = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Data().recalculateBalances();
    return const MaterialApp(
      home: SizedBox(
        height: 600,
        width: 800,
        child: Column(children: <Widget>[Expanded(child: ViewCashFlow())]),
      ),
    );
  }
}

void main() {
  testWidgets('Cash Flow widget', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DummyHostingApp());
    expect(find.text('Cash flow', skipOffstage: false), findsOneWidget);
  });

  group('Distribution view', () {
    late AppServices services;

    setUp(() {
      resetTestData();
      services = createTestServices();
      final Account checking = createTestAccount()..fieldType.value = AccountType.checking;
      checking.fieldOpeningBalance.value.setAmount(1000);
      createTestTransaction(checking, 'Grocer');
      Data().recalculateBalances();
    });

    tearDown(() => disposeTestServices(services));

    /// Pumps the Cash flow view [width] wide, picks its Distribution view, and checks it replaced the year slider
    /// with the panel; with [severalCurrencies], also with the selector grouping by currency, else without it.
    Future<void> pickDistribution(WidgetTester tester, double width, {required bool severalCurrencies}) async {
      if (severalCurrencies) {
        for (final String currency in <String>['USD', 'EUR']) {
          final Account bank = createTestAccount('Bank $currency')
            ..fieldType.value = AccountType.savings
            ..fieldCurrency.value = currency
            ..isOpen = true;
          bank.fieldOpeningBalance.value.setAmount(500);
        }
        Data().recalculateBalances();
      }
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: const ViewCashFlow()),
        ),
      );
      expect(find.byType(YearRangeSlider), findsOneWidget);
      expect(find.byType(NetWorthDistributionPanel), findsNothing);

      await tester.tap(find.text('Distribution'));
      await tester.pumpAndSettle();

      expect(services.preferenceController.cashflowViewAs, CashflowViewAs.distribution);
      expect(find.byType(YearRangeSlider), findsNothing);
      expect(
        tester.widget<NetWorthDistributionPanel>(find.byType(NetWorthDistributionPanel)).groupBy,
        DistributionGroupBy.type,
      );
      expect(tester.takeException(), isNull);
      if (!severalCurrencies) {
        expect(find.text('Currency'), findsNothing);
        return;
      }

      await tester.tap(find.text('Currency'));
      await tester.pumpAndSettle();

      expect(services.preferenceController.distributionGroupBy, DistributionGroupBy.currency);
      expect(
        tester.widget<NetWorthDistributionPanel>(find.byType(NetWorthDistributionPanel)).groupBy,
        DistributionGroupBy.currency,
      );
      expect(tester.takeException(), isNull);
    }

    testWidgets('is reached from the view selector, and groups by currency, on a wide screen', (
      WidgetTester tester,
    ) async {
      await pickDistribution(tester, testWindowSize.width, severalCurrencies: true);
    });

    testWidgets('is reached from the view selector, without a grouping for one currency, on a narrow screen', (
      WidgetTester tester,
    ) async {
      await pickDistribution(tester, 360, severalCurrencies: false);
    });

    testWidgets('groups by currency on a narrow screen', (WidgetTester tester) async {
      await pickDistribution(tester, 360, severalCurrencies: true);
    });
  });

  group('Net worth view', () {
    late AppServices services;

    setUp(() {
      resetTestData();
      services = createTestServices();
      createTestTransaction(createTestAccount(), 'Grocer');
      Data().recalculateBalances();
    });

    tearDown(() => disposeTestServices(services));

    /// Pumps the Cash flow view [width] wide, picks its Net worth view, and checks its event tolerance picker fits the
    /// header row.
    Future<void> pickNetWorth(WidgetTester tester, double width) async {
      await pumpTestApp(
        tester,
        services,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: const ViewCashFlow()),
        ),
      );
      await tester.tap(find.text('Net worth'));
      await tester.pumpAndSettle();

      expect(services.preferenceController.cashflowViewAs, CashflowViewAs.netWorthOverTime);
      expect(find.byType(NumberPicker), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    testWidgets('shows the event tolerance picker in the header row on a wide screen', (WidgetTester tester) async {
      await pickNetWorth(tester, testWindowSize.width);
    });

    testWidgets('shows the event tolerance picker in the header row on a narrow screen', (WidgetTester tester) async {
      await pickNetWorth(tester, 360);
    });
  });
}
