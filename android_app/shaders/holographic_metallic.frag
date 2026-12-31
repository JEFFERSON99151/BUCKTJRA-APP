#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uProgress;
uniform vec4 uPrevColor;
uniform vec4 uNextColor;
uniform float uTilt;

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / max(uSize, vec2(1.0));
  vec2 centered = uv * 2.0 - 1.0;
  float aspect = uSize.x / max(uSize.y, 1.0);
  centered.x *= aspect;

  float progress = clamp(uProgress, 0.0, 1.0);
  float time = uTime;
  float radial = length(centered);
  float viewDot = clamp(1.0 - radial * 0.46 + abs(uTilt) * 0.12, 0.0, 1.0);
  float fresnel = pow(1.0 - viewDot, 2.2);

  vec3 base = mix(uPrevColor.rgb, uNextColor.rgb, smoothstep(0.0, 1.0, progress));
  float sweep = progress * 2.65 - 1.25 + sin(time * 1.1) * 0.06;
  float waveField = centered.x + centered.y * (0.24 + uTilt * 0.2);
  float wave = exp(-pow((waveField - sweep) * 3.0, 2.0));
  float ripple = 0.5 + 0.5 * sin((waveField - sweep) * 18.0 - time * 4.0);
  float energy = wave * (0.68 + ripple * 0.32);

  float prism = sin((uv.x * 5.2 + uv.y * 2.1 + time * 0.16 + progress * 1.7) * 6.28318);
  vec3 holo = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + prism * 1.65 + time * 0.22 + uTilt * 1.4);
  float scan = 1.0 - smoothstep(0.12, 0.95, abs(waveField - sweep));
  float grain = noise(uv * uSize * 0.035 + time * 0.2) - 0.5;

  vec3 specular = mix(vec3(0.72, 0.82, 1.0), holo, 0.58);
  specular += vec3(0.32, 0.42, 0.62) * fresnel;
  specular += holo * energy * 0.72;
  specular += vec3(0.12, 0.16, 0.22) * grain;

  float edge = 1.0 - smoothstep(0.12, 1.35, radial);
  float alpha = clamp((0.12 + fresnel * 0.52 + energy * 0.48 + scan * 0.16) * edge, 0.0, 0.78);
  vec3 color = mix(base, specular, clamp(0.22 + fresnel * 0.45 + energy * 0.55, 0.0, 0.92));
  color += mix(uPrevColor.rgb, uNextColor.rgb, progress) * wave * 0.24;
  fragColor = vec4(color, alpha);
}
