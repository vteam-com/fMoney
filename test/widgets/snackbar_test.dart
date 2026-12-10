import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/pure/theme_custom_model.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// A mock used in tests for mock theme controller.
class MockThemeController extends ThemeController {
  @override
  void adjustFontScale(double delta) {}

  @override
  void fontScaleDecrease() {}

  @override
  void fontScaleIncrease() {}

  @override
  Future<void> loadThemeFromPreferences() async {}

  @override
  Future<void> saveThemeToPreferences() async {}

  @override
  void setAppSizeToLarge() {}

  @override
  void setAppSizeToMedium() {}

  @override
  void setAppSizeToSmall() {}

  @override
  bool setFontScaleTo(double newScale) => true;

  @override
  void setThemeColor(int index) {}

  @override
  ThemeData get themeData => ThemeData.light();

  @override
  ThemeData get themeDataDark => ThemeData.dark();

  @override
  ThemeData get themeDataLight => ThemeData.light();

  void toggleTheme() {}

  @override
  void toggleThemeMode() {}

  @override
  void updateTheme() {}

  @override
  void attachPreferenceController(PreferenceController preferenceController) {}

  @override
  void setDeviceWidthBreakpoints({
    required bool isSmall,
    required bool isMedium,
    required bool isLarge,
  }) {}
}

void main() {
  setUp(() {
    SnackBarService.clearQueue();
    SnackBarService.disableTestingMode();
  });

  tearDown(() {
    SnackBarService.clearQueue();
    SnackBarService.disableTestingMode();
  });
  group('SnackBarService', () {
    testWidgets('displays custom snackbar correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          theme: ThemeData.light().copyWith(
            extensions: <ThemeExtension<dynamic>>[
              const MoneyThemeData(
                success: Colors.green,
                warning: Colors.amber,
                error: Colors.red,
                disabled: Colors.grey,
                quantityPositive: Colors.blue,
                quantityNegative: Colors.orange,
                info: Colors.lightBlue,
              ),
            ],
          ),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => SnackBarService.display(
                  title: 'Test Title',
                  message: 'Test message',
                  backgroundColor: Colors.blue,
                ),
                child: const Text('Show Snackbar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Test Title'), findsOneWidget);
      expect(find.text('Test message'), findsOneWidget);
      expect(find.byKey(const Key('key_snackbar')), findsOneWidget);
    });

    testWidgets('can close snackbar with close button', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          theme: ThemeData.light().copyWith(
            extensions: <ThemeExtension<dynamic>>[
              const MoneyThemeData(
                success: Colors.green,
                warning: Colors.amber,
                error: Colors.red,
                disabled: Colors.grey,
                quantityPositive: Colors.blue,
                quantityNegative: Colors.orange,
                info: Colors.lightBlue,
              ),
            ],
          ),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => SnackBarService.display(
                  title: 'Test',
                  message: 'Test message',
                ),
                child: const Text('Show Snackbar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Test'), findsOneWidget);

      // Close the snackbar
      await tester.tap(find.byKey(const Key('key_snackbar_close_button')));
      await tester.pumpAndSettle();

      expect(find.text('Test'), findsNothing);
    });

    testWidgets('skips snackbar display in testing mode', (WidgetTester tester) async {
      // Enable testing mode
      SnackBarService.enableTestingMode();

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => SnackBarService.display(
                  title: 'Hidden',
                  message: 'This should not appear',
                ),
                child: const Text('Show Snackbar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Snackbar should not appear in testing mode
      expect(find.text('Hidden'), findsNothing);
      expect(find.text('This should not appear'), findsNothing);

      // Disable testing mode for other tests
      SnackBarService.disableTestingMode();
    });

    testWidgets('custom snackbar with action works', (WidgetTester tester) async {
      bool actionPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          theme: ThemeData.light().copyWith(
            extensions: <ThemeExtension<dynamic>>[
              const MoneyThemeData(
                success: Colors.green,
                warning: Colors.amber,
                error: Colors.red,
                disabled: Colors.grey,
                quantityPositive: Colors.blue,
                quantityNegative: Colors.orange,
                info: Colors.lightBlue,
              ),
            ],
          ),
          home: Scaffold(
            body: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () => SnackBarService.display(
                  title: 'Custom',
                  message: 'Custom message',
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () => actionPressed = true,
                  ),
                ),
                child: const Text('Show Custom Snackbar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Custom'), findsOneWidget);
      expect(find.text('Custom message'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      expect(actionPressed, isTrue);
    });

    testWidgets('queues snackbar until scaffold is mounted', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: const SizedBox.shrink(),
        ),
      );

      SnackBarService.display(title: 'Deferred', message: 'Wait for scaffold');
      await tester.pump();

      expect(find.text('Deferred'), findsNothing);
      expect(SnackBarService.queueLength, 1);

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Deferred'), findsOneWidget);
      expect(SnackBarService.queueLength, 0);
    });

    testWidgets('queues snackbar while no app messenger exists', (WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());

      SnackBarService.display(title: 'Early', message: 'Before the app');
      expect(SnackBarService.queueLength, 1);

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Early'), findsOneWidget);
      expect(SnackBarService.queueLength, 0);
    });

    testWidgets('shows queued snackbars one after the other', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: const SizedBox.shrink(),
        ),
      );
      SnackBarService.display(title: 'First', message: 'one', duration: 2);
      SnackBarService.display(title: 'Second', message: 'two', duration: 2);
      expect(SnackBarService.queueLength, 2);

      await tester.pumpWidget(
        MaterialApp(
          scaffoldMessengerKey: SnackBarService.scaffoldKey,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
      expect(SnackBarService.queueLength, 1);

      // The next one is handed over once the first snackbar's duration has passed.
      await tester.pump(const Duration(seconds: 2));
      expect(SnackBarService.queueLength, 0);
      // The messenger shows it once the first one has timed out and slid away.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
