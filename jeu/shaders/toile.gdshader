shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D image : source_color, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float onde = 0.0;
uniform vec2 point = vec2(0.5);
uniform float jour = 1.0;           // une toile dans la nuit (ouverture.gd)
void fragment() {
	vec2 d = UV - point;
	float r = length(d);
	float o = sin(r * 26.0 - TIME * 7.0) * exp(-r * 2.5) * (0.004 + onde * 0.05);
	vec3 c = texture(image, clamp(UV + normalize(d + 0.0001) * o, 0.0, 1.0)).rgb;
	ALBEDO = c * mix(vec3(1.0), teinte, 0.75 * float(teinte != vec3(1.0))) * mix(vec3(0.16, 0.20, 0.44), vec3(1.0), jour);
}
