shader_type spatial;
render_mode unshaded, cull_front;

// Keep the outline fine even when the fingers move close to the camera.
uniform float width_pixels : hint_range(0.0, 3.0, 0.05) = 1.0;
uniform vec3 ink : source_color = vec3(0.38, 0.20, 0.19);

void vertex() {
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    vec2 direction = (MODELVIEW_NORMAL_MATRIX * NORMAL).xy;
    direction /= max(length(direction), 0.25);
    float pixels = width_pixels * clamp(VIEWPORT_SIZE.y / 720.0, 1.0, 2.0);
    clip.xy += direction * (2.0 * pixels / VIEWPORT_SIZE) * clip.w;
    POSITION = clip;
}

void fragment() {
    ALBEDO = ink;
}
