import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/widgets/pickers/picker_panel.dart';

/// Pumps a large-screen app whose button opens a popup selection of [items],
/// recording each pick in [picked]; returns once the button is on screen.
Future<void> _pumpLauncher(
  WidgetTester tester,
  List<String> items,
  List<String> picked,
  void Function(Future<void> closed) onOpened,
) async {
  tester.view.physicalSize = const Size(1100, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (BuildContext context) => TextButton(
          onPressed: () => onOpened(
            showPopupSelection(
              context: context,
              title: 'Pick',
              items: items,
              selectedItem: '',
              showLetterPicker: false,
              onSelected: picked.add,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('completes after a pick, with the pick already reported', (WidgetTester tester) async {
    final List<String> picked = <String>[];
    late Future<void> closed;
    await _pumpLauncher(tester, <String>['Alpha', 'Beta'], picked, (Future<void> f) => closed = f);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();

    await closed;
    expect(picked, <String>['Beta']);
  });

  testWidgets('completes when closed without a pick', (WidgetTester tester) async {
    final List<String> picked = <String>[];
    bool isClosed = false;
    await _pumpLauncher(
      tester,
      <String>['Alpha', 'Beta'],
      picked,
      (Future<void> f) => f.then((void _) => isClosed = true),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Constants.keyButtonCancel));
    await tester.pumpAndSettle();

    expect(isClosed, isTrue);
    expect(picked, isEmpty);
  });
}
