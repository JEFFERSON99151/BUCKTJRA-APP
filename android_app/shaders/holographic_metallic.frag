#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uProgress;
uniform vec4 uPrevColor;
uniform vec4 uNextColor;
uniform float uTilt;

out vec4 fragColor;

const float PI = 3.14159265359;
const float SQRT3 = 1.73205080757;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float hexDistance(vec2 p) {
  p = abs(p);
  return max(p.x * 0.8660254 + p.y * 0.5, p.y);
}

vec2 hexCell(vec2 p) {
  vec2 grid = vec2(1.0, SQRT3);
  vec2 a = mod(p, grid) - grid * 0.5;
  vec2 b = mod(p - vec2(0.5, SQRT3 * 0.5), grid) -
      grid * 0.5;
  return dot(a, a) < dot(b, b) ? a : b;
}

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  vec2 uv = pixel / max(uSize, vec2(1.0));
  vec2 centered = uv * 2.0 - 1.0;
  float aspect = uSize.x / max(uSize.y, 1.0);
  centered.x *= aspect;

  float progress = clamp(uProgress, 0.0, 1.0);
  float time = uTime;
  float scale = max(12.0, min(uSize.x, uSize.y) * 0.052);
  vec2 honey = vec2(centered.x * scale, centered.y * scale * 0.92);
  vec2 localHex = hexCell(honey);
  float hexRadius = hexDistance(localHex);
  float hexEdge = 1.0 - smoothstep(0.405, 0.445, hexRadius);
  float edgeLine = 1.0 - smoothstep(0.018, 0.052, abs(hexRadius - 0.405));

  float rowJitter = hash21(floor(honey * vec2(0.58, 0.58))) * 0.075;
  float sweepPosition = 1.12 - progress * 1.32;
  float sweepCoordinate = uv.y + rowJitter;
  float wave = 1.0 - smoothstep(
    sweepPosition - 0.035,
    sweepPosition + 0.105,
    sweepCoordinate
  );
  float passed = 1.0 - smoothstep(
    sweepPosition - 0.12,
    sweepPosition + 0.025,
    sweepCoordinate
  );
  float cellReveal = smoothstep(0.18, 0.86, wave + (1.0 - hexEdge) * 0.08);

  vec3 previous = clamp(uPrevColor.rgb, 0.0, 1.0);
  vec3 next = clamp(uNextColor.rgb, 0.0, 1.0);
  float settle = smoothstep(0.0, 1.0, progress);
  float cellMix = mix(settle, 1.0, cellReveal);
  vec3 metallic = mix(previous, next, cellMix);

  float facet = 0.5 + 0.5 * sin(
    localHex.x * 10.0 + localHex.y * 8.0 + time * 0.72
  );
  float directionalLight = 0.5 + 0.5 * dot(
    normalize(vec2(-0.48, -0.88)),
    normalize(localHex + vec2(0.001))
  );
  float metallicShade = 0.76 + 0.18 * facet + 0.08 * directionalLight;
  metallic *= metallicShade;

  float edgeEnergy = edgeLine * (0.28 + 0.72 * wave);
  float waveCore = exp(-pow((sweepCoordinate - sweepPosition) * 19.0, 2.0));
  float neon = edgeEnergy * (0.42 + waveCore * 0.78) * hexEdge;
  vec3 neonColor = mix(next, vec3(0.30, 0.88, 1.0), 0.58);
  metallic += neonColor * neon * 0.34;

  float scan = 0.0;
  float scanBand = mod(uv.y * uSize.y + time * 17.0, 7.0);
  scan = (1.0 - smoothstep(0.0, 0.75, scanBand)) * 0.045;
  metallic += next * scan * hexEdge;

  float fresnel = pow(
    clamp(1.0 - abs(centered.x) * 0.58 - abs(centered.y) * 0.38, 0.0, 1.0),
    2.1
  );
  float rim = smoothstep(0.88, 1.0, max(abs(centered.x), abs(centered.y)));
  metallic += next * fresnel * 0.075;
  metallic = clamp(metallic, vec3(0.0), vec3(0.94));

  float transitionGlow = waveCore * edgeLine * hexEdge;
  metallic = mix(metallic, min(neonColor * 0.82, vec3(0.92)), transitionGlow * 0.22);
  float alpha = clamp(0.90 + hexEdge * 0.10 + rim * 0.0, 0.0, 1.0);

  fragColor = vec4(clamp(metallic, vec3(0.0), vec3(0.96)), alpha);
}
