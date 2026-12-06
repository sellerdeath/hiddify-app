#version 460 core

#include <flutter/runtime_effect.glsl>

// Set automatically by Flutter's ImageFilter.shader engine:
uniform vec2 uSize;
// Custom uniforms (starting at float index 2):
uniform float uRadius;
uniform float uIsDark;
uniform sampler2D uTexture;

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

vec2 calcNormal(vec2 p, vec2 b, float r) {
  float eps = 2.0;
  float dx = sdRoundedBox(p + vec2(eps, 0.0), b, r) - sdRoundedBox(p - vec2(eps, 0.0), b, r);
  float dy = sdRoundedBox(p + vec2(0.0, eps), b, r) - sdRoundedBox(p - vec2(0.0, eps), b, r);
  vec2 n = vec2(dx, dy);
  float len = length(n);
  return len > 0.0001 ? n / len : vec2(0.0, 0.0);
}

vec3 sampleTex(vec2 uv) {
  return texture(uTexture, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
}

// Very light frosted blur so text behind the glass stays legible like Ded AI Android.
vec3 sampleLiquidBlur(vec2 uv, vec2 px, float spread) {
  vec3 acc = sampleTex(uv) * 0.34;
  float r1 = spread * 0.55;
  float r2 = spread;

  acc += sampleTex(uv + vec2( r1,  0.0) * px) * 0.07;
  acc += sampleTex(uv + vec2(-r1,  0.0) * px) * 0.07;
  acc += sampleTex(uv + vec2( 0.0,  r1) * px) * 0.07;
  acc += sampleTex(uv + vec2( 0.0, -r1) * px) * 0.07;

  acc += sampleTex(uv + vec2( r2 * 0.707,  r2 * 0.707) * px) * 0.095;
  acc += sampleTex(uv + vec2(-r2 * 0.707,  r2 * 0.707) * px) * 0.095;
  acc += sampleTex(uv + vec2( r2 * 0.707, -r2 * 0.707) * px) * 0.095;
  acc += sampleTex(uv + vec2(-r2 * 0.707, -r2 * 0.707) * px) * 0.095;

  return acc;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = fragCoord / safeSize;
  vec2 px = 1.0 / safeSize;

  vec2 halfSize = safeSize * 0.5;
  vec2 p = fragCoord - halfSize;
  float r = min(uRadius, min(halfSize.x, halfSize.y));

  float d = sdRoundedBox(p, halfSize, r);
  float rimWidth = clamp(min(safeSize.x, safeSize.y) * 0.26, 12.0, 24.0);

  // Curved glass bevel refraction that visibly bends text along top/bottom edges
  float edgeBand = 1.0 - smoothstep(0.0, rimWidth, abs(d));
  float lensStrength = pow(edgeBand, 1.8);
  vec2 normal = calcNormal(p, halfSize, r);

  vec2 refractOffset = -normal * (lensStrength * 22.0) * px;
  vec2 chromaOffset = -normal * (lensStrength * 4.5) * px;

  float blurSpread = clamp(min(safeSize.x, safeSize.y) * 0.025, 1.5, 3.2);
  vec3 baseBlur = sampleLiquidBlur(uv + refractOffset, px, blurSpread);
  float rChan = sampleTex(uv + refractOffset + chromaOffset).r;
  float bChan = sampleTex(uv + refractOffset - chromaOffset).b;

  vec3 refracted = vec3(
    mix(baseBlur.r, rChan, edgeBand * 0.55),
    baseBlur.g,
    mix(baseBlur.b, bChan, edgeBand * 0.55)
  );

  // Clean Ded AI-style translucent tint
  vec3 tint = uIsDark > 0.5 ? vec3(0.08, 0.09, 0.11) : vec3(0.98, 0.98, 0.99);
  float tintAlpha = uIsDark > 0.5 ? 0.24 : 0.38;
  vec3 color = mix(refracted, tint, tintAlpha);

  if (uIsDark > 0.5) {
    color += vec3(0.02);
  }

  // Crisp 1px specular glass border
  vec2 lightDir = normalize(vec2(-0.70, -0.71));
  float specTopLeft = pow(max(dot(normal, lightDir), 0.0), 2.0);
  float specBottomRight = pow(max(dot(normal, -lightDir), 0.0), 2.5);
  float rimLine = 1.0 - smoothstep(0.0, 1.6, abs(d));

  float baseRim = uIsDark > 0.5 ? 0.16 : 0.36;
  float highlightIntensity = uIsDark > 0.5 ? 0.45 : 0.85;
  color += vec3(1.0) * (rimLine * (baseRim + specTopLeft * highlightIntensity + specBottomRight * highlightIntensity * 0.45));

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
