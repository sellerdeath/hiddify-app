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

// Wide multi-ring frosted blur scaled for high-DPI mobile screens (3x-3.5x DPR).
vec3 sampleFrostedBlur(vec2 uv, vec2 px, float spread) {
  vec3 acc = texture(uTexture, clamp(uv, vec2(0.002), vec2(0.998))).rgb * 0.16;
  float r1 = spread * 0.45;
  float r2 = spread;

  // Inner ring (8 taps)
  acc += texture(uTexture, clamp(uv + vec2( r1,  0.0) * px, vec2(0.002), vec2(0.998))).rgb * 0.07;
  acc += texture(uTexture, clamp(uv + vec2(-r1,  0.0) * px, vec2(0.002), vec2(0.998))).rgb * 0.07;
  acc += texture(uTexture, clamp(uv + vec2( 0.0,  r1) * px, vec2(0.002), vec2(0.998))).rgb * 0.07;
  acc += texture(uTexture, clamp(uv + vec2( 0.0, -r1) * px, vec2(0.002), vec2(0.998))).rgb * 0.07;
  acc += texture(uTexture, clamp(uv + vec2( r1 * 0.7,  r1 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.06;
  acc += texture(uTexture, clamp(uv + vec2(-r1 * 0.7,  r1 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.06;
  acc += texture(uTexture, clamp(uv + vec2( r1 * 0.7, -r1 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.06;
  acc += texture(uTexture, clamp(uv + vec2(-r1 * 0.7, -r1 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.06;

  // Outer ring (8 taps)
  acc += texture(uTexture, clamp(uv + vec2( r2,  0.0) * px, vec2(0.002), vec2(0.998))).rgb * 0.045;
  acc += texture(uTexture, clamp(uv + vec2(-r2,  0.0) * px, vec2(0.002), vec2(0.998))).rgb * 0.045;
  acc += texture(uTexture, clamp(uv + vec2( 0.0,  r2) * px, vec2(0.002), vec2(0.998))).rgb * 0.045;
  acc += texture(uTexture, clamp(uv + vec2( 0.0, -r2) * px, vec2(0.002), vec2(0.998))).rgb * 0.045;
  acc += texture(uTexture, clamp(uv + vec2( r2 * 0.7,  r2 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.035;
  acc += texture(uTexture, clamp(uv + vec2(-r2 * 0.7,  r2 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.035;
  acc += texture(uTexture, clamp(uv + vec2( r2 * 0.7, -r2 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.035;
  acc += texture(uTexture, clamp(uv + vec2(-r2 * 0.7, -r2 * 0.7) * px, vec2(0.002), vec2(0.998))).rgb * 0.035;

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
  float rimWidth = clamp(min(safeSize.x, safeSize.y) * 0.28, 18.0, 44.0);

  // Edge lensing + subtle RGB dispersion along the curved bevel
  float edgeBand = 1.0 - smoothstep(0.0, rimWidth, abs(d));
  float lensStrength = edgeBand * edgeBand;
  vec2 normal = calcNormal(p, halfSize, r);

  vec2 refractOffset = -normal * (lensStrength * 26.0) * px;
  vec2 chromaOffset = -normal * (lensStrength * 5.0) * px;

  float blurSpread = clamp(min(safeSize.x, safeSize.y) * 0.14, 14.0, 26.0);
  vec3 baseBlur = sampleFrostedBlur(uv + refractOffset, px, blurSpread);
  float rChan = texture(uTexture, clamp(uv + refractOffset + chromaOffset, vec2(0.002), vec2(0.998))).r;
  float bChan = texture(uTexture, clamp(uv + refractOffset - chromaOffset, vec2(0.002), vec2(0.998))).b;
  vec3 refracted = vec3(
    mix(baseBlur.r, rChan, edgeBand * 0.55),
    baseBlur.g,
    mix(baseBlur.b, bChan, edgeBand * 0.55)
  );

  // High-readability frosted glass tint so icons and labels stay 100% legible
  vec3 tint = uIsDark > 0.5 ? vec3(0.11, 0.11, 0.12) : vec3(0.98, 0.98, 0.99);
  float tintAlpha = uIsDark > 0.5 ? 0.64 : 0.68;
  vec3 color = mix(refracted, tint, tintAlpha);

  // Directional specular rim highlight (Apple Liquid Glass light edge)
  vec2 lightDir = normalize(vec2(-0.70, -0.71));
  float specTopLeft = pow(max(dot(normal, lightDir), 0.0), 2.0);
  float specBottomRight = pow(max(dot(normal, -lightDir), 0.0), 2.5);
  float rimLine = 1.0 - smoothstep(0.0, 3.0, abs(d));

  float highlightIntensity = uIsDark > 0.5 ? 0.42 : 0.85;
  color += vec3(1.0) * (rimLine * (specTopLeft * highlightIntensity + specBottomRight * highlightIntensity * 0.45));
  color += vec3(1.0) * (edgeBand * specTopLeft * (uIsDark > 0.5 ? 0.08 : 0.16));

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
