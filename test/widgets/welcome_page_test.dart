import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/main.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/views/screens/welcome_screen.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  setUp(resetTestData);

  /// Pumps the whole app at [size], with no recent file, and lets it settle on the welcome page.
  Future<void> pumpWelcomePage(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();
    addTearDown(() async {
      // let the startup timers finish once the app is gone
      SnackBarService.clearQueue();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 1));
    });
    expect(find.byType(WelcomePage), findsOneWidget);
  }

  for (final (String name, Size size) layout in <(String, Size)>[
    ('wide', const Size(1200, 900)),
    ('narrow', const Size(360, 740)),
  ]) {
    testWidgets('${layout.$1}: the welcome page shows a spinner instead of its actions while a file loads', (
      WidgetTester tester,
    ) async {
      await pumpWelcomePage(tester, layout.$2);
      final Finder openFile = find.text(AppL10n.tr(AppTranslationKeys.openFile));
      expect(openFile, findsOneWidget);
      expect(find.byType(WorkingIndicator), findsNothing);

      DataFileController.to.isLoading.value = true;
      await tester.pump();

      expect(find.byType(WorkingIndicator), findsOneWidget);
      expect(openFile, findsNothing);
      expect(tester.takeException(), isNull);

      DataFileController.to.isLoading.value = false;
      await tester.pump();

      expect(openFile, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
