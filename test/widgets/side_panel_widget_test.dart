import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/panels/layout/side_panel_support_model.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/components/my_segmented_control_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// Width of a phone in portrait.
const double _narrowWidth = 360;

/// Width of a desktop window.
const double _wideWidth = 1100;

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  for (final double width in <double>[_narrowWidth, _wideWidth]) {
    testWidgets('the info panel is not glass, so its segment group wears Liquid Glass at width $width', (
      WidgetTester tester,
    ) async {
      await pumpTestApp(
        tester,
        services,
        SidePanel(
          isExpanded: true,
          onExpanded: (bool _) {},
          selectedItems: ValueNotifier<List<int>>(<int>[]),
          sidePanelSupport: SidePanelSupport(
            onDetails: ({required List<int> selectedIds}) => const SizedBox(),
            onChart: ({required List<int> selectedIds, required bool showAsNativeCurrency}) => const SizedBox(),
          ),
          getCurrencyChoices: (SidePanelSubViewEnum _, List<int> _) => <String>[],
          currencySelected: 0,
          currencySelectionChanged: (int _) {},
          getActionButtons: (bool _) => <Widget>[],
        ),
      );
      tester.view.physicalSize = Size(width, testWindowSize.height);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.ancestor(of: find.byType(MySegmentedControl).first, matching: find.byType(LiquidGlass)),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(MySegmentedControl), matching: find.byType(LiquidGlass)),
        findsWidgets,
      );
    });
  }
}
