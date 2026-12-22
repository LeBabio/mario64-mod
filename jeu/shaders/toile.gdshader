shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D image : source_color, filter_linear_mipmap;
uniform float onde = 0.0;
uniform vec2 point = vec2(0.5);
void fragment() {
	vec2 d = UV - point;
	float r = length(d);
	float o = sin(r * 26.0 - TIME * 7.0) * exp(-r * 2.5) * (0.004 + onde * 0.05);
	ALBEDO = texture(image, clamp(UV + normalize(d + 0.0001) * o, 0.0, 1.0)).rgb * 1.02;
}
