import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:money/helpers/constants_helper.dart';

const double _defaultRotation = 0;
const double _centerFraction = 0.5;
const double _channelHeight = 100;
const Color _defaultChannelColor = Color(0xFF56687A);

/// Represents channel point.
class ChannelPoint {
  ChannelPoint(this.x, this.top, this.bottom) {
    //
  }

  double bottom = 0 / 0;
  double top = 0.0;
  double x = 0.0;
}

/// Draws centered text inside a rectangle with optional rotation.
void drawTextInRect(
  Canvas context,
  String name,
  Rect rect, {
  TextAlign textAlign = TextAlign.left,
  Color color = Colors.black,
  double fontSize = SizeForText.small,
  double angleRotationInRadians = _defaultRotation,
}) {
  context.save();
  context.translate(rect.left, rect.top);
  context.rotate(angleRotationInRadians);
  final TextSpan span = TextSpan(
    style: TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
    ),
    text: name,
  );

  final TextPainter textPainter = TextPainter(
    text: span,
    textAlign: textAlign,
    textDirection: ui.TextDirection.ltr,
  );

  textPainter.layout();

  textPainter.paint(
    context,
    Offset(
      // Do calculations here:
      (rect.width - textPainter.width) * _centerFraction,
      (rect.height - textPainter.height) * _centerFraction,
    ),
  );
  context.restore();
}

/// Draws a curved channel between two vertical points.
void drawChanel({
  required ui.Canvas canvas,
  required ChannelPoint start,
  required ChannelPoint end,
  Color color = _defaultChannelColor,
}) {
  // We render left to right, so lets see what channel goes on the left and the one that goes on the right
  final ChannelPoint channelPointLeft = (start.x < end.x) ? start : end;
  final ChannelPoint channelPointEnd = (start.x < end.x) ? end : start;

  final ui.Size size = Size(
    (channelPointEnd.x - channelPointLeft.x).abs(),
    _channelHeight,
  );
  final double halfWidth = size.width / 2;

  final ui.Path path = Path();

  // Start from the Left-Top
  path.moveTo(channelPointLeft.x, channelPointLeft.top);
  path.cubicTo(
    /*P1*/
    channelPointLeft.x + halfWidth,
    channelPointLeft.top,
    /*P2*/
    channelPointEnd.x - halfWidth,
    channelPointEnd.top,
    /*P3*/
    channelPointEnd.x,
    channelPointEnd.top,
  );

  path.lineTo(channelPointEnd.x, channelPointEnd.bottom);

  path.cubicTo(
    /*P1*/
    channelPointEnd.x - halfWidth,
    channelPointEnd.bottom,
    /*P2*/
    channelPointLeft.x + halfWidth,
    channelPointLeft.bottom,
    /*P3*/
    channelPointLeft.x,
    channelPointLeft.bottom,
  );

  // Close at the Left-Bottom
  path.close();

  final ui.Paint paint = Paint();
  paint.color = color;
  paint.style = PaintingStyle.fill;
  canvas.drawPath(path, paint);

  // OUTLINE
  // final ui.Paint paintStroke = Paint();
  // paintStroke.style = PaintingStyle.stroke;
  // paintStroke.strokeWidth = 0;
  // paintStroke.color = color;
  // canvas.drawPath(path, paintStroke);
}
