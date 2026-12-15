import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/views/panels/layout/side_panel_widget.dart';
import 'package:money/widgets/list/list_item.dart';
import 'package:money/widgets/state/theme_controller.dart';

const int _zeroIndex = 0;
const double _zeroDouble = 0.0;
const int _defaultPumpMs = 300;
const int _defaultMyPumpMs = 100;
const int _minFinds = 1;
const double _scrollDeltaY = -100.0;

/// Records each tap that lands on the modal barrier of a dialog that taps outside cannot dismiss.
///
/// Flutter answers such a tap with [SystemSoundType.alert] (the macOS beep) rather than an error, so this
/// intercepts that sound request, keeps the test's own frames of its call stack (which name the line that
/// tapped), and forwards every other platform message unchanged. Returns one entry per stray tap.
List<String> recordModalBarrierTaps(WidgetTester tester) {
  final List<String> taps = <String>[];
  final TestDefaultBinaryMessenger messenger = tester.binding.defaultBinaryMessenger;
  const MethodChannel channel = SystemChannels.platform;
  messenger.setMockMessageHandler(channel.name, (ByteData? message) {
    final MethodCall call = channel.codec.decodeMethodCall(message);
    if (call.method == 'SystemSound.play' && call.arguments == SystemSoundType.alert.toString()) {
      taps.add(
        StackTrace.current
            .toString()
            .split('\n')
            .where((String frame) => frame.contains('integration_test/') && !frame.contains('recordModalBarrierTaps'))
            .join('\n'),
      );
      return Future<ByteData?>.value(channel.codec.encodeSuccessEnvelope(null));
    }
    return messenger.delegate.send(channel.name, message);
  });
  addTearDown(() => messenger.setMockMessageHandler(channel.name, null));
  return taps;
}

/// Keeps the app drawing frames while its window is covered, minimized or on another Space.
///
/// macOS reports such a window as [AppLifecycleState.hidden], which turns frames off, so every pump
/// waits until the window shows again: minutes, or forever. This puts the app back in
/// [AppLifecycleState.inactive] right away. Call it before starting the app.
void keepFramesWhileHidden(WidgetTester tester) {
  void enableFrames() {
    if (!tester.binding.framesEnabled) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }
  }

  enableFrames();
  // Deferred: changing the state from inside a state change notification would nest the two.
  final AppLifecycleListener listener = AppLifecycleListener(onHide: () => Timer.run(enableFrames));
  addTearDown(listener.dispose);
}

