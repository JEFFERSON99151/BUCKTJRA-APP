#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uProgress;
uniform vec4 uPrevColor;
uniform vec4 uNextColor;
uniform float uTilt;
uniform sampler2D uTexture;

out vec4 fragColor;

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
  vec2 b = mod(p - vec2(0.5, SQRT3 * 0.5), grid) - grid * 0.5;
  return dot(a, a) < dot(b, b) ? a : b;
}

vec3 preserveMaterial(vec3 photo, vec3 tint) {
  float luminance = dot(photo, vec3(0.2126, 0.7152, 0.0722));
  vec3 shadedTint = tint * (0.28 + 1.12 * luminance);
  vec3 chromatic = mix(photo, shadedTint, 0.78);
  float highlight = smoothstep(0.68, 0.98, luminance) * 0.16;
  return mix(chromatic, vec3(1.0), highlight);
}

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  vec2 uv = pixel / max(uSize, vec2(1.0));
  vec4 source = texture(uTexture, uv);

  // Coordinates are measured upward from the bottom edge.
  float y = 1.0 - uv.y;
  float progress = clamp(uProgress, 0.0, 1.0);
  float waveLine = progress;
  float waveWidth = 0.105;
  float waveDistance = abs(y - waveLine);

  vec3 previous = clamp(uPrevColor.rgb, 0.0, 1.0);
  vec3 next = clamp(uNextColor.rgb, 0.0, 1.0);

  float completed = smoothstep(
    waveLine - waveWidth * 0.52,
    waveLine + waveWidth * 0.52,
    y
  );
  vec3 materialColor = mix(next, previous, completed);
  vec3 material = preserveMaterial(source.rgb, materialColor);

  // A subtle stagger keeps the hexagons from reading as a solid overlay.
  float scale = max(15.0, min(uSize.x, uSize.y) * 0.065);
  vec2 gridPosition = vec2(uv.x * uSize.x, y * uSize.y) / scale;
  float stagger = hash21(floor(gridPosition * vec2(0.58, 0.58))) * 0.045;
  vec2 localHex = hexCell(gridPosition + vec2(0.0, stagger));
  float radius = hexDistance(localHex);
  float hexBorder = 1.0 - smoothstep(0.385, 0.435, radius);
  float hexLine = 1.0 - smoothstep(0.405, 0.455, radius);

  float waveEnvelope = exp(-pow(waveDistance / 0.085, 2.0));
  float cellPulse = 0.58 + 0.42 * sin(
    uTime * 3.2 + floor(gridPosition.x) * 1.7 +
    floor(gridPosition.y) * 1.13
  );
  float energy = waveEnvelope * hexLine * (0.48 + 0.52 * cellPulse);
  float sparseCells = smoothstep(0.22, 0.72, hash21(floor(gridPosition)));
  energy *= mix(0.32, 1.0, sparseCells);

  vec3 electric = mix(next, vec3(0.30, 0.86, 1.0), 0.28);
  float edgeLight = hexBorder * waveEnvelope * 0.16;
  material += electric * (energy * 0.24 + edgeLight);

  // A narrow luminous front marks the rising color-change boundary.
  float waveCore = exp(-pow(waveDistance * 34.0, 2.0));
  material += electric * waveCore * (0.12 + hexLine * 0.13);

  // Soft circular alpha falloff removes the rectangular photo boundary
  // without masking the product details in the central image area.
  vec2 centered = uv * 2.0 - 1.0;
  float aspect = uSize.x / max(uSize.y, 1.0);
  centered.x *= aspect;
  float radial = length(centered * vec2(0.88, 0.88));
  float vignette = 1.0 - smoothstep(0.78, 1.13, radial);
  float alpha = source.a * vignette;

  // Keep the original photo's contrast and reflections; only the hue changes.
  fragColor = vec4(clamp(material, 0.0, 1.0), alpha);
}
