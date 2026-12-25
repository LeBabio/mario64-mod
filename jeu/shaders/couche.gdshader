shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled;
// Une chose couchée dans son ombre (scripts/ombres.gd) : sa silhouette, à plat par terre. force : 1, avec le violet en main, elle porte.
uniform float force = 0.0;
varying vec3 q;
void vertex() {
	q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - min(0.22, 0.02 * length(v.xyz) + 0.05) / max(length(v.xyz), 0.3);      // un rien vers l'œil : les bosses du sol ne la percent pas
	POSITION = PROJECTION_MATRIX * v;
}
float onde(vec2 p) { return sin(p.x * 2.1 + sin(p.y * 1.7 + TIME * 0.7)) * sin(p.y * 2.3 + TIME * 0.5 + sin(p.x * 1.3)); }
void fragment() {
	float o = smoothstep(0.35, 0.9, onde(q.xz * 1.6));
	float raies = 0.5 + 0.5 * sin((q.x + q.z) * 9.0 + sin(q.x * 3.0) * 1.2);
	vec3 calme = mix(vec3(0.16, 0.09, 0.32), vec3(0.22, 0.13, 0.42), smoothstep(0.75, 1.0, raies));
	vec3 vive = mix(vec3(0.20, 0.10, 0.44), vec3(0.40, 0.24, 0.78), max(o, smoothstep(0.8, 1.0, raies) * 0.6));
	ALBEDO = mix(calme, vive, force);
}
