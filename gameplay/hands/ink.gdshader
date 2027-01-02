shader_type spatial;
render_mode unshaded, cull_front;

uniform vec3 ink : source_color = vec3(0.14, 0.065, 0.13);

void vertex() {
    VERTEX += NORMAL * 0.00125;
}

void fragment() {
    ALBEDO = ink;
}
