import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/components/reveal_content_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';

/// Pumps a [RevealContent] cycling through 'one', 'two' and 'three', copying [textForClipboard] on long press.
Future<void> _pumpReveal(WidgetTester tester, {String textForClipboard = ''}) async {
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      scaffoldMessengerKey: SnackBarService.scaffoldKey,
      home: Scaffold(
        body: RevealContent(
          textForClipboard: textForClipboard,
          widgets: const <Widget>[Text('one'), Text('two'), Text('three')],
        ),
      ),
    ),
  );
}

/// Records the text copied to the clipboard by the app.
List<String> _recordClipboard(WidgetTester tester) {
  final List<String> copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
    if (call.method == 'Clipboard.setData') {
      copied.add((call.arguments as Map<Object?, Object?>)['text']! as String);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return copied;
}

void main() {
  testWidgets('each tap reveals the next widget and wraps around to the first', (WidgetTester tester) async {
    await _pumpReveal(tester);
    expect(find.text('one'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(find.text('two'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(find.text('three'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    expect(find.text('one'), findsOneWidget);
  });

  testWidgets('a long press copies the text and says so', (WidgetTester tester) async {
    final List<String> copied = _recordClipboard(tester);
    await _pumpReveal(tester, textForClipboard: '1234.56');

    await tester.longPress(find.byType(InkWell));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(copied, <String>['1234.56']);
    expect(find.text(AppL10n.tr(AppTranslationKeys.copiedToClipboard)), findsOneWidget);
    SnackBarService.clearQueue();
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a long press copies nothing when there is no text to copy', (WidgetTester tester) async {
    final List<String> copied = _recordClipboard(tester);
    await _pumpReveal(tester);

    await tester.longPress(find.byType(InkWell));
    await tester.pump();

    expect(copied, isEmpty);
    expect(find.text('one'), findsOneWidget);
  });
}
