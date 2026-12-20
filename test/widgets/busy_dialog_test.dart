import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dialogs/busy_dialog.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/working_indicator_widget.dart';

import '../helpers/test_fixtures_helper.dart';

void main() {
  testWidgets('shows the spinner and message while the work runs, then closes', (WidgetTester tester) async {
    final Completer<int> work = Completer<int>();
    late Future<int> result;
    await pumpDialogOpener(tester, (BuildContext context) {
      result = runWithBusyDialog(context, 'Working', () => work.future);
    }, settle: false);

    expect(find.byType(WorkingIndicator), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);
    // The message is the alert's own title, styled as every alert's, under the spinner
    final MyAlertDialog alert = tester.widget<MyAlertDialog>(find.byType(MyAlertDialog));
    expect(alert.title, 'Working');
    expect(alert.header, isA<WorkingIndicator>());

    work.complete(7);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(find.byType(WorkingIndicator), findsNothing);
  });

  testWidgets('closes the spinner and rethrows when the work fails', (WidgetTester tester) async {
    final Completer<int> work = Completer<int>();
    late Future<int> result;
    await pumpDialogOpener(tester, (BuildContext context) {
      result = runWithBusyDialog(context, 'Working', () => work.future);
    }, settle: false);

    work.completeError(StateError('bank down'));
    await expectLater(result, throwsStateError);
    await tester.pumpAndSettle();
    expect(find.byType(WorkingIndicator), findsNothing);
  });

  for (final Size size in <Size>[const Size(1200, 900), const Size(390, 844)]) {
    testWidgets('fits its content, not the window, at ${size.width.toInt()} wide', (WidgetTester tester) async {
      final Completer<void> work = Completer<void>();
      await pumpDialogOpener(
        tester,
        (BuildContext context) {
          unawaited(runWithBusyDialog<void>(context, 'Reading', () => work.future, detail: 'june.pdf'));
        },
        size: size,
        settle: false,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Reading'), findsOneWidget);
      expect(find.text('june.pdf'), findsOneWidget);
      // A spinner and two lines of text: far shorter than the window.
      expect(tester.getSize(find.byType(LiquidGlass)).height, lessThan(size.height / 2));

      work.complete();
      await tester.pumpAndSettle();
    });
  }
}