Future<void> tapOnText(
  WidgetTester tester,
  String textToFind, {
  bool lastOneFound = false,
}) async {
  Finder firstMatchingElement = find.text(textToFind);
  expect(
    firstMatchingElement,
    findsAny,
    reason: 'tapOnText "$textToFind"',
  );

  if (lastOneFound) {
    firstMatchingElement = firstMatchingElement.last;
  } else {
    firstMatchingElement = firstMatchingElement.at(_zeroIndex);
  }

  expect(firstMatchingElement, findsOneWidget);
  await tester.tap(firstMatchingElement, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Finder findByKeyString(String keyString) {
  final Finder firstMatchingElement = find.byKey(Key(keyString)).at(_zeroIndex);
  expect(firstMatchingElement, findsOneWidget);
  return firstMatchingElement;
}

Future<void> tapOnKeyString(
  WidgetTester tester,
  String keyString,
) async {
  final Finder firstMatchingElement = findByKeyString(keyString);
  await tester.tap(firstMatchingElement, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> tapOnKey(WidgetTester tester, Key key) async {
  final Finder firstMatchingElement = find.byKey(key).at(_zeroIndex);
  expect(firstMatchingElement, findsOneWidget, reason: key.toString());
  await tester.tap(firstMatchingElement, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> tapOnWidgetType(WidgetTester tester, Type type) async {
  final Finder firstMatchingElement = find.byElementType(type).at(_zeroIndex);
  expect(firstMatchingElement, findsOneWidget);
  await tester.tap(firstMatchingElement, warnIfMissed: false);
  await tester.myPump();
}

Future<void> tapOnTextFromParentType(
  WidgetTester tester,
  Type type,
  String textToFind,
) async {
  Finder firstMatchingElement = find.descendant(
    of: find.byType(type),
    matching: find.text(textToFind),
  );
  expect(
    firstMatchingElement,
    findsAny,
    reason: 'tapOnTextFromParentType "$textToFind"',
  );

  firstMatchingElement = firstMatchingElement.at(_zeroIndex);

  expect(firstMatchingElement, findsOneWidget);
  // await tester.tap(firstMatchingElement, warnIfMissed: false);
  await tester.tapAt(
    tester.getTopLeft(firstMatchingElement, warnIfMissed: false),
  );
  await tester.myPump();
}

Future<Finder> tapOnFirstRowOfListView(WidgetTester tester) async {
  return await tapOnFirstRowOfListViewFirstOrLast(tester, true);
}

Future<Finder> tapOnFirstRowOfListViewFirstOrLast(
  WidgetTester tester,
  bool first,
) async {
  Finder firstMatchingElement = find.descendant(
    of: find.byType(ListView),
    matching: find.byType(Row),
  );
  expect(firstMatchingElement, findsAny);

  firstMatchingElement = first ? firstMatchingElement.first : firstMatchingElement.last;

  expect(firstMatchingElement, findsOneWidget);
  // for row we tap on the top left side to avoid any active widget in the row like "Split", "Accept suggestion"
  await tester.tapAt(
    tester.getTopLeft(firstMatchingElement, warnIfMissed: false),
  );
  await tester.myPump();
  return firstMatchingElement;
}

/// Finds the list whose rows a test selects by text: an open dialog's list when there is one
/// (dialogs sit last in the tree), else the view's main list; never the side panel's list,
/// which also shows rows once an item is selected.
Finder _listToScrollFinder() => find
    .byElementPredicate(
      (Element element) => element.widget is ListView && element.findAncestorWidgetOfExactType<SidePanel>() == null,
    )
    .last;

Future<Finder> selectListViewItemByText(
  WidgetTester tester,
  String text,
) async {
  final Finder itemFinder = find.text(text);

  await tester.dragUntilVisible(
    itemFinder, // What you're looking for
    _listToScrollFinder(), // the main list, or the open dialog's list
    const Offset(_zeroDouble, _scrollDeltaY), // Scroll down by 100 pixels
  );

  Finder firstMatchingElement = find.descendant(
    of: find.byType(ListView),
    matching: find.text(text),
  );
  expect(firstMatchingElement, findsAny);

  firstMatchingElement = firstMatchingElement.at(_zeroIndex);

  expect(firstMatchingElement, findsOneWidget);
  // for row we tap on the top left side to avoid any active widget in the row like "Split", "Accept suggestion"
  await tester.tapAt(
    tester.getTopLeft(firstMatchingElement, warnIfMissed: false),
  );
  await tester.myPump();
  return firstMatchingElement;
}

Future<void> tapBackButton(WidgetTester tester) async {
  Finder firstMatchingElement = find.byTooltip('Back');
  if (firstMatchingElement.evaluate().isEmpty) {
    firstMatchingElement = find.byType(BackButton);
  }
  if (firstMatchingElement.evaluate().isEmpty) {
    firstMatchingElement = find.text('Close');
  }
  if (firstMatchingElement.evaluate().isEmpty) {
    firstMatchingElement = find.text('Cancel');
  }
  if (firstMatchingElement.evaluate().isEmpty) {
    final NavigatorState? navigator = AppRouter.navigator;
    if (navigator != null && navigator.canPop()) {
      await navigator.maybePop();
      await tester.myPump();
      return;
    }
  }
  expect(
    firstMatchingElement,
    findsAtLeast(_minFinds),
    reason: 'No Back/Close/Cancel control found',
  );

  firstMatchingElement = firstMatchingElement.first;
  await tester.tap(firstMatchingElement);
  await tester.myPump();
}

Future<void> pump(WidgetTester tester, [int milliseconds = _defaultPumpMs]) async {
  await tester.pumpAndSettle(Duration(milliseconds: milliseconds));
}

extension WidgetTesterExtension on WidgetTester {
  Future<void> myPump([int milliseconds = _defaultMyPumpMs]) async {
    await pump(this, milliseconds);
  }
}

Future<void> switchToSmall(WidgetTester tester) async {
  ThemeController.to.setAppSizeToSmall();
  await tester.pumpAndSettle();
}

Future<void> switchToMedium(WidgetTester tester) async {
  ThemeController.to.setAppSizeToMedium();
  await tester.pumpAndSettle();
}

Future<void> switchToLarge(WidgetTester tester) async {
  ThemeController.to.setAppSizeToLarge();
  await tester.pumpAndSettle();
}

// Select first element of the Side-Panel-Transaction-List
Future<void> selectFirstItemOfSidePanelTransactionList(
  WidgetTester tester,
) async {
  final Finder element = await getFirstItemOfList(tester, SidePanel);
  await tester.tap(element, warnIfMissed: false);
  await tester.myPump();
}

// Long Press first element of the Side-Panel-Transaction-List
Future<void> longPressFirstItemOfSidePanelTransactionLIst(
  WidgetTester tester,
) async {
  await longPressFirstItemOfListView(tester, SidePanel);
}

// Long Press first element of the Side-Panel-Transaction-List
Future<void> longPressFirstItemOfListView(
  WidgetTester tester,
  Type typeParentListContainer,
) async {
  final Finder firstMatchingElement = await getFirstItemOfList(
    tester,
    typeParentListContainer,
  );
  expect(firstMatchingElement, findsAtLeast(_minFinds));
  await tester.longPress(firstMatchingElement, warnIfMissed: true);
}

Future<Finder> getFirstItemOfList(
  WidgetTester tester,
  Type typeParentListContainer,
) async {
  // Select first element of the Side-Panel-Transaction-List
  Finder firstMatchingElement = find.descendant(
    of: find.byType(typeParentListContainer),
    matching: find.byType(MyListItem),
  );
  expect(firstMatchingElement, findsAtLeast(_minFinds));

  firstMatchingElement = firstMatchingElement.at(_zeroIndex);

  expect(firstMatchingElement, findsOneWidget);
  return firstMatchingElement;
}

Future<void> inputText(WidgetTester tester, String textToEnter) async {
  // EditableText is inside every text field, Material or Cupertino.
  final Finder filterInput = find.byType(EditableText).at(_zeroIndex);
  await inputTextToElement(tester, filterInput, textToEnter);
}

Future<void> inputTextToElement(
  WidgetTester tester,
  Finder filterInput,
  String textToEnter,
) async {
  await tester.enterText(filterInput, textToEnter);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.myPump();
}

Future<void> inputTextToElementByKey(
  WidgetTester tester,
  Key keyToElement,
  String textToEnter,
) async {
  final Finder firstMatchingElement = find.byKey(keyToElement).at(_zeroIndex);
  await tester.enterText(firstMatchingElement, textToEnter);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.myPump();
}

Future<void> tapAllToggleButtons(
  WidgetTester tester,
  List<String> keys,
) async {
  for (final String key in keys) {
    await tapOnKeyString(tester, key);
  }
}

Future<void> inputTextToTextFieldWithThisLabel(
  WidgetTester tester,
  String labelToFind,
  String textToInput,
) async {
  final Finder textFieldFinder = findTextFieldByLabel(
    labelToFind,
  ).at(_zeroIndex);
  expect(
    textFieldFinder,
    findsOneWidget,
    reason: 'searching for label $labelToFind',
  );
  await inputTextToElement(tester, textFieldFinder, textToInput);
}

/// Finds the text input of the field captioned [labelToFind] in an entity's fields, which name each value or editor
/// for screen readers by its caption; read-only values, which are selectable text, are skipped.
Finder findTextFieldByLabel(String labelToFind) {
  return find.descendant(
    of: find.byWidgetPredicate((Widget widget) => widget is Semantics && widget.properties.label == labelToFind),
    matching: find.byWidgetPredicate((Widget widget) => widget is EditableText && !widget.readOnly),
  );
}

/// Returns the bytes of a PDF with one page per entry of [pageLines], each page showing its line in Helvetica.
///
/// The lines must be plain ASCII without parentheses or backslashes, which PDF strings would need escaped.
List<int> buildTextPdf(List<String> pageLines) {
  const int firstPageObject = 4;
  final List<String> objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [${<String>[for (int i = 0; i < pageLines.length; i++) '${firstPageObject + 2 * i} 0 R'].join(' ')}] /Count ${pageLines.length} >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    for (int i = 0; i < pageLines.length; i++) ...<String>[
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 3 0 R >> >> '
          '/Contents ${firstPageObject + 2 * i + 1} 0 R >>',
      _pdfStream('BT /F1 12 Tf 72 720 Td (${pageLines[i]}) Tj ET'),
    ],
  ];

  final StringBuffer pdf = StringBuffer('%PDF-1.4\n');
  final List<int> offsets = <int>[];
  for (int i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final int xrefOffset = pdf.length;
  pdf.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final int offset in offsets) {
    pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  pdf.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n');
  return pdf.toString().codeUnits;
}

/// Returns a PDF stream object holding [content].
String _pdfStream(String content) => '<< /Length ${content.length} >>\nstream\n$content\nendstream';
