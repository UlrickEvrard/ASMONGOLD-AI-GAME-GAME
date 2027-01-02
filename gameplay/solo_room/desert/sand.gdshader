shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 ochre : source_color = vec3(0.86, 0.54, 0.29);
uniform vec3 sand : source_color = vec3(0.975, 0.755, 0.43);
uniform vec3 sunlit : source_color = vec3(1.0, 0.86, 0.56);
varying vec2 ground;

void vertex() {
    ground = VERTEX.xz;
}

float hash_cell(vec2 cell) {
    vec3 p = fract(cell.xyx * vec3(0.1031, 0.1137, 0.0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float patch_value(vec2 point) {
    vec2 i = floor(point);
    vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
    float a = mix(hash_cell(i), hash_cell(i + vec2(1.0, 0.0)), f.x);
    float b = mix(hash_cell(i + vec2(0.0, 1.0)), hash_cell(i + 1.0), f.x);
    return mix(a, b, f.y);
}

void fragment() {
    // Stretch the colour patches along the wind. All distances are in metres.
    vec2 wind = vec2(dot(ground, vec2(0.94, 0.342)), dot(ground, vec2(-0.342, 0.94)));
    float drift = patch_value(wind * vec2(0.045, 0.11));
    vec2 dune = wind + vec2(0.0, 3.0 * drift);
    float streak = patch_value(dune * vec2(0.36, 1.15));
    float footprint = length(fwidth(ground));
    float value = 0.65 * drift + 0.35 * mix(streak, 0.5, smoothstep(0.25, 1.0, footprint));
    value = mix(value, 0.5, smoothstep(1.0, 6.0, footprint));
    vec3 color = mix(ochre, sand, 0.48 + 0.52 * smoothstep(0.32, 0.39, value));
    color = mix(color, sunlit, 0.43 * smoothstep(0.61, 0.68, value));

    // Fade fine wind ripples and scattered grains before they shimmer at speed.
    float detail = 1.0 - smoothstep(0.04, 0.26, footprint);
    float wave = fract(dune.y * 1.9 + streak * 0.55);
    float crest = smoothstep(0.26, 0.42, wave) * (1.0 - smoothstep(0.42, 0.55, wave));
    color = mix(color, sunlit, detail * crest * smoothstep(0.45, 0.78, streak) * 0.52);
    vec2 cell = ground * 6.0;
    float speck = hash_cell(floor(cell));
    float grain = 1.0 - smoothstep(0.09, 0.2, length((fract(cell) - 0.5) * vec2(0.73, 1.6)));
    color = mix(color, ochre, grain * step(0.84, speck) * (1.0 - smoothstep(0.015, 0.09, footprint)));
    ALBEDO = color;
    ROUGHNESS = 1.0;
}
