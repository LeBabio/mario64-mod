shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Au pied d'une chose, son ombre : un pointillé, qui se remplit de violet du côté où on peint (scripts/ombres.gd).
uniform float dedans = 0.5;       // le pied de la chose
uniform float dehors = 1.8;       // jusqu'où on peut peindre
uniform float plein = 0.0;
uniform float sens = 0.0;
uniform float force = 1.0;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - min(0.30, 0.03 * length(v.xyz) + 0.06) / max(length(v.xyz), 0.3);
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float r = length(p), a = atan(p.x, p.y);
	float R = dehors - 0.12 + 0.03 * sin(a * 7.0 + TIME * 1.7);
	float trait = smoothstep(0.075, 0.035, abs(r - R)) * step(0.42, fract(a * R * 1.4 / 3.14159 * 2.0 + TIME * 0.12));
	float cote = 0.5 + 0.5 * cos(a - sens);
	float bord = mix(dedans * 0.8, R + 0.1, plein * mix(0.55, 1.0, cote)) + 0.03 * sin(a * 9.0 - TIME * 3.0);
	float d = smoothstep(bord, bord - 0.06, r) * step(0.001, plein);
	ALBEDO = mix(vec3(0.62, 0.46, 0.92), vec3(0.20, 0.10, 0.44), d);
	ALPHA = max(trait * 0.85, d * 0.9) * force;
}
