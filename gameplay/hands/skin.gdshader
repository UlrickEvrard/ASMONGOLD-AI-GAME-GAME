shader_type spatial;
render_mode unshaded, cull_back;

// The GLB carries the painted creases, nail beds and highlight strokes.
void fragment() {
    vec3 base = COLOR.rgb;
    vec3 srgb = mix(12.92 * base, 1.055 * pow(base, vec3(1.0 / 2.4)) - 0.055,
            step(vec3(0.0031308), base));
    vec3 rgb = OUTPUT_IS_SRGB ? srgb : base;
    float key = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.74, 0.52)));
    vec3 shade = key < -0.08 ? vec3(0.82, 0.62, 0.77) : vec3(1.0);
    if (key >= 0.42) {
        shade = vec3(1.04);
    }
    ALBEDO = srgb.b > 0.64 ? rgb : rgb * (OUTPUT_IS_SRGB ? shade : shade * shade);
}
