// La roue des couleurs, et ce qu'on en a retrouvé : une chose ne montre que les pigments qu'Ocre a déjà. (Le jumeau, côté jeu : Jeu.connue)
global uniform vec4 pal_avant;      // jaune, bleu, vert, rouge : avant la vague en cours
global uniform vec4 pal_apres;      //                            après la vague
global uniform vec4 pal_plus;       // violet avant, violet après, blanc (la Nuit Blanche), libre
float bande(float h, float a, float b) { return smoothstep(a - 0.018, a + 0.018, h) * (1.0 - smoothstep(b - 0.018, b + 0.018, h)); }

// la part de chaque famille dans une couleur (jaune, bleu, vert, rouge | violet), et sa part de gris
float ton_de(vec3 s) {                 // sa place sur la roue (0 rouge, 0,12 jaune, 0,33 vert, 0,6 bleu)
	float mx = max(s.r, max(s.g, s.b)), d = mx - min(s.r, min(s.g, s.b));
	if (d <= 0.0001) return 0.0;
	return fract((mx == s.r ? (s.g - s.b) / d : mx == s.g ? 2.0 + (s.b - s.r) / d : 4.0 + (s.r - s.g) / d) / 6.0 + 1.0);
}
// un brun, un orangé, une peau : du jaune avec du rouge dedans. Tant que le rouge manque, il n'en reste qu'un jaune pâle
vec3 sans_rouge(vec3 c, float r) {
	float h = ton_de(c);
	float m = (1.0 - smoothstep(0.078, 0.118, h)) * (1.0 - r);
	if (m <= 0.0) return c;
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	return mix(c, l * mix(vec3(1.05, 1.0, 0.92), vec3(1.19, 1.02, 0.55), 0.22 + 0.50 * smoothstep(0.02, 0.115, h)), m);
}
void familles(vec3 c, out vec4 f, out float violet, out float gris) {
	vec3 s = max(c, vec3(0.0));
	float mx = max(s.r, max(s.g, s.b)), mn = min(s.r, min(s.g, s.b));
	float d = mx - mn;
	float h = 0.0;
	if (d > 0.0001) {
		if (mx == s.r) h = (s.g - s.b) / d;
		else if (mx == s.g) h = 2.0 + (s.b - s.r) / d;
		else h = 4.0 + (s.r - s.g) / d;
		h = fract(h / 6.0 + 1.0);
	}
	gris = 1.0 - smoothstep(0.07, 0.20, d / max(mx, 0.001));
	f = vec4(bande(h, 0.040, 0.185), bande(h, 0.455, 0.690), bande(h, 0.185, 0.455), 0.0);
	violet = bande(h, 0.690, 0.915);
	f.w = max(0.0, 1.0 - f.x - f.y - f.z - violet);
}
float part(vec4 pal, float pv, vec4 f, float violet, float gris) {
	float neutre = clamp(dot(pal, vec4(0.36, 0.22, 0.20, 0.14)) + pv * 0.08, 0.0, 1.0);
	return mix(dot(pal, f) + pv * violet, neutre, gris);
}
// une couleur telle qu'on la voit aujourd'hui : grise, tant qu'il lui manque son pigment (le ciel, les menus, les lueurs)
vec3 connu(vec3 c) {
	vec4 pal = mix(pal_avant, pal_apres, clamp(pal_plus.w, 0.0, 1.0));
	float v = mix(pal_plus.x, pal_plus.y, clamp(pal_plus.w, 0.0, 1.0));
	if (min(min(pal.x, pal.y), min(min(pal.z, pal.w), v)) > 0.999) return c;
	vec4 f; float violet, gris;
	familles(c, f, violet, gris);
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	return mix(l * vec3(1.03, 0.995, 0.96), mix(sans_rouge(c, pal.w), c, gris), clamp(part(pal, v, f, violet, gris), 0.0, 1.0));
}
