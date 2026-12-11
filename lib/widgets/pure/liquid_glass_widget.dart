import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The shader that bends what is behind the glass along its rim.
const String _shaderAsset = 'shaders/liquid_glass.frag';

/// How much the glass blurs what is behind it: lightly, so it still shows through.
const double _blurSigma = 6;

/// Width of the curved rim that bends what is behind it.
const double _bezel = 18;

/// How far the very edge shifts what is behind it.
const double _bend = 14;

/// Width of the specular rim.
const double _rimWidth = 1.5;

/// The specular rim is drawn inside the glass, so the clip does not cut it in half.
const double _rimInset = _rimWidth / 2;

/// Blur radius of the soft shadow that lifts the glass off the content.
const double _shadowBlur = 24;

/// Offset of the soft shadow that lifts the glass off the content.
const Offset _shadowOffset = Offset(0, 8);

/// Color of the soft shadow that lifts the glass off the content.
const Color _shadow = Color(0x2E000000);

/// The glass's own light, top to bottom, on dark or tinted glass: faint, so colors behind keep theirs.
const List<double> _darkSheen = <double>[0.12, 0.03];

/// The glass's own light, top to bottom, on clear glass in the light theme: milky.
const List<double> _lightSheen = <double>[0.55, 0.32];

/// Specular rim, from the top-left corner (where the light hits) round to the bottom-right (its reflection).
const List<double> _rimLight = <double>[0.7, 0.12, 0.05, 0.35];

/// The specular rim in the dark theme: dimmer, so a dark page does not outline every control in white.
const List<double> _darkRimLight = <double>[0.32, 0.06, 0.02, 0.14];

/// Where each [_rimLight] alpha sits along the rim's gradient.
const List<double> _rimStops = <double>[0, 0.4, 0.6, 1];

/// A rounded box's corner radius fits in half its shorter side.
const double _halfSide = 2;

/// The shader's own floats come after the size the engine sets (two floats).
const int _firstShaderFloat = 2;

/// The blur under the bend, shared by every piece of glass: it never changes.
final ui.ImageFilter _blur = ui.ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma);

/// A corner radius past half the height of any control: the glass is clamped to a capsule.
const double liquidGlassCapsuleRadius = 999;

/// Apple's Liquid Glass: what is behind shows through, lightly blurred and bent along the curved rim, under a faint
/// sheen and a specular rim. Use it only for the navigation layer that floats above content (sidebars, tab bars,
/// toolbar controls, dialogs), as Apple's Human Interface Guidelines do, never for the content itself.
///
/// The bending needs a shader filter (Impeller), loaded by [prepare]; elsewhere (other renderers, widget tests) the
/// glass is blurred but not bent.
///
/// Blurring and bending what is behind is a backdrop filter, the costliest thing the app paints, run again on every
/// frame. Only glass that [floatsOverContent] does it; glass laid out on a plain background (a toolbar, a side panel, a
/// field in a header) would blur a flat color into the same flat color, so it paints only its tint, sheen and rim.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({super.key, required this.radius, required this.child, this.tint, this.floatsOverContent = false});

  /// The loaded shader program, or null where the renderer cannot run it.
  static ui.FragmentProgram? _program;

  /// What sits on the glass.
  final Widget child;

  /// Whether the glass floats over content that shows through it (a dialog over the page, a knob over its track),
  /// so it blurs and bends what is behind it; else it sits on a plain background and skips the backdrop filter.
  final bool floatsOverContent;

  /// Corner radius; [liquidGlassCapsuleRadius] (or any radius past half the height) makes a capsule.
  final double radius;

  /// Color of tinted glass (a surface that holds text, such as a dialog), or null for clear glass.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final bool isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final BorderRadius corners = BorderRadius.all(Radius.circular(radius));
    // Clear glass is milky in the light theme; tinted glass keeps its color.
    final List<double> sheen = isDark || tint != null ? _darkSheen : _lightSheen;
    final Widget surface = CustomPaint(
      foregroundPainter: _RimPainter(radius: radius, light: isDark ? _darkRimLight : _rimLight),
      // The tint and the sheen are two layers: a decoration with a gradient ignores its color.
      child: ColoredBox(
        color: tint ?? CupertinoColors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[for (final double alpha in sheen) CupertinoColors.white.withValues(alpha: alpha)],
            ),
          ),
          // List tiles and ink on the glass paint on this, not under the tint.
          child: Material(
            type: MaterialType.transparency,
            child: _OnGlass(child: child),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: const <BoxShadow>[BoxShadow(color: _shadow, blurRadius: _shadowBlur, offset: _shadowOffset)],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: floatsOverContent
            ? _GlassBackdrop(radius: radius, pixelRatio: MediaQuery.devicePixelRatioOf(context), child: surface)
            : surface,
      ),
    );
  }

  /// Whether [context] sits on a piece of Liquid Glass: controls there drop their own glass, as Apple's never stack
  /// glass on glass.
  static bool isOnGlass(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_OnGlass>() != null;

  /// Loads the shader that bends what is behind the glass, where the renderer can run it.
  /// Called once before the app starts; without it, the glass is blurred but not bent.
  static Future<void> prepare() async {
    if (ui.ImageFilter.isShaderFilterSupported) {
      _program = await ui.FragmentProgram.fromAsset(_shaderAsset);
    }
  }
}

