import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dialogs/busy_dialog.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

/// Pumps an app whose button calls [onPressed] with its context.
Future<void> _pumpLauncher(WidgetTester tester, void Function(BuildContext context) onPressed) => tester.pumpWidget(
  MaterialApp(
    home: Builder(
      builder: (BuildContext context) => TextButton(onPressed: () => onPressed(context), child: const Text('start')),
    ),
  ),
);

void main() {
  testWidgets('shows the spinner and message while the work runs, then closes', (WidgetTester tester) async {
    final Completer<int> work = Completer<int>();
    late Future<int> result;
    await _pumpLauncher(tester, (BuildContext context) {
      result = runWithBusyDialog(context, 'Working', () => work.future);
    });

    await tester.tap(find.text('start'));
    await tester.pump();
    expect(find.byType(WorkingIndicator), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);

    work.complete(7);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(find.byType(WorkingIndicator), findsNothing);
  });

  testWidgets('closes the spinner and rethrows when the work fails', (WidgetTester tester) async {
    final Completer<int> work = Completer<int>();
    late Future<int> result;
    await _pumpLauncher(tester, (BuildContext context) {
      result = runWithBusyDialog(context, 'Working', () => work.future);
    });

    await tester.tap(find.text('start'));
    await tester.pump();
    work.completeError(StateError('bank down'));
    await expectLater(result, throwsStateError);
    await tester.pumpAndSettle();
    expect(find.byType(WorkingIndicator), findsNothing);
  });
}
