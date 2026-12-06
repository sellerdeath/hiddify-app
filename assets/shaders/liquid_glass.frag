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

// Clean, low-smear dual-ring Gaussian blur so underlying cards remain recognizable.
vec3 sampleLiquidBlur(vec2 uv, vec2 px, float spread) {
  vec3 acc = sampleTex(uv) * 0.24;
  float r1 = spread * 0.45;
  float r2 = spread;

  // Inner ring (8 taps)
  acc += sampleTex(uv + vec2( r1,  0.0) * px) * 0.065;
  acc += sampleTex(uv + vec2(-r1,  0.0) * px) * 0.065;
  acc += sampleTex(uv + vec2( 0.0,  r1) * px) * 0.065;
  acc += sampleTex(uv + vec2( 0.0, -r1) * px) * 0.065;
  acc += sampleTex(uv + vec2( r1 * 0.707,  r1 * 0.707) * px) * 0.055;
  acc += sampleTex(uv + vec2(-r1 * 0.707,  r1 * 0.707) * px) * 0.055;
  acc += sampleTex(uv + vec2( r1 * 0.707, -r1 * 0.707) * px) * 0.055;
  acc += sampleTex(uv + vec2(-r1 * 0.707, -r1 * 0.707) * px) * 0.055;

  // Outer ring (8 taps)
  acc += sampleTex(uv + vec2( r2,  0.0) * px) * 0.04;
  acc += sampleTex(uv + vec2(-r2,  0.0) * px) * 0.04;
  acc += sampleTex(uv + vec2( 0.0,  r2) * px) * 0.04;
  acc += sampleTex(uv + vec2( 0.0, -r2) * px) * 0.04;
  acc += sampleTex(uv + vec2( r2 * 0.707,  r2 * 0.707) * px) * 0.03;
  acc += sampleTex(uv + vec2(-r2 * 0.707,  r2 * 0.707) * px) * 0.03;
  acc += sampleTex(uv + vec2( r2 * 0.707, -r2 * 0.707) * px) * 0.03;
  acc += sampleTex(uv + vec2(-r2 * 0.707, -r2 * 0.707) * px) * 0.03;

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
  float rimWidth = clamp(min(safeSize.x, safeSize.y) * 0.28, 14.0, 32.0);

  // Curved bevel refraction that bends text cleanly along top/bottom edges
  float edgeBand = 1.0 - smoothstep(0.0, rimWidth, abs(d));
  float lensStrength = edgeBand * edgeBand;
  vec2 normal = calcNormal(p, halfSize, r);

  vec2 centerMag = -p * 0.010 * px;
  vec2 refractOffset = -normal * (lensStrength * 28.0) * px + centerMag;
  vec2 chromaOffset = -normal * (lensStrength * 6.0) * px;

  float blurSpread = clamp(min(safeSize.x, safeSize.y) * 0.065, 5.0, 10.0);
  vec3 baseBlur = sampleLiquidBlur(uv + refractOffset, px, blurSpread);
  float rChan = sampleTex(uv + refractOffset + chromaOffset).r;
  float bChan = sampleTex(uv + refractOffset - chromaOffset).b;

  vec3 refracted = vec3(
    mix(baseBlur.r, rChan, edgeBand * 0.60),
    baseBlur.g,
    mix(baseBlur.b, bChan, edgeBand * 0.60)
  );

  // Preserve color vibrancy behind the glass
  float luma = dot(refracted, vec3(0.299, 0.587, 0.114));
  refracted = mix(vec3(luma), refracted, 1.15);

  // Crystal-clear dark & light glass tint matching Ded AI Android video
  vec3 tint = uIsDark > 0.5 ? vec3(0.09, 0.10, 0.12) : vec3(0.98, 0.99, 1.0);
  float tintAlpha = uIsDark > 0.5 ? 0.22 : 0.34;
  vec3 color = mix(refracted, tint, tintAlpha);

  if (uIsDark > 0.5) {
    color += vec3(0.025);
  }

  // Crisp 1px specular glass border + directional top-left / bottom-right sheen
  vec2 lightDir = normalize(vec2(-0.70, -0.71));
  float specTopLeft = pow(max(dot(normal, lightDir), 0.0), 2.0);
  float specBottomRight = pow(max(dot(normal, -lightDir), 0.0), 2.5);
  float rimLine = 1.0 - smoothstep(0.0, 1.8, abs(d));

  float baseRim = uIsDark > 0.5 ? 0.15 : 0.32;
  float highlightIntensity = uIsDark > 0.5 ? 0.48 : 0.90;
  color += vec3(1.0) * (rimLine * (baseRim + specTopLeft * highlightIntensity + specBottomRight * highlightIntensity * 0.45));
  color += vec3(1.0) * (edgeBand * specTopLeft * (uIsDark > 0.5 ? 0.06 : 0.12));

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
