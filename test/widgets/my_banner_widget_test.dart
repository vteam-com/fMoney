import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/widgets/components/my_banner_widget.dart';

/// Pumps a [MyBanner] around a 'content' text, turned [on] or off.
Future<void> _pumpBanner(WidgetTester tester, {required bool on}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MyBanner(on: on, child: const Text('content')),
      ),
    ),
  );
}

/// The opacity applied to the banner's child.
double _childOpacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.ancestor(of: find.text('content'), matching: find.byType(Opacity))).opacity;

/// The localized banner text.
String get _skipping => AppL10n.tr(AppTranslationKeys.skippingDuplicate);

void main() {
  testWidgets('off: the child is fully visible and no banner shows', (WidgetTester tester) async {
    await _pumpBanner(tester, on: false);

    expect(_childOpacity(tester), 1);
    expect(find.text(_skipping), findsNothing);
  });

  testWidgets('on: the child is faded under a tilted "skipping duplicate" banner', (WidgetTester tester) async {
    await _pumpBanner(tester, on: true);

    expect(_childOpacity(tester), lessThan(1));
    expect(find.text(_skipping), findsOneWidget);
    expect(find.ancestor(of: find.text(_skipping), matching: find.byType(Transform)), findsWidgets);
    final ColorScheme colors = Theme.of(tester.element(find.text(_skipping))).colorScheme;
    expect(tester.widget<Text>(find.text(_skipping)).style!.color, colors.onSurface);
  });
}
