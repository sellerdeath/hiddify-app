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
  float eps = 1.5;
  float dx = sdRoundedBox(p + vec2(eps, 0.0), b, r) - sdRoundedBox(p - vec2(eps, 0.0), b, r);
  float dy = sdRoundedBox(p + vec2(0.0, eps), b, r) - sdRoundedBox(p - vec2(0.0, eps), b, r);
  vec2 n = vec2(dx, dy);
  float len = length(n);
  return len > 0.0001 ? n / len : vec2(0.0, 0.0);
}

vec3 sampleSoftBlur(vec2 uv, vec2 px) {
  vec3 c = texture(uTexture, clamp(uv, vec2(0.001), vec2(0.999))).rgb * 0.24;
  c += texture(uTexture, clamp(uv + vec2(px.x * 2.5, 0.0), vec2(0.001), vec2(0.999))).rgb * 0.11;
  c += texture(uTexture, clamp(uv - vec2(px.x * 2.5, 0.0), vec2(0.001), vec2(0.999))).rgb * 0.11;
  c += texture(uTexture, clamp(uv + vec2(0.0, px.y * 2.5), vec2(0.001), vec2(0.999))).rgb * 0.11;
  c += texture(uTexture, clamp(uv - vec2(0.0, px.y * 2.5), vec2(0.001), vec2(0.999))).rgb * 0.11;
  c += texture(uTexture, clamp(uv + vec2(px.x * 2.0, px.y * 2.0), vec2(0.001), vec2(0.999))).rgb * 0.08;
  c += texture(uTexture, clamp(uv + vec2(-px.x * 2.0, px.y * 2.0), vec2(0.001), vec2(0.999))).rgb * 0.08;
  c += texture(uTexture, clamp(uv + vec2(px.x * 2.0, -px.y * 2.0), vec2(0.001), vec2(0.999))).rgb * 0.08;
  c += texture(uTexture, clamp(uv + vec2(-px.x * 2.0, -px.y * 2.0), vec2(0.001), vec2(0.999))).rgb * 0.08;
  return c;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = fragCoord / safeSize;
  vec2 px = 1.0 / safeSize;

  vec2 halfSize = safeSize * 0.5;
  vec2 p = fragCoord - halfSize;
  float r = min(uRadius, min(halfSize.x, halfSize.y));

  // Signed distance to the rounded pill/card edge (negative inside)
  float d = sdRoundedBox(p, halfSize, r);
  float rimWidth = clamp(min(safeSize.x, safeSize.y) * 0.24, 10.0, 26.0);

  // Edge lensing factor: strongest near the glass bevel, smooth toward the center
  float edgeBand = 1.0 - smoothstep(0.0, rimWidth, abs(d));
  float lensStrength = edgeBand * edgeBand;
  vec2 normal = calcNormal(p, halfSize, r);

  // Optical refraction displacement + subtle RGB chromatic dispersion at the curved rim
  vec2 refractOffset = -normal * (lensStrength * 14.0) * px;
  vec2 chromaOffset = -normal * (lensStrength * 3.2) * px;

  vec3 baseBlur = sampleSoftBlur(uv + refractOffset, px);
  float rChan = texture(uTexture, clamp(uv + refractOffset + chromaOffset, vec2(0.001), vec2(0.999))).r;
  float bChan = texture(uTexture, clamp(uv + refractOffset - chromaOffset, vec2(0.001), vec2(0.999))).b;
  vec3 refracted = vec3(
    mix(baseBlur.r, rChan, edgeBand * 0.65),
    baseBlur.g,
    mix(baseBlur.b, bChan, edgeBand * 0.65)
  );

  // Crystal-clear glass tint (keeps underlying colors and icons vivid)
  vec3 tint = uIsDark > 0.5 ? vec3(0.11, 0.12, 0.14) : vec3(1.0, 1.0, 1.0);
  float tintAlpha = uIsDark > 0.5 ? 0.34 : 0.28;
  vec3 color = mix(refracted, tint, tintAlpha);

  // Directional specular highlight along the curved bevel (Apple Liquid Glass rim light)
  vec2 lightDir = normalize(vec2(-0.70, -0.71));
  float specTopLeft = pow(max(dot(normal, lightDir), 0.0), 2.0);
  float specBottomRight = pow(max(dot(normal, -lightDir), 0.0), 2.5);
  float rimLine = 1.0 - smoothstep(0.0, 2.2, abs(d));

  float highlightIntensity = uIsDark > 0.5 ? 0.36 : 0.72;
  color += vec3(1.0) * (rimLine * (specTopLeft * highlightIntensity + specBottomRight * highlightIntensity * 0.45));
  color += vec3(1.0) * (edgeBand * specTopLeft * (uIsDark > 0.5 ? 0.08 : 0.18));

  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
