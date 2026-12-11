import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/shared/domain/data_facade.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/aliases/aliases_view.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/list/adaptive_columns_or_rows_list_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

import '../helpers/test_fixtures_helper.dart';

/// The side panel height the user picked, taller than a short window leaves room for.
const int _pickedPanelHeight = 400;

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
    createTestAlias('ATT.*', Data().payees.getOrCreate('AT&T'));
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('a short window keeps room for the list and the side panel height the user picked', (
    WidgetTester tester,
  ) async {
    PreferenceController.to
      ..isSidePanelExpanded = true
      ..sidePanelHeight = _pickedPanelHeight;
    await pumpTestApp(tester, services, const ViewAliases());

    tester.view.physicalSize = const Size(1100, 420);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SidePanel)).height, lessThan(_pickedPanelHeight));
    expect(tester.getSize(find.byType(AdaptiveListColumnsOrRows)).height, greaterThan(0));
    expect(PreferenceController.to.sidePanelHeight, _pickedPanelHeight);

    tester.view.physicalSize = testWindowSize;
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(SidePanel)).height, _pickedPanelHeight);
  });
}
