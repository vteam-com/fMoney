import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/pure/drop_zone_widget.dart';

/// Pointer position of a simulated drag; DropZone does not use it.
DropEventDetails _at() => DropEventDetails(localPosition: Offset.zero, globalPosition: Offset.zero);

/// Returns the drop target DropZone listens through.
DropTarget _target(WidgetTester tester) => tester.widget<DropTarget>(find.byType(DropTarget));

void main() {
  testWidgets('dragging files over shows the drop hint until they leave', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DropZone(onFilesDropped: (_) {}, child: const Text('content')),
      ),
    );
    final String hint = AppL10n.tr(AppTranslationKeys.dropFilesHere);
    expect(find.text('content'), findsOneWidget);
    expect(find.text(hint), findsNothing);

    _target(tester).onDragEntered!(_at());
    await tester.pump();
    expect(find.text(hint), findsOneWidget);

    _target(tester).onDragExited!(_at());
    await tester.pump();
    expect(find.text(hint), findsNothing);
  });

  testWidgets('dropping files hands over their paths and hides the hint', (WidgetTester tester) async {
    List<String>? dropped;
    await tester.pumpWidget(
      MaterialApp(
        home: DropZone(onFilesDropped: (List<String> paths) => dropped = paths, child: const Text('content')),
      ),
    );

    _target(tester).onDragEntered!(_at());
    await tester.pump();
    _target(tester).onDragDone!(
      DropDoneDetails(
        files: <DropItem>[DropItemFile('/tmp/a.qfx'), DropItemFile('/tmp/b.csv')],
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await tester.pump();

    expect(dropped, <String>['/tmp/a.qfx', '/tmp/b.csv']);
    expect(find.text(AppL10n.tr(AppTranslationKeys.dropFilesHere)), findsNothing);
  });
}
