// Liquid glass: bends what is behind a rounded shape along its rim, like the
// curved edge of a glass slab. Used as a backdrop filter (Impeller only) by
// lib/widgets/pure/liquid_glass_widget.dart, which also adds the blur, sheen and rim light.
#version 460 core

#include <flutter/runtime_effect.glsl>

precision mediump float;

// Size of the input (the backdrop), in pixels; set by the engine.
uniform vec2 uSize;
// The glass in the input's pixels: left, top, width, height.
uniform vec4 uRect;
// Corner radius, in pixels.
uniform float uRadius;
// Width of the curved rim that bends light, in pixels.
uniform float uBezel;
// How far the very edge shifts what is behind it, in pixels.
uniform float uBend;
// The backdrop; set by the engine.
uniform sampler2D uInput;

out vec4 fragColor;

// Signed distance from p (relative to the centre) to a rounded box: negative inside.
float roundedBox(vec2 p, vec2 halfSize, float radius) {
  vec2 q = abs(p) - halfSize + radius;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

vec4 backdropAt(vec2 p) {
  vec2 uv = p / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uInput, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 halfSize = uRect.zw * 0.5;
  vec2 local = p - (uRect.xy + halfSize);
  float inside = -roundedBox(local, halfSize, uRadius);
  // Outside the rim, what is behind shows as it is. One exit from main(): a
  // shader that samples and returns early may not compile on Windows
  // (flutter/flutter#190809).
  vec2 shift = vec2(0.0);
  if (inside > 0.0 && inside < uBezel) {
    // Outward normal: the direction in which the distance to the edge shrinks fastest.
    vec2 normal = normalize(vec2(
      roundedBox(local + vec2(1.0, 0.0), halfSize, uRadius) - roundedBox(local - vec2(1.0, 0.0), halfSize, uRadius),
      roundedBox(local + vec2(0.0, 1.0), halfSize, uRadius) - roundedBox(local - vec2(0.0, 1.0), halfSize, uRadius)
    ));
    // 0 where the rim starts, 1 at the edge; a round bevel is steepest at the edge.
    float x = 1.0 - inside / uBezel;
    float slope = 1.0 - sqrt(1.0 - x * x);
    // Look inwards: the rim magnifies what is behind it, as a lens does.
    shift = normal * uBend * slope;
  }
  fragColor = backdropAt(p - shift);
}
