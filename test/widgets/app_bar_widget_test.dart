import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/shell/app_bar_widget.dart';
import 'package:money/widgets/components/wizard_choice_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('the Add button opens the Add transactions choices, importing a file first', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(tester, services, const Scaffold(appBar: MyAppBar(), body: SizedBox()));

    await tester.tap(find.byKey(Constants.keyAppBarAddButton));
    await tester.pumpAndSettle();

    expect(find.text(AppL10n.tr(AppTranslationKeys.importTransactions)), findsOneWidget);
    final Iterable<WizardChoice> choices = tester.widgetList<WizardChoice>(find.byType(WizardChoice));
    expect(choices.first.title, AppL10n.tr(AppTranslationKeys.importFromQfxQifXlsxCsvFile));
  });
}
