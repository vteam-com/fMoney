// Outside the web, frames do not wait for the work to yield, so there is nothing to do (see
// `screen_paint_web_helper.dart`).

/// Lets the browser paint before long synchronous work; nothing to do outside the web.
Future<void> letTheScreenPaint() async {}

/// Lets the browser paint during long synchronous work, when it has not for a while; nothing to do outside the web.
Future<void> letTheScreenPaintWhenDue() async {}
