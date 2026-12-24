shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// un pli qui court sur la feuille, en rond : une crête de papier, un côté clair, un côté à l'ombre
uniform float rayon = 1.0;
uniform float haut = 0.6;
varying float k;
varying vec3 pm;
void vertex() {
	k = UV.x;                                     // -1 dedans, 0 la crête, 1 dehors
	vec2 d = normalize(VERTEX.xz);
	float c_ = cos(k * 1.5708);
	VERTEX = vec3(d.x * (rayon + k * 0.72), c_ * c_ * haut, d.y * (rayon + k * 0.72));
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = smoothstep(0.30, 0.70, abs(fract((pm.x - pm.z) * 3.0) - 0.5) * 2.0);
	float o = smoothstep(0.15, -0.35, k) * smoothstep(-1.0, -0.7, k);                  // le creux de la vague est à l'ombre
	vec3 c = mix(vec3(0.985, 0.965, 0.91), vec3(0.74, 0.70, 0.64) * (0.90 + 0.12 * h), o);
	c = mix(c, vec3(0.30, 0.28, 0.27), smoothstep(0.045, 0.015, abs(k + 0.06)) * smoothstep(0.1, 0.4, haut));
	ALBEDO = vec3(0.0);
	EMISSION = c;
	ROUGHNESS = 1.0;
}
