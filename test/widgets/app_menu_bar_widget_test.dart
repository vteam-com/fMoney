import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_l10n_service.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/app_translation_keys.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/views/shell/app_commands_helper.dart';
import 'package:money/views/shell/app_menu_bar_widget.dart';

/// Records the menus the app last sent to the native menu bar.
class _MenuChannelRecorder {
  /// The last `Menu.setMenus` payload, keyed by window id.
  Map<String, Object?>? lastMenus;

  /// Answers the menu channel in place of the platform for this test.
  void attach(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.menu, (MethodCall call) async {
      if (call.method == 'Menu.setMenus') {
        lastMenus = (call.arguments as Map<Object?, Object?>).cast<String, Object?>();
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.menu, null));
  }

  /// Finds the menu item labelled [label] anywhere in [lastMenus], or null when there is none.
  Map<Object?, Object?>? item(String label) {
    Map<Object?, Object?>? search(Iterable<Object?> nodes) {
      for (final Object? node in nodes) {
        final Map<Object?, Object?> map = node! as Map<Object?, Object?>;
        if (map['label'] == label) {
          return map;
        }
        final Map<Object?, Object?>? found = search((map['children'] as List<Object?>?) ?? <Object?>[]);
        if (found != null) {
          return found;
        }
      }
      return null;
    }

    return search(lastMenus!.values.expand((Object? menus) => menus! as List<Object?>));
  }

  /// Whether the menu item labelled [label] can be chosen.
  bool isEnabled(String label) => item(label)!['enabled'] != false;
}

/// Pumps [AppMenuBar] over an app whose every route is a plain page named after the route.
Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    AppMenuBar(
      child: MaterialApp(
        navigatorKey: AppRouter.navigatorKey,
        navigatorObservers: <NavigatorObserver>[AppRouter.routeObserver],
        initialRoute: '/',
        onGenerateRoute: (RouteSettings settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (BuildContext _) => Text(settings.name ?? ''),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps [MyWindowManager.reserveTitleBar] and returns the top safe area its child sees.
Future<double> _pumpTopPadding(WidgetTester tester) async {
  late double top;
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(),
      child: Builder(
        builder: (BuildContext context) => MyWindowManager.reserveTitleBar(
          context,
          Builder(
            builder: (BuildContext inner) {
              top = MediaQuery.paddingOf(inner).top;
              return const SizedBox();
            },
          ),
        ),
      ),
    ),
  );
  return top;
}

void main() {
  testWidgets(
    'the macOS menu bar has the app, File, View and Window menus; file commands need an open file',
    (WidgetTester tester) async {
      final _MenuChannelRecorder menus = _MenuChannelRecorder()..attach(tester);
      await _pumpApp(tester);

      for (final String key in <String>[
        AppTranslationKeys.menuFile,
        AppTranslationKeys.menuView,
        AppTranslationKeys.menuWindow,
        AppTranslationKeys.settingsMenuItem,
        AppTranslationKeys.zoomIn,
      ]) {
        expect(menus.item(AppL10n.tr(key)), isNotNull, reason: key);
      }
      final String save = AppL10n.tr(AppTranslationKeys.save);
      expect(AppRouter.routeNames.value, <String>['/']);
      expect(menus.isEnabled(save), isFalse);
      expect(menus.isEnabled(AppL10n.tr(AppTranslationKeys.openMenuItem)), isTrue);

      unawaited(AppRouter.pushNamedAndRemoveUntil<void>(Constants.routeHomePage));
      await tester.pumpAndSettle();
      expect(AppRouter.routeNames.value, <String>[Constants.routeHomePage]);
      expect(menus.isEnabled(save), isTrue);

      // A command from the menu bar runs as it does from the toolbar menus: Settings opens over the open file
      runAppCommand(Constants.commandSettings);
      await tester.pumpAndSettle();
      expect(find.text(Constants.routeSettingsPage), findsOneWidget);
      expect(menus.isEnabled(save), isTrue);

      AppRouter.navigator!.pop();
      await tester.pumpAndSettle();
      expect(AppRouter.routeNames.value, <String>[Constants.routeHomePage]);

      unawaited(AppRouter.pushReplacementNamed<void, void>(Constants.routeWelcomePage));
      await tester.pumpAndSettle();
      expect(AppRouter.routeNames.value, <String>[Constants.routeWelcomePage]);
      expect(menus.isEnabled(save), isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('other platforms keep their own menus: no menu bar is sent', (WidgetTester tester) async {
    final _MenuChannelRecorder menus = _MenuChannelRecorder()..attach(tester);
    await _pumpApp(tester);
    expect(find.byType(PlatformMenuBar), findsNothing);
    expect(menus.lastMenus, isNull);
  });

  testWidgets(
    'on macOS the title bar strip is a top safe area',
    (WidgetTester tester) async => expect(await _pumpTopPadding(tester), MyWindowManager.macOSTitleBarHeight),
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'elsewhere the window keeps its own title bar: no inset',
    (WidgetTester tester) async => expect(await _pumpTopPadding(tester), 0),
  );
}
