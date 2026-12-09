import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/components/filter_input_widget.dart';

/// Pumps a [FilterInput] that auto-submits after [autoSubmitAfterSeconds] (-1: never) and records submissions.
Future<List<String>> _pumpFilter(WidgetTester tester, {required int autoSubmitAfterSeconds}) async {
  final List<String> submitted = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FilterInput(
          hintText: 'Filter',
          initialValue: 'start',
          autoSubmitAfterSeconds: autoSubmitAfterSeconds,
          onChanged: submitted.add,
        ),
      ),
    ),
  );
  return submitted;
}

void main() {
  testWidgets('shows the initial value with a search icon', (WidgetTester tester) async {
    await _pumpFilter(tester, autoSubmitAfterSeconds: -1);

    expect(find.text('start'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.search), findsOneWidget);
  });

  testWidgets('typing submits only the last text, once the pause is over', (WidgetTester tester) async {
    final List<String> submitted = await _pumpFilter(tester, autoSubmitAfterSeconds: 1);

    await tester.enterText(find.byType(CupertinoTextField), 'ab');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(CupertinoTextField), 'abc');
    await tester.pump(const Duration(milliseconds: 500));
    expect(submitted, isEmpty);

    await tester.pump(const Duration(milliseconds: 600));
    expect(submitted, <String>['abc']);
  });

  testWidgets('without auto submit, only pressing enter submits', (WidgetTester tester) async {
    final List<String> submitted = await _pumpFilter(tester, autoSubmitAfterSeconds: -1);

    await tester.enterText(find.byType(CupertinoTextField), 'abc');
    await tester.pump(const Duration(seconds: 5));
    expect(submitted, isEmpty);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(submitted, <String>['abc']);
  });
}
