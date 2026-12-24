shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "roue.gdshaderinc"
// Sous l'eau : les rais du soleil. Des rubans qui pendent de la surface, chacun à sa place dans le lac.
uniform float force = 0.0;
uniform float niveau = 0.0;
varying vec3 pm;
varying float graine;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	graine = fract(sin(dot(floor(o.xz * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 v = CAMERA_POSITION_WORLD - o;
	vec2 d = normalize(v.xz + vec2(0.0001));
	float l = 0.35 + 0.75 * graine;
	vec3 p = o + vec3(d.y, 0.0, -d.x) * VERTEX.x * l * (1.0 + 0.9 * (0.5 - VERTEX.y)) + vec3(-0.42, 0.0, 0.30) * (0.5 - VERTEX.y) * 9.0;
	p.y = niveau - (0.5 - VERTEX.y) * 11.0;
	pm = p;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	float loin = distance(pm, CAMERA_POSITION_WORLD);
	float a = smoothstep(0.0, 0.42, UV.x) * smoothstep(1.0, 0.58, UV.x) * pow(1.0 - UV.y, 1.5);
	a *= 0.55 + 0.45 * sin(TIME * (0.5 + 0.6 * graine) + graine * 40.0);
	a *= smoothstep(1.5, 5.0, loin) * (1.0 - smoothstep(14.0, 24.0, loin));
	ALBEDO = vec3(0.62, 0.92, 1.0);
	ALBEDO = connu(ALBEDO);
	ALPHA = a * 0.17 * force;
}
