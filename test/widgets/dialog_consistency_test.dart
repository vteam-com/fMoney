import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/dialogs/busy_dialog.dart';
import 'package:money/widgets/dialogs/dialog_widget.dart';
import 'package:money/widgets/pickers/number_picker_widget.dart';
import 'package:money/widgets/pure/my_dropdown_widget.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// Pumps the app's dark theme in a window [width] wide, with a button that runs [open] when tapped; [settle] is
/// false for a dialog that animates forever (a spinner).
Future<void> _pumpOpener(
  WidgetTester tester,
  void Function(BuildContext) open, {
  double width = 1100,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeController().themeDataDark,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(onPressed: () => open(context), child: const Text('Open')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Opens the app's standard dialog holding [child].
void _openDialog(BuildContext context, {Widget child = const Text('Body')}) {
  unawaited(adaptiveScreenSizeDialog(context: context, title: 'Title', child: child));
}

/// Presses and releases Escape, then lets the dialog animate away.
Future<void> _pressEscape(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Escape closes the dialog, as its Close button does', (WidgetTester tester) async {
    await _pumpOpener(tester, _openDialog);
    expect(find.byType(MyAlertDialog), findsOneWidget);

    await _pressEscape(tester);

    expect(find.byType(MyAlertDialog), findsNothing);
  });

  testWidgets('Escape closes the dialog while one of its text fields has focus', (WidgetTester tester) async {
    await _pumpOpener(tester, (BuildContext context) => _openDialog(context, child: const TextField(autofocus: true)));
    expect(tester.testTextInput.isVisible, isTrue);

    await _pressEscape(tester);

    expect(find.byType(MyAlertDialog), findsNothing);
  });

  testWidgets('Escape closes the full-screen dialog of a small window', (WidgetTester tester) async {
    await _pumpOpener(tester, _openDialog, width: 400);
    expect(find.text('Body'), findsOneWidget);

    await _pressEscape(tester);

    expect(find.text('Body'), findsNothing);
  });

  testWidgets('Escape leaves a dialog that must stay open, such as the busy spinner', (WidgetTester tester) async {
    final Completer<void> work = Completer<void>();
    await _pumpOpener(
      tester,
      (BuildContext context) => unawaited(runWithBusyDialog<void>(context, 'Working', () => work.future)),
      settle: false,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Working'), findsOneWidget);

    // Finishing the work closes it: one frame for the pop, one for its exit animation.
    work.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Working'), findsNothing);
  });

  testWidgets('the dialog is drawn with the theme border, so it stands out in dark mode', (WidgetTester tester) async {
    await _pumpOpener(tester, _openDialog);

    final BuildContext context = tester.element(find.byType(MyAlertDialog));
    final Material surface = tester.widget<Material>(
      find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first,
    );
    expect(
      (surface.shape! as OutlinedBorder).side,
      BorderSide(color: Theme.of(context).colorScheme.primary, width: floatingSurfaceBorderWidth),
    );
  });

  testWidgets('the dropdown shows its choice, opens the bordered menu, and picks', (WidgetTester tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeController().themeDataDark,
        home: Scaffold(
          body: MyDropdown<String>(
            label: 'Fruit',
            value: 'a',
            items: const <String, String>{'a': 'Apple', 'b': 'Banana'},
            onChanged: (String value) => picked = value,
          ),
        ),
      ),
    );
    expect(find.text('Apple'), findsOneWidget);

    await tester.tap(find.byType(MyDropdown<String>));
    await tester.pumpAndSettle();
    final BuildContext context = tester.element(find.byType(MyDropdown<String>));
    expect(
      (Theme.of(context).popupMenuTheme.shape! as OutlinedBorder).side.color,
      Theme.of(context).colorScheme.primary,
    );
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Banana'));
    await tester.pumpAndSettle();
    expect(picked, 'b');

    await tester.tap(find.byType(MyDropdown<String>));
    await tester.pumpAndSettle();
    await _pressEscape(tester);
    expect(find.byType(PopupMenuItem<String>), findsNothing);
  });

  testWidgets('the dropdown lays out wherever it is placed: fitted, filling, or sized by its content', (
    WidgetTester tester,
  ) async {
    MyDropdown<int> dropdown({bool expand = false}) =>
        MyDropdown<int>(value: 1, items: const <int, String>{1: 'One'}, onChanged: (int _) {}, expand: expand);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // As in the Cash Flow view: a NumberPicker (IntrinsicWidth around its dropdown) in a Wrap.
              Wrap(
                children: <Widget>[
                  NumberPicker(title: 'Years', minValue: 1, maxValue: 5, selectedNumber: 2, onChanged: (int _) {}),
                ],
              ),
              Row(children: <Widget>[const Text('Unbounded'), dropdown()]),
              IntrinsicWidth(child: dropdown()),
              dropdown(expand: true),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(MyDropdown<int>), findsNWidgets(4));
    final double screenWidth = tester.getSize(find.byType(Scaffold)).width;
    expect(tester.getSize(find.byType(MyDropdown<int>).last).width, screenWidth);
    expect(tester.getSize(find.byType(MyDropdown<int>).at(2)).width, lessThan(screenWidth));
  });
}
