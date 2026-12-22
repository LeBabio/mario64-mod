shader_type spatial;
render_mode unshaded;
uniform float pris = 0.0;
varying vec3 o;
void vertex() { o = VERTEX; }
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float f = dot(n, normalize(vec3(0.4, 0.8, 0.5))) * 0.5 + 0.5;
	vec3 arc = 0.58 + 0.42 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + o.y * 0.5 + f * 0.55 + TIME * 0.22));
	ALBEDO = mix(arc * (0.6 + 0.65 * f) + pow(f, 9.0) * 0.6, vec3(0.62, 0.7, 0.86) * (0.5 + 0.6 * f), pris);
}
