shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// L'eau d'un bassin où deux couleurs arrivent chacune de leur côté, tournent, puis n'en font plus qu'une.
uniform vec3 ca;                    // à gauche (-x)
uniform vec3 cb;                    // à droite
uniform vec3 cm;                    // le mélange
uniform float qa = 0.0;
uniform float qb = 0.0;
uniform float tour = 0.0;           // combien ça tourne
uniform float mele = 0.0;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p);
	float a = tour * 5.0 * (1.15 - 0.55 * r);
	vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	float o = sin(q.y * 6.0 + TIME * 1.6) * 0.05 + sin(q.y * 13.0 - TIME * 2.1) * 0.02;
	float cote = smoothstep(-0.03, 0.03, q.x + o);
	vec3 sec = vec3(0.80, 0.77, 0.70);
	float da = 1.0 - smoothstep(qa * 2.1 - 0.12, qa * 2.1, distance(p, vec2(-1.0, 0.0)) + o);
	float db = 1.0 - smoothstep(qb * 2.1 - 0.12, qb * 2.1, distance(p, vec2(1.0, 0.0)) + o);
	vec3 A = mix(sec, ca, da), B = mix(sec, cb, db);
	if (da > 0.5 && db < 0.5) B = mix(sec, ca, da);
	if (db > 0.5 && da < 0.5) A = mix(sec, cb, db);
	vec3 c = mix(A, B, cote);
	c = mix(c, cm, mele);
	float plein = max(max(da, db), mele);
	float v = sin(r * 26.0 - TIME * 3.0 + sin(atan(q.y, q.x) * 3.0)) * 0.5 + 0.5;
	c += plein * 0.10 * smoothstep(0.78, 0.95, v) * (1.0 - 0.5 * r);
	c = mix(c, vec3(1.0), plein * 0.55 * smoothstep(0.93, 0.975, r + 0.02 * sin(atan(p.y, p.x) * 9.0 + TIME * 2.0)));
	ALBEDO = c;
}
