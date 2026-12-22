shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 encre : source_color = vec3(0.12, 0.09, 0.16);
uniform float trait = 0.018;
void vertex() { VERTEX += NORMAL * trait; }
void fragment() { ALBEDO = encre; }
