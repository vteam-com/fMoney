import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Centralizes app-wide navigator access using Flutter's standard navigator key.
class AppRouter {
  AppRouter._();

  /// Navigator key attached to the root [MaterialApp].
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Names of the named routes on the root navigator, bottom to top; kept current by [routeObserver].
  static final ValueNotifier<List<String>> routeNames = ValueNotifier<List<String>>(<String>[]);

  /// Observer to register on the root navigator so [routeNames] follows pushes, pops, removals and replacements.
  static final NavigatorObserver routeObserver = _RouteNamesObserver();

  /// Returns the current root navigator state when available.
  static NavigatorState? get navigator => navigatorKey.currentState;

  /// Returns the current root navigator context when available.
  static BuildContext? get context => navigatorKey.currentContext;

  /// Waits until the root navigator becomes available.
  static Future<NavigatorState> _waitForNavigator() {
    final NavigatorState? currentNavigator = navigator;
    if (currentNavigator != null) {
      return Future<NavigatorState>.value(currentNavigator);
    }

    final Completer<NavigatorState> completer = Completer<NavigatorState>();

    void checkNavigator(Duration _) {
      final NavigatorState? readyNavigator = navigator;
      if (readyNavigator != null) {
        completer.complete(readyNavigator);
      } else {
        WidgetsBinding.instance.addPostFrameCallback(checkNavigator);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback(checkNavigator);
    return completer.future;
  }

  /// Pushes a named route onto the root navigator stack.
  static Future<T?> pushNamed<T extends Object?>(String routeName, {Object? arguments}) async {
    final NavigatorState readyNavigator = await _waitForNavigator();
    return readyNavigator.pushNamed<T>(routeName, arguments: arguments);
  }

  /// Replaces the current route with the named route.
  static Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(
    String routeName, {
    Object? arguments,
    TO? result,
  }) async {
    final NavigatorState readyNavigator = await _waitForNavigator();
    return readyNavigator.pushReplacementNamed<T, TO>(
      routeName,
      arguments: arguments,
      result: result,
    );
  }

  /// Clears the stack and pushes the named route.
  static Future<T?> pushNamedAndRemoveUntil<T extends Object?>(
    String routeName, {
    Object? arguments,
  }) async {
    final NavigatorState readyNavigator = await _waitForNavigator();
    return readyNavigator.pushNamedAndRemoveUntil<T>(
      routeName,
      (Route<dynamic> _) => false,
      arguments: arguments,
    );
  }
}

/// Keeps [AppRouter.routeNames] in step with the root navigator's named routes.
///
/// The navigator reports changes while it builds, so the new list is published in a microtask: listeners above the
/// navigator must not be marked dirty mid-build.
class _RouteNamesObserver extends NavigatorObserver {
  /// The navigator's named routes, bottom to top, as of the last report.
  final List<String> _names = <String>[];

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _remove(route);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _add(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) {
      _remove(oldRoute);
    }
    if (newRoute != null) {
      _add(newRoute);
    }
  }

  /// Appends [route]'s name, if it has one.
  void _add(Route<dynamic> route) {
    final String? name = route.settings.name;
    if (name != null) {
      _names.add(name);
      _publish();
    }
  }

  /// Publishes a copy of [_names] to [AppRouter.routeNames] once the current build is over.
  void _publish() {
    final List<String> snapshot = List<String>.unmodifiable(_names);
    scheduleMicrotask(() => AppRouter.routeNames.value = snapshot);
  }

  /// Drops the last occurrence of [route]'s name, if it has one.
  void _remove(Route<dynamic> route) {
    final String? name = route.settings.name;
    final int index = name == null ? -1 : _names.lastIndexOf(name);
    if (index >= 0) {
      _names.removeAt(index);
      _publish();
    }
  }
}
