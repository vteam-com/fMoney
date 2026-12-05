import 'package:money/helpers/color_helper.dart';
import 'package:money/widgets/components/text_title_widget.dart';
import 'package:money/widgets/state/preferences_controller.dart';

// Exports
export 'package:material_ui/material_ui.dart';

/// Widest a drill-in page's content grows, so it stays readable on large monitors.
const double drillInPageMaxWidth = 720.0;

/// Builds the app scaffold with global text scaling applied.
Widget myScaffold(
  BuildContext context,
  PreferredSizeWidget? appBar,
  Widget body,
) {
  final MediaQueryData data = MediaQuery.of(
    context,
  ).copyWith(textScaler: TextScaler.linear(PreferenceController.to.textScale));
  return MediaQuery(
    data: data,
    child: Scaffold(appBar: appBar, body: body),
  );
}

/// Builds a drill-in page (Settings, About, Install app, Policy): a back-button app bar titled [title], over [body]
/// centered and capped at [maxWidth], from the top. [body] brings its own scrolling.
Widget myDrillInScaffold(
  BuildContext context, {
  required String title,
  required Widget body,
  double maxWidth = drillInPageMaxWidth,
}) {
  return myScaffold(
    context,
    AppBar(
      title: TextTitle(title),
      centerTitle: true,
      backgroundColor: getColorTheme(context).secondaryContainer,
    ),
    Align(
      alignment: Alignment.topCenter,
      // A fixed width, narrowed by the screen when smaller, so every card on the page lines up.
      child: SizedBox(width: maxWidth, child: body),
    ),
  );
}
