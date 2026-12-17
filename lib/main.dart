import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/app_router_service.dart';
import 'package:money/helpers/constants_helper.dart';
import 'package:money/helpers/list_controller.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/l10n/app_localizations.dart';
import 'package:money/shared/presentation/providers/data_file_controller_provider.dart';
import 'package:money/shared/presentation/services/app_scope_service.dart';
import 'package:money/views/home/ai/mcp_server_service.dart';
import 'package:money/views/screens/about_screen.dart';
import 'package:money/views/screens/home_screen.dart';
import 'package:money/views/screens/platforms_screen.dart';
import 'package:money/views/screens/policy_screen.dart';
import 'package:money/views/screens/settings_screen.dart';
import 'package:money/views/screens/splash_screen.dart';
import 'package:money/views/screens/welcome_screen.dart';
import 'package:money/views/shell/app_commands_helper.dart';
import 'package:money/views/shell/app_menu_bar_widget.dart';
import 'package:money/widgets/components/app_update_banner_widget.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/pure/snack_bar_service.dart';
import 'package:money/widgets/state/navigation_controller.dart';
import 'package:money/widgets/state/preferences_controller.dart';
import 'package:money/widgets/state/theme_controller.dart';

/// The main entry point for the MoneyFlutter application.
/// Sets up the app structure, theming, and initial routes.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MyWindowManager.setupMainWindow();
  await LiquidGlass.prepare();

  runApp(MyApp());

  // once the first frame has built the ScaffoldMessenger that shows the update banner
  WidgetsBinding.instance.addPostFrameCallback((Duration _) => checkForAppUpdate());
}

/// Root widget of the application.
/// Configures the overall app theme and initial route.
class MyApp extends StatelessWidget {
  MyApp({super.key}) {
    DataFileController();
    _services.themeController.attachPreferenceController(
      _services.preferenceController,
    );
    unawaited(DataFileController.to.start(_services.preferenceController));
    McpServerService.instance.follow(_services.preferenceController);
  }
  final AppServices _services = _createServices();

  /// The app commands' keyboard shortcuts, with Ctrl or Cmd.
  final Map<ShortcutActivator, VoidCallback> _shortcuts = appCommandShortcuts();

  @override
  Widget build(BuildContext context) {
    AppScope.register(_services);

    return AppScope(
      services: _services,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _services.preferenceController,
          _services.themeController,
        ]),
        builder: (BuildContext _, Widget? _) {
          final Widget app = _WebStartupFocusGuard(
            child: AppMenuBar(
              child: MaterialApp(
                navigatorKey: AppRouter.navigatorKey,
                // The messenger MaterialApp creates is the one its pages' Scaffolds show snack bars and
                // banners in; a ScaffoldMessenger wrapped around MaterialApp would have no Scaffold to use
                scaffoldMessengerKey: SnackBarService.scaffoldKey,
                debugShowCheckedModeBanner: false,
                theme: _services.themeController.themeDataLight,
                darkTheme: _services.themeController.themeDataDark,
                themeMode: _services.themeController.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
                onGenerateTitle: (BuildContext context) => AppLocalizations.of(context)!.appTitle,
                locale: Locale(_services.preferenceController.localeCode),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                navigatorObservers: <NavigatorObserver>[AppRouter.routeObserver],
                initialRoute: '/',
                onGenerateRoute: _onGenerateRoute,
                // Map the material_ui theme and localizations for packages that
                // still build on the SDK's deprecated material library.
                // Remove once fl_chart, flutter_markdown_plus,
                // and desktop_drop move to package:material_ui.
                // ignore: deprecated_member_use
                builder: (BuildContext _, Widget? child) => MaterialUiCompatibilityBridge(child: child!),
              ),
            ),
          );

          return CallbackShortcuts(
            bindings: _shortcuts,
            child: kIsWeb
                ? app
                : Focus(
                    autofocus: true,
                    child: app,
                  ),
          );
        },
      ),
    );
  }

  /// Creates the app-scoped controllers, the navigation sharing the app's preferences.
  static AppServices _createServices() {
    final PreferenceController preferences = PreferenceController();
    return AppServices(
      listControllerMain: ListControllerMain(),
      listControllerSidePanel: ListControllerSidePanel(),
      navigationController: NavigationController(preferences: preferences),
      preferenceController: preferences,
      themeController: ThemeController(),
    );
  }

  /// Builds named routes for the standard Flutter navigator.
  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final String? routeName = settings.name;
    late final Widget page;
    if (routeName == '/') {
      page = _services.preferenceController.isReady ? const WelcomePage() : const SplashScreen();
    } else if (routeName == Constants.routeHomePage) {
      page = const HomePage();
    } else if (routeName == Constants.routeWelcomePage) {
      page = const WelcomePage();
    } else if (routeName == Constants.routeSettingsPage) {
      page = const SettingsPage();
    } else if (routeName == Constants.routeInstallPlatformsPage) {
      page = const PlatformsPage();
    } else if (routeName == Constants.routePolicyPage) {
      page = const PolicyPage();
    } else if (routeName == Constants.routeAboutPage) {
      page = const AboutPage();
    } else {
      page = const WelcomePage();
    }

    return CupertinoPageRoute<dynamic>(
      builder: (BuildContext _) => page,
      settings: settings,
    );
  }
}

/// Delays focus eligibility on web until after the first frame has completed.
class _WebStartupFocusGuard extends StatefulWidget {
  /// Creates a focus guard for app startup.
  const _WebStartupFocusGuard({required this.child});

  /// The subtree that should be protected from early web focus traversal.
  final Widget child;

  @override
  State<_WebStartupFocusGuard> createState() => _WebStartupFocusGuardState();
}

class _WebStartupFocusGuardState extends State<_WebStartupFocusGuard> {
  bool _allowFocus = !kIsWeb;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _allowFocus = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      excluding: !_allowFocus,
      child: widget.child,
    );
  }
}
