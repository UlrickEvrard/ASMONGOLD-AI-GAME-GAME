shader_type spatial;
render_mode unshaded, cull_disabled;

// The mesh stores its own ink and painted highlights in linear RGB.
uniform bool outline = false;
uniform vec3 key_direction = vec3(-0.49, 0.79, -0.37);
uniform float shadow_strength : hint_range(0.0, 1.0, 0.01) = 0.7;
uniform float edge_softness : hint_range(0.0, 0.12, 0.001) = 0.014;

vec3 display_value(vec3 v) {
    return mix(12.92 * v, 1.055 * pow(max(v, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), v));
}

void fragment() {
    if (outline && !FRONT_FACING) {
        discard;
    }
    vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
    float d = dot(n, normalize(key_direction + vec3(0.00001)));
    float w = max(edge_softness, min(0.055, fwidth(d)*0.55)) + 0.0001;
    float mid = smoothstep(-0.27-w, -0.27+w, d);
    float sun = smoothstep(0.17-w, 0.17+w, d);
    vec3 tone = mix(vec3(0.54, 0.34, 0.36),vec3(0.8, 0.67, 0.65),mid);
    tone = mix(tone,vec3(1.0),sun);
    vec3 pigment = COLOR.rgb;
    // Keep the ink stable. Tint only the warm orange body panels.
    float paint = step(0.15, pigment.r - pigment.b);
    vec3 rgb = pigment * mix(vec3(1.0),tone,shadow_strength * paint);
    ALBEDO = OUTPUT_IS_SRGB ? display_value(rgb) : rgb;
}
