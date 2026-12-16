import 'package:flutter/scheduler.dart';

/// How long work may keep the browser from painting before [letTheScreenPaintWhenDue] yields: about three frames,
/// so a spinner keeps turning without slowing short work down.
const Duration _paintInterval = Duration(milliseconds: 50);

/// Time since the browser last painted through [letTheScreenPaint].
final Stopwatch _sinceLastPaint = Stopwatch()..start();

/// Waits until the browser painted the next frame, so a change just made (a spinner) shows before long synchronous
/// work, which would otherwise run first and keep the page frozen.
Future<void> letTheScreenPaint() async {
  // the frame is built in a requestAnimationFrame callback, and the browser paints it once that returns: a timer
  // started from it runs after the paint
  await SchedulerBinding.instance.endOfFrame;
  await Future<void>.delayed(Duration.zero);
  _sinceLastPaint.reset();
}

/// Lets the browser paint (see [letTheScreenPaint]) when it last did more than [_paintInterval] ago, so loops can
/// call it at every step.
Future<void> letTheScreenPaintWhenDue() async {
  if (_sinceLastPaint.elapsed >= _paintInterval) {
    await letTheScreenPaint();
  }
}
