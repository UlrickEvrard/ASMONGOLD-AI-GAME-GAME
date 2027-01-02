shader_type spatial;
render_mode unshaded, cull_back;

// A single matte tint with a soft shadow on the side facing away from the key.
void fragment() {
    vec3 base = COLOR.rgb;
    vec3 srgb = mix(12.92 * base, 1.055 * pow(base, vec3(1.0 / 2.4)) - 0.055,
            step(vec3(0.0031308), base));
    vec3 rgb = OUTPUT_IS_SRGB ? srgb : base;
    float key = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.74, 0.52)));
    float shadow = 1.0 - clamp(key * 0.8 + 0.44, 0.0, 1.0);
    vec3 shade = vec3(1.0) - vec3(0.19, 0.24, 0.22) * shadow;
    ALBEDO = rgb * (OUTPUT_IS_SRGB ? shade : shade * shade);
}
