shader_type spatial;
render_mode unshaded, cull_back;

// A narrow transition keeps the shadow stable as the fingers curl.
void fragment() {
    vec3 base = COLOR.rgb;
    vec3 srgb = mix(12.92 * base, 1.055 * pow(base, vec3(1.0 / 2.4)) - 0.055,
            step(vec3(0.0031308), base));
    vec3 rgb = OUTPUT_IS_SRGB ? srgb : base;
    float key = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.74, 0.52)));
    float edge = max(0.055, fwidth(key));
    float band = 1.0 - smoothstep(-0.08 - edge, -0.08 + edge, key);
    float shadow = mix(1.0 - clamp(key * 0.8 + 0.44, 0.0, 1.0), band, 0.68);
    vec3 shade = vec3(1.0) - vec3(0.19, 0.24, 0.22) * shadow;
    ALBEDO = rgb * (OUTPUT_IS_SRGB ? shade : shade * shade);
}
