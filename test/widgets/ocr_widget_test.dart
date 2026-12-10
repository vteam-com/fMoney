import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/widgets/pure/ocr_widget.dart';

import '../helpers/test_fixtures_helper.dart';

/// The channel the pasteboard plugin reads the clipboard image from.
const MethodChannel _pasteboard = MethodChannel('pasteboard');

/// Makes the clipboard hold [image] (null for no image) for the rest of the test.
void _mockClipboardImage(WidgetTester tester, Uint8List? image) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    _pasteboard,
    (MethodCall call) async => call.method == 'image' ? image : null,
  );
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pasteboard, null));
}

/// Returns a blank white PNG, an image without any text to read.
Future<Uint8List> _blankPng() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 20, 20), Paint()..color = Colors.white);
  final ui.Image image = await recorder.endRecording().toImage(20, 20);
  final ByteData png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  return png.buffer.asUint8List();
}

/// Pumps the OCR button over [controller] in the test app, taps it and lets the clipboard read, decoding and OCR run.
Future<void> _pasteFromClipboard(WidgetTester tester, TextEditingController controller) async {
  final AppServices services = createTestServices();
  addTearDown(() => disposeTestServices(services));
  await pumpTestApp(tester, services, PasteImageOcr(textController: controller, allowedCharacters: '0123456789'));

  await tester.tap(find.byType(PasteImageOcr));
  // Image decoding and OCR complete on the engine's real clock: let them run, then process what they resolved.
  for (int i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
}

void main() {
  group('PasteImageOcr', () {
    testWidgets('an empty clipboard tells the user there is no image', (WidgetTester tester) async {
      _mockClipboardImage(tester, null);
      final TextEditingController controller = TextEditingController();

      await _pasteFromClipboard(tester, controller);

      expect(find.text(AppL10n.tr(AppTranslationKeys.noImageFoundInClipboard)), findsOneWidget);
      expect(controller.text, isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('clipboard bytes that are not an image report the failure', (WidgetTester tester) async {
      _mockClipboardImage(tester, Uint8List.fromList(<int>[1, 2, 3]));
      final TextEditingController controller = TextEditingController();

      await _pasteFromClipboard(tester, controller);

      expect(find.text(AppL10n.tr(AppTranslationKeys.failedToExtractTextFromImage)), findsOneWidget);
      expect(controller.text, isEmpty);
      await dismissSnackBars(tester);
    });

    testWidgets('an image without text leaves the input as it was', (WidgetTester tester) async {
      final Uint8List png = (await tester.runAsync(_blankPng))!;
      _mockClipboardImage(tester, png);
      final TextEditingController controller = TextEditingController(text: '12');

      await _pasteFromClipboard(tester, controller);

      expect(controller.text, '12');
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('appendRecognizedText', () {
    test('blank text changes nothing', () {
      final TextEditingController controller = TextEditingController(text: 'kept');
      appendRecognizedText(controller, ' \n ', expectAmounts: false);
      appendRecognizedText(controller, '', expectAmounts: true);
      expect(controller.text, 'kept');
    });

    test('plain text goes on a line of its own, trimmed', () {
      final TextEditingController controller = TextEditingController();
      appendRecognizedText(controller, ' first ', expectAmounts: false);
      appendRecognizedText(controller, 'second\n', expectAmounts: false);
      expect(controller.text, 'first\nsecond');
    });

    test('amounts are cleaned one per line, dropping OCR noise', () {
      final TextEditingController controller = TextEditingController();
      // "(" misread for ",", stray "()", doubled commas, and noise lines "1" and ",".
      appendRecognizedText(controller, '12(50\n3()4\n1,,5\n1\n,\n', expectAmounts: true);
      expect(controller.text, '12,50\n34\n1,5\n');
    });
  });
}
