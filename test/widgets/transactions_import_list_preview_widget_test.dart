import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/imports/shared/transactions_import_list_preview_widget.dart';
import 'package:money/widgets/columns/value_quality.dart';

import '../helpers/test_fixtures_helper.dart';

/// Builds a preview row for [date], [description] and [amount].
ValuesQuality _row(String date, String description, String amount) => ValuesQuality(
  date: ValueQuality(date, dateFormat: 'yyyy-MM-dd'),
  description: ValueQuality(description),
  amount: ValueQuality(amount, currency: 'USD'),
);

/// Returns the vertical position of the text [text] on screen.
double _top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  /// Pumps the preview of [values] for a new account.
  Future<void> pumpPreview(WidgetTester tester, List<ValuesQuality> values) async {
    await pumpTestApp(tester, services, ImportTransactionsListPreview(accountId: 0, values: values));
  }

  testWidgets('tapping the Amount header sorts the rows by amount, again reverses them', (WidgetTester tester) async {
    await pumpPreview(tester, <ValuesQuality>[
      _row('2024-06-01', 'Big', '300.00'),
      _row('2024-06-02', 'Small', '10.00'),
      _row('2024-06-03', 'Middle', '50.00'),
    ]);

    // Sorted by date at first.
    expect(_top(tester, 'Big'), lessThan(_top(tester, 'Small')));

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.amount)));
    await tester.pumpAndSettle();
    expect(_top(tester, 'Small'), lessThan(_top(tester, 'Middle')));
    expect(_top(tester, 'Middle'), lessThan(_top(tester, 'Big')));

    await tester.tap(find.text(AppL10n.tr(AppTranslationKeys.amount)));
    await tester.pumpAndSettle();
    expect(_top(tester, 'Big'), lessThan(_top(tester, 'Middle')));
    expect(_top(tester, 'Middle'), lessThan(_top(tester, 'Small')));
  });

  testWidgets('the copy button puts the rows, in their original order, on the clipboard', (
    WidgetTester tester,
  ) async {
    final List<String> copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await pumpPreview(tester, <ValuesQuality>[
      _row('2024-06-02', 'Second', '2.00'),
      _row('2024-06-01', 'First', '1.00'),
    ]);

    await tester.tap(find.byTooltip(AppL10n.tr(AppTranslationKeys.copyListToClipboard)));
    await tester.pumpAndSettle();

    expect(copied, <String>['2024-06-02; Second; 2.00\n2024-06-01; First; 1.00']);
    expect(find.text(AppL10n.tr(AppTranslationKeys.copiedToClipboard)), findsOneWidget);
    await dismissSnackBars(tester);
  });

  testWidgets('shows a warning when there is nothing to preview', (WidgetTester tester) async {
    await pumpPreview(tester, <ValuesQuality>[]);

    expect(find.text(AppL10n.tr(AppTranslationKeys.noTransactions)), findsOneWidget);
  });
}
