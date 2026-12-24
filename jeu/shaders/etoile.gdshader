shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Une étoile de la Nuit étoilée : une petite étoile dodue, et des ronds de peinture qui tournent autour. Toujours de face.
uniform float vif = 1.0;            // 0 : éteinte
uniform float vise = 0.0;           // Ocre peut l'attraper
uniform float graine = 0.0;
uniform float dore = 0.0;           // reliée
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * 0.5 + graine * 7.0;
	// l'étoile, cinq branches rondes
	float b = a + 0.12 * sin(TIME * 1.4 + graine * 5.0);
	float bord = 0.265 * (1.0 + 0.30 * cos(5.0 * (b - PI * 0.5))) * (1.0 + 0.10 * vise * sin(TIME * 9.0) + 0.10 * vise);
	float coeur = smoothstep(bord + 0.02, bord - 0.02, r);
	// les ronds : des touches courtes, chacune à son pas
	float k = floor(r * 9.0 + 0.15 * sin(a * 3.0 + t));
	float q = bruit(vec2((a + t * (0.5 - 0.08 * k) * (mod(k, 2.0) * 2.0 - 1.0)) * (1.2 + k * 0.55), k * 3.7 + graine));
	float trait = smoothstep(0.30, 0.48, q) * smoothstep(0.5, 0.36, abs(fract(r * 9.0 + 0.15 * sin(a * 3.0 + t)) - 0.5));
	float loin = smoothstep(1.0, 0.45, r) * smoothstep(0.26, 0.34, r);
	vec3 or_ = mix(vec3(1.0, 0.93, 0.62), vec3(1.0, 0.72, 0.22), smoothstep(0.25, 0.85, r));
	or_ = mix(or_, vec3(0.62, 0.85, 1.0), (1.0 - dore) * smoothstep(0.45, 0.95, r) * 0.7);
	vec3 c = mix(or_, vec3(1.0, 0.985, 0.90), coeur);
	float ombre = smoothstep(bord + 0.075, bord + 0.02, r) * (1.0 - coeur);
	c = mix(c, vec3(0.86, 0.45, 0.10), ombre * 0.75);
	float al = max(max(coeur, ombre * 0.85), trait * loin * (0.66 + 0.34 * vise));
	al = max(al, 0.20 * smoothstep(0.95, 0.2, r));
	// éteinte : une étoile de cendre bleue, sans ronds
	vec3 ce = mix(vec3(0.30, 0.36, 0.66), vec3(0.16, 0.20, 0.44), ombre);
	ALBEDO = mix(ce, c, vif);
	ALPHA = mix(max(coeur, ombre * 0.8) * 0.88, al, vif);
}
