shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float opacity : hint_range(0.0, 1.0) = 0.64;
uniform float opening : hint_range(0.0, 1.0) = 0.0;
varying float height;

void vertex() {
    height = VERTEX.y;
}

void fragment() {
    // Upper edge of the moving window in model space.
    if (opening > 0.0 && height > mix(1.278, 0.926, opening)) {
        discard;
    }
    vec3 rgb = COLOR.rgb;
    vec3 srgb = mix(12.92 * rgb, 1.055 * pow(max(rgb, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), rgb));
    ALBEDO = OUTPUT_IS_SRGB ? srgb : rgb;
    ALPHA = opacity;
}