/// Blurs what is behind its child and, with the shader, bends it along the rim.
class _GlassBackdrop extends SingleChildRenderObjectWidget {
  const _GlassBackdrop({required this.radius, required this.pixelRatio, required super.child});

  /// Device pixels per logical pixel: the shader works in device pixels.
  final double pixelRatio;

  /// Corner radius of the glass, in logical pixels.
  final double radius;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlassBackdrop(radius: radius, pixelRatio: pixelRatio);

  @override
  void updateRenderObject(BuildContext context, _RenderGlassBackdrop renderObject) {
    renderObject
      ..radius = radius
      ..pixelRatio = pixelRatio;
  }
}

/// Paints its child over a backdrop filter that blurs, then bends, what is behind it.
class _RenderGlassBackdrop extends RenderProxyBox {
  _RenderGlassBackdrop({required this.radius, required this.pixelRatio});

  /// Device pixels per logical pixel.
  double pixelRatio;

  /// Corner radius of the glass, in logical pixels.
  double radius;

  /// This glass's own instance of the shader, or null when it is not loaded.
  final ui.FragmentShader? _shader = LiquidGlass._program?.fragmentShader();

  /// The backdrop filter layer, kept across paints.
  final LayerHandle<BackdropFilterLayer> _layer = LayerHandle<BackdropFilterLayer>();

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final BackdropFilterLayer layer = _layer.layer ??= BackdropFilterLayer();
    layer.filter = _filter();
    context.pushLayer(layer, super.paint, offset);
  }

  /// The blur, then the bend along the rim where the shader is loaded. The shader works in the backdrop's pixels,
  /// so it is told where the glass is on screen.
  ui.ImageFilter _filter() {
    final ui.FragmentShader? shader = _shader;
    if (shader == null) {
      return _blur;
    }
    final Rect glass = MatrixUtils.transformRect(getTransformTo(null), Offset.zero & size);
    int i = _firstShaderFloat;
    for (final double value in <double>[
      glass.left,
      glass.top,
      glass.width,
      glass.height,
      // The shader's rounded box needs a radius that fits the glass, as the clip draws it.
      math.min(radius, size.shortestSide / _halfSide),
      _bezel,
      _bend,
    ]) {
      shader.setFloat(i++, value * pixelRatio);
    }
    return ui.ImageFilter.compose(outer: ui.ImageFilter.shader(shader), inner: _blur);
  }

  @override
  void dispose() {
    _layer.layer = null;
    _shader?.dispose();
    super.dispose();
  }
}

/// The specular rim: a thin line of light around the glass, bright where the light hits.
class _RimPainter extends CustomPainter {
  const _RimPainter({required this.radius, required this.light});

  /// The rim's opacity at each of [_rimStops].
  final List<double> light;

  /// Corner radius of the glass.
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Rect rim = bounds.deflate(_rimInset);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rim, Radius.circular(math.min(radius, rim.shortestSide / _halfSide))),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _rimWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[for (final double alpha in light) CupertinoColors.white.withValues(alpha: alpha)],
          stops: _rimStops,
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_RimPainter oldDelegate) => oldDelegate.radius != radius || oldDelegate.light != light;
}

/// Marks what sits on a piece of Liquid Glass; see [LiquidGlass.isOnGlass].
class _OnGlass extends InheritedWidget {
  const _OnGlass({required super.child});

  @override
  bool updateShouldNotify(_OnGlass oldWidget) => false;
}
