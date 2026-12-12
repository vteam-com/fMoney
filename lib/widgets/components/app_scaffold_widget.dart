import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:money/helpers/color_helper.dart';
import 'package:money/helpers/window_manager_service.dart';
import 'package:money/widgets/pure/icon_button.dart';
import 'package:money/widgets/pure/liquid_glass_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

// Exports
export 'package:material_ui/material_ui.dart';

/// Widest a drill-in page's content grows, so it stays readable on large monitors.
const double drillInPageMaxWidth = 720.0;

/// Builds the app scaffold with global text scaling applied, rebuilding when the text scale preference changes
/// (pages already on the navigator are not rebuilt by the app root).
Widget myScaffold(
  BuildContext context,
  PreferredSizeWidget? appBar,
  Widget body,
) {
  final PreferenceController preferences = PreferenceController.to;
  final Widget scaffold = Scaffold(appBar: appBar, body: body);
  return ListenableBuilder(
    listenable: preferences,
    child: scaffold,
    builder: (BuildContext _, Widget? child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(preferences.textScale)),
      child: child!,
    ),
  );
}

/// Builds the app's page title bar: an Apple [CupertinoNavigationBar] titled [title], opaque in the window's shell
/// color (the theme's app bar color) with a hairline under it, and a back button whenever the page can be popped.
///
/// On macOS the bar is Apple's unified toolbar instead: it shares the title bar with the window buttons, beside
/// them, and its background moves the window.
PreferredSizeWidget myNavigationBar(BuildContext context, String title) {
  final ColorScheme colors = getColorTheme(context);
  final bool canPop = ModalRoute.of(context)?.canPop ?? false;
  // An explicit back button: the bar's implied chevron reads its glyph by code point only, so release builds
  // tree-shake it out of the icon font and it draws nothing.
  // A Liquid Glass circle, as Apple's back buttons are.
  final Widget? backButton = canPop
      ? Center(
          child: LiquidGlass(
            radius: liquidGlassCapsuleRadius,
            child: MyIconButton(
              icon: CupertinoIcons.back,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        )
      : null;
  if (MyWindowManager.hasUnifiedToolbar) {
    return _unifiedToolbar(context, title, backButton);
  }
  return CupertinoNavigationBar(
    leading: backButton,
    middle: Text(title),
    backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
    border: Border(bottom: BorderSide(color: colors.outlineVariant, width: 0)),
  );
}

/// Builds [myNavigationBar]'s macOS form: a bar titled [title] in the unified toolbar, after the window buttons
/// (except in full screen, where macOS hides them), starting with [backButton] when there is one.
PreferredSizeWidget _unifiedToolbar(BuildContext context, String title, Widget? backButton) {
  return PreferredSize(
    preferredSize: const Size.fromHeight(MyWindowManager.macOSToolbarHeight),
    child: ValueListenableBuilder<bool>(
      valueListenable: MyWindowManager.isFullScreen,
      builder: (BuildContext _, bool _, Widget? _) {
        final double inset = MyWindowManager.windowButtonsInset;
        return AppBar(
          toolbarHeight: MyWindowManager.macOSToolbarHeight,
          automaticallyImplyLeading: false,
          leadingWidth: kToolbarHeight + inset,
          // The leading slot always keeps the inset, so a long title never runs under the window buttons
          leading: Padding(
            padding: EdgeInsetsDirectional.only(start: inset),
            child: backButton ?? const SizedBox.shrink(),
          ),
          title: Text(title, style: CupertinoTheme.of(context).textTheme.navTitleTextStyle),
          flexibleSpace: MyWindowManager.toolbarDragArea(),
        );
      },
    ),
  );
}

/// Builds a drill-in page (Settings, About, Install app, Policy): a back-chevron navigation bar titled [title], over [body]
/// centered and capped at [maxWidth], from the top. [body] brings its own scrolling.
Widget myDrillInScaffold(
  BuildContext context, {
  required String title,
  required Widget body,
  double maxWidth = drillInPageMaxWidth,
}) {
  return myScaffold(
    context,
    myNavigationBar(context, title),
    Align(
      alignment: Alignment.topCenter,
      // A fixed width, narrowed by the screen when smaller, so every card on the page lines up.
      child: SizedBox(width: maxWidth, child: body),
    ),
  );
}
