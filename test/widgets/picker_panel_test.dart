import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pickers/picker_panel.dart';

import '../helpers/test_fixtures_helper.dart';

/// Opens, in a large-screen app, a popup selection of [items], recording each pick in [picked] and handing
/// the future that completes when it closes to [onOpened].
Future<void> _openPicker(
  WidgetTester tester,
  List<String> items,
  List<String> picked,
  void Function(Future<void> closed) onOpened,
) => pumpDialogOpener(
  tester,
  (BuildContext context) => onOpened(
    showPopupSelection(
      context: context,
      title: 'Pick',
      items: items,
      selectedItem: '',
      showLetterPicker: false,
      onSelected: picked.add,
    ),
  ),
  size: const Size(1100, 800),
);

void main() {
  testWidgets('completes after a pick, with the pick already reported', (WidgetTester tester) async {
    final List<String> picked = <String>[];
    late Future<void> closed;
    await _openPicker(tester, <String>['Alpha', 'Beta'], picked, (Future<void> f) => closed = f);

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();

    await closed;
    expect(picked, <String>['Beta']);
  });

  testWidgets('completes when closed without a pick', (WidgetTester tester) async {
    final List<String> picked = <String>[];
    bool isClosed = false;
    await _openPicker(
      tester,
      <String>['Alpha', 'Beta'],
      picked,
      (Future<void> f) => f.then((void _) => isClosed = true),
    );

    await tester.tap(find.byKey(Constants.keyButtonCancel));
    await tester.pumpAndSettle();

    expect(isClosed, isTrue);
    expect(picked, isEmpty);
  });
}
