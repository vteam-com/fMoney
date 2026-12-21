import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/shared/presentation/helpers/mru_dropdown_widget.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';

import '../helpers/test_fixtures_helper.dart';

/// A file deep in folders, as a synced drive keeps it.
const String _filePath = '/Users/me/Library/CloudStorage/Drive/Finances/2027/Budget-2027.MyMoney.mmdb';

/// Another recent file, in another folder.
const String _otherFilePath = '/Users/me/Library/CloudStorage/Drive/Finances/2026/Budget-2026.MyMoney.mmcsv';

/// Width of a title bar with room to spare.
const double _wideWidth = 800;

/// Width of a cramped title slot, narrower than the file name.
const double _narrowWidth = 120;

/// Pumps the file title in a slot [width] wide, the file at [_filePath] saved two days ago.
Future<void> _pumpTitle(WidgetTester tester, AppServices services, double width, {bool twoLines = true}) async {
  DataFileController.to.currentLoadedFileName.value = _filePath;
  DataFileController.to.currentLoadedFileDateTime.value = DateTime.now().subtract(const Duration(days: 2));
  await pumpTestApp(
    tester,
    services,
    Center(
      child: SizedBox(
        width: width,
        child: MruDropdown(twoLines: twoLines),
      ),
    ),
  );
}

void main() {
  late AppServices services;

  setUp(() {
    resetTestData();
    services = createTestServices();
  });

  tearDown(() => disposeTestServices(services));

  testWidgets('shows the file name, not its path, over its folder and age', (WidgetTester tester) async {
    await _pumpTitle(tester, services, _wideWidth);

    expect(find.text('Budget-2027.MyMoney.mmdb'), findsOneWidget);
    expect(find.textContaining('/Users'), findsNothing);
    expect(find.text('2027  ·  2 days ago'), findsOneWidget);
    // The subtitle sits under the name
    expect(
      tester.getTopLeft(find.text('2027  ·  2 days ago')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Budget-2027.MyMoney.mmdb')).dy),
    );
    // The full path stays one hover away
    expect(find.byWidgetPredicate((Widget w) => w is Tooltip && (w.message ?? '').startsWith(_filePath)), findsOne);
  });

  testWidgets('on one line the subtitle follows the name', (WidgetTester tester) async {
    await _pumpTitle(tester, services, _wideWidth, twoLines: false);

    expect(
      tester.getCenter(find.text('2027  ·  2 days ago')).dy,
      moreOrLessEquals(tester.getCenter(find.text('Budget-2027.MyMoney.mmdb')).dy, epsilon: 2),
    );
  });

  testWidgets('a narrow slot cuts the name short without overflowing', (WidgetTester tester) async {
    await _pumpTitle(tester, services, _narrowWidth);
    expect(tester.takeException(), isNull);

    await _pumpTitle(tester, services, _narrowWidth, twoLines: false);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an untitled file shows its name alone', (WidgetTester tester) async {
    DataFileController.to.currentLoadedFileName.value = Constants.untitledFileName;
    DataFileController.to.currentLoadedFileDateTime.value = null;
    await pumpTestApp(tester, services, const Center(child: MruDropdown()));

    expect(find.text(Constants.untitledFileName), findsOneWidget);
    expect(find.textContaining('·'), findsNothing);
  });

  testWidgets('tapping the title opens the recent files by name under their folders, the open one checked', (
    WidgetTester tester,
  ) async {
    services.preferenceController.mru = <String>[_filePath, _otherFilePath];
    await _pumpTitle(tester, services, _wideWidth);

    await tester.tap(find.byKey(Constants.keyMruButton));
    await tester.pumpAndSettle();

    // Each file by name, under its folder's path
    final Finder openRow = find.widgetWithText(PopupMenuItem<String>, 'Budget-2027.MyMoney.mmdb');
    final Finder otherRow = find.widgetWithText(PopupMenuItem<String>, 'Budget-2026.MyMoney.mmcsv');
    final Finder openFolder = find.descendant(
      of: openRow,
      matching: find.text('/Users/me/Library/CloudStorage/Drive/Finances/2027'),
    );
    expect(openFolder, findsOneWidget);
    expect(
      find.descendant(of: otherRow, matching: find.text('/Users/me/Library/CloudStorage/Drive/Finances/2026')),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(openFolder).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.descendant(of: openRow, matching: find.text('Budget-2027.MyMoney.mmdb'))).dy,
      ),
    );
    expect(find.descendant(of: openRow, matching: find.byIcon(CupertinoIcons.checkmark)), findsOneWidget);
    expect(find.descendant(of: otherRow, matching: find.byIcon(CupertinoIcons.checkmark)), findsNothing);

    // Picking the open file keeps it open
    await tester.tap(openRow);
    await tester.pumpAndSettle();
    expect(DataFileController.to.currentLoadedFileName.value, _filePath);
  });

  testWidgets('picking another recent file loads it in place of the open one', (WidgetTester tester) async {
    services.preferenceController.mru = <String>[_filePath, _otherFilePath];
    await _pumpTitle(tester, services, _wideWidth);

    await tester.tap(find.byKey(Constants.keyMruButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget-2026.MyMoney.mmcsv'));
    await tester.pumpAndSettle();

    // The file is gone, so the load fails, but it was tried: the open file was let go for it
    expect(DataFileController.to.currentLoadedFileName.value, isNot(_filePath));
  });
}
