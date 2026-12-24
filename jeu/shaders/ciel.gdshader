shader_type sky;
#include "roue.gdshaderinc"
global uniform vec4 couche;
uniform float nuit = 0.0;
uniform float soir = 0.0;          // le soir du banc d'Olive (scripts/chantiers.gd)
uniform float lac = 0.0;          // le Reflet : 1 le matin, 2 le soir
uniform float peint = 0.0;       // la Nuit étoilée
uniform float reve = 0.0;        // la nuit du rêve : mauve, rose à l'horizon, pleine d'étoiles
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float nues(vec2 p) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * bruit(p); p = p * 2.03 + 17.0; a *= 0.5; }
	return s;
}
// Sépia : du papier et des nuages au crayon ; un soir qui ne finit pas ; et du blanc
vec3 ciel_couche(float q, float y, float n, float au_soleil) {
	float m = smoothstep(0.50, 0.60, n) * smoothstep(0.02, 0.22, abs(y));
	if (q < 1.5) {
		float trait = (1.0 - smoothstep(0.0, 0.012, abs(n - 0.55))) * smoothstep(0.05, 0.25, abs(y));
		return mix(vec3(0.93, 0.875, 0.76), vec3(0.45, 0.38, 0.33), trait * 0.6);
	}
	if (q < 2.5) {
		vec3 c = mix(vec3(1.0, 0.80, 0.48), vec3(0.93, 0.56, 0.34), smoothstep(-0.02, 0.28, y));
		c = mix(c, vec3(0.55, 0.36, 0.44), smoothstep(0.22, 0.85, y));
		c = mix(c, vec3(0.90, 0.62, 0.40), smoothstep(0.0, -0.4, y));
		c += vec3(1.0, 0.70, 0.30) * (0.7 * smoothstep(0.9975, 0.9985, au_soleil) + 0.40 * pow(au_soleil, 12.0));
		return mix(c, mix(vec3(1.0, 0.86, 0.66), vec3(0.80, 0.50, 0.46), smoothstep(0.52, 0.72, n)), m * 0.85);
	}
	return mix(vec3(0.985, 0.98, 0.965), vec3(0.90, 0.915, 0.945), 0.55 * m + 0.35 * smoothstep(0.1, 0.9, y));
}
// la première page : le papier, une bande de bleu tout en haut, et un soleil dans le coin
float traits_cire(vec2 q) { return bruit(vec2(q.x * 0.6, q.y * 5.5)) * 0.62 + bruit(vec2(q.x * 1.9, q.y * 15.0)) * 0.38; }
vec3 ciel_enfant(vec3 d) {
	vec3 papier = vec3(0.985, 0.965, 0.905);
	vec3 c = papier;
	vec2 a = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0))) * 6.0;
	float s = traits_cire(vec2(a.x * 0.96 + a.y * 0.28, a.y * 0.96 - a.x * 0.28) * 1.6) + 0.22 * (bruit(a * 26.0) - 0.5);
	float bord = 3.55 + 0.32 * sin(a.x * 1.1) + 0.22 * sin(a.x * 2.7 + 1.0) + 0.5 * (bruit(vec2(a.x * 5.0, 0.0)) - 0.5);
	c = mix(c, vec3(0.42, 0.70, 0.93), smoothstep(bord - 0.12, bord + 0.12, a.y) * smoothstep(0.24, 0.46, s) * 0.92);
	vec2 o = a - vec2(2.75, 2.75);
	float r = length(o), t = atan(o.y, o.x);
	float rd = 0.86 + 0.03 * sin(t * 5.0) + 0.02 * sin(t * 11.0);
	vec3 jaune = mix(papier, vec3(1.0, 0.80, 0.16), mix(0.60, 1.0, smoothstep(0.22, 0.44, traits_cire(vec2(o.x + o.y, o.y - o.x) * 2.2))));
	c = mix(c, jaune, smoothstep(rd, rd - 0.05, r));
	float u = fract(t / TAU * 13.0) - 0.5;
	float l = 1.75 + 0.35 * sin(floor(t / TAU * 13.0) * 2.3);
	float rayon = smoothstep(0.075, 0.045, abs(u + 0.10 * sin(r * 3.0)) * TAU / 13.0 * r) * smoothstep(1.08, 1.14, r) * smoothstep(l, l - 0.06, r);
	c = mix(c, vec3(0.98, 0.70, 0.12), rayon * (0.65 + 0.5 * bruit(a * 24.0)));
	float oeil = min(length(o - vec2(-0.27, 0.14)), length(o - vec2(0.27, 0.16)));
	float rire = abs(length(o - vec2(0.0, 0.02)) - 0.46) + step(-0.10, o.y) * 9.0;
	c = mix(c, vec3(0.42, 0.24, 0.16), smoothstep(0.075, 0.05, oeil) + smoothstep(0.045, 0.02, rire));
	return c;
}
// le lac : un matin de pêche et de turquoise ; un soir d'orange, de mauve et de premières étoiles
vec3 ciel_lac(vec3 d, float y, float n, float m, float au_soleil, float ombre) {
	if (lac < 1.5) {
		vec3 c = mix(vec3(1.0, 0.83, 0.70), vec3(1.0, 0.93, 0.80), smoothstep(-0.02, 0.10, y));
		c = mix(c, vec3(0.66, 0.89, 0.90), smoothstep(0.06, 0.34, y));
		c = mix(c, vec3(0.38, 0.72, 0.90), smoothstep(0.30, 0.95, y));
		c += vec3(1.0, 0.85, 0.55) * (0.9 * smoothstep(0.9990, 0.9994, au_soleil) + 0.32 * pow(au_soleil, 18.0));
		return mix(c, mix(vec3(1.0, 0.95, 0.90), vec3(0.99, 0.74, 0.70), ombre), m * 0.90);
	}
	vec3 c = mix(vec3(1.0, 0.62, 0.42), vec3(0.93, 0.45, 0.55), smoothstep(-0.02, 0.14, y));
	c = mix(c, vec3(0.50, 0.32, 0.66), smoothstep(0.10, 0.36, y));
	c = mix(c, vec3(0.14, 0.14, 0.40), smoothstep(0.30, 0.90, y));
	c = mix(c, mix(vec3(0.98, 0.62, 0.58), vec3(0.40, 0.30, 0.62), smoothstep(0.05, 0.45, y)), m * 0.75);
	vec2 e = floor(d.xz / (abs(y) + 0.3) * 80.0);
	c += step(0.9935, h2(e)) * (1.0 - m) * smoothstep(0.16, 0.42, y) * (0.5 + 0.5 * h2(e + 3.0));
	vec3 lu = normalize(vec3(-0.45, 0.52, -0.72));         // un croissant de lune, au nord
	float l = distance(d, lu), l2 = distance(d, normalize(lu + vec3(0.040, 0.022, 0.0)));
	c = mix(c, vec3(1.0, 0.95, 0.80), smoothstep(0.066, 0.062, l) * smoothstep(0.056, 0.061, l2));
	return c + vec3(1.0, 0.90, 0.65) * 0.16 * pow(max(0.0, dot(d, lu)), 60.0);
}
// la Nuit étoilée : de grands coups de brosse qui tournent. p : où l'on regarde (à plat) ; chaque tourbillon entraîne la peinture autour de lui
vec4 tourbillon(int i) {                                    // direction (à plat), rayon, sens
	if (i == 0) return vec4(-1.15, 0.62, 0.62, 1.0);
	if (i == 1) return vec4(0.35, 0.98, 0.50, -1.0);
	if (i == 2) return vec4(1.75, 0.50, 0.58, 1.0);
	if (i == 3) return vec4(-2.55, 0.95, 0.66, -1.0);
	if (i == 4) return vec4(2.95, 0.30, 0.50, 1.0);
	if (i == 5) return vec4(-0.35, 0.22, 0.34, -1.0);
	return vec4(0.95, -0.25, 0.46, 1.0);
}
float bruit_tour(vec2 p, float per) {                       // le même bruit, qui se referme sur lui-même au bout d'un tour
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float y0 = mod(i.y, per), y1 = mod(i.y + 1.0, per);
	return mix(mix(h2(vec2(i.x, y0)), h2(vec2(i.x + 1.0, y0)), f.x), mix(h2(vec2(i.x, y1)), h2(vec2(i.x + 1.0, y1)), f.x), f.y);
}
float brosse(float x, float tour, float k, float n) {        // des coups de pinceau le long du courant : x en travers ; tour, le long (un tour : 1) ; n coups par tour
	float a = bruit_tour(vec2(x * k, tour * n), n);
	float b = bruit_tour(vec2(x * k * 2.7 + 9.0, tour * floor(n * 2.3)), floor(n * 2.3));
	return a * 0.66 + b * 0.34;
}
vec3 ciel_peint(vec3 d) {
	vec2 p = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
	float cw = cos(p.y);
	float tr = p.y * 1.0 + 0.16 * sin(p.x * 2.0 + 0.6) + 0.07 * sin(p.x * 5.0 - 1.0);      // en travers du courant
	float lo = p.x / TAU + TIME * 0.0012;                                                           // le long
	float eclaire = 0.0, coeur = 0.0;
	vec4 v = vec4(0.0);                                                                             // le tourbillon où l'on est : en travers, le tour, la taille, combien
	for (int i = 0; i < 7; i++) {
		vec4 w = tourbillon(i);
		vec2 o = vec2((mod(p.x - w.x + PI, TAU) - PI) * cos(w.y), p.y - w.y);
		float r = length(o) / w.z;
		float f = smoothstep(1.0, 0.55, r);
		float a = atan(o.y, o.x) * w.w + r * 4.2 - TIME * 0.05;          // des spirales : le trait s'enroule vers le milieu
		tr = mix(tr, r * w.z + 0.055 * sin(a * 2.0), f);
		if (f > v.w) v = vec4(r * w.z + 0.055 * sin(a * 2.0), a / TAU, w.z * max(r, 0.25), f);
		eclaire += smoothstep(0.75, 0.0, r) * (0.55 + 0.45 * sin(a * 2.0 + r * 9.0)) * f;
		coeur = max(coeur, smoothstep(0.24, 0.10, r + 0.015 * sin(a * 3.0)));      // au milieu, une boule de lumière
	}
	float s = brosse(tr, lo, 26.0, 34.0);
	float g = brosse(tr + 3.0, lo, 9.0, 11.0);
	if (v.w > 0.0) {
		s = mix(s, brosse(v.x, v.y, 26.0, 9.0), v.w);
		g = mix(g, brosse(v.x + 3.0, v.y, 9.0, 4.0), v.w);
	}
	float h = smoothstep(-0.9, 1.2, p.y);
	vec3 c = mix(vec3(0.10, 0.20, 0.50), vec3(0.045, 0.075, 0.30), smoothstep(-0.2, 1.1, p.y));
	c = mix(c, vec3(0.13, 0.33, 0.66), smoothstep(0.42, 0.68, g) * 0.85);
	c = mix(c, vec3(0.20, 0.55, 0.78), smoothstep(0.56, 0.72, s) * 0.75);
	c = mix(c, vec3(0.62, 0.86, 0.90), smoothstep(0.68, 0.80, s) * smoothstep(0.38, 0.62, g) * 0.75);
	c = mix(c, vec3(0.03, 0.045, 0.20), smoothstep(0.36, 0.22, s) * 0.80);
	c = mix(c, vec3(0.99, 0.86, 0.50), clamp(eclaire, 0.0, 1.0) * smoothstep(0.40, 0.72, s) * 0.62);
	c = mix(c, mix(vec3(0.99, 0.80, 0.40), vec3(1.0, 0.95, 0.74), smoothstep(0.4, 1.0, coeur)), coeur * 0.92);
	// tout en bas, la lueur d'une ville qui dort
	float bas = smoothstep(-0.05, -0.75, p.y);
	c = mix(c, mix(vec3(0.16, 0.13, 0.42), vec3(0.42, 0.26, 0.52), brosse(tr * 0.8, lo, 14.0, 18.0)), bas * 0.75);
	// de petites étoiles, chacune dans son rond de peinture
	vec2 e = vec2(p.x * 3.2, p.y * 3.6);
	vec2 ce = floor(e);
	vec2 co = ce + 0.25 + 0.5 * vec2(h2(ce + 1.7), h2(ce + 8.3));
	float re = length((e - co) * vec2(cw, 0.9));
	float gr = 0.10 + 0.13 * h2(ce + 4.1);
	float la = step(0.45, h2(ce)) * smoothstep(-0.65, -0.35, p.y);
	float ang = atan(e.y - co.y, e.x - co.x);
	float rond = (0.5 + 0.5 * sin(re / gr * 17.0 + 0.7 * sin(ang * 3.0))) * smoothstep(gr * 1.45, gr * 0.5, re) * (0.65 + 0.35 * bruit(vec2(ang * 3.0, re * 30.0)));
	c = mix(c, vec3(1.0, 0.86, 0.48), la * rond * 0.62);
	c = mix(c, vec3(1.0, 0.97, 0.84), la * smoothstep(gr * 0.42, gr * 0.24, re));
	return c;
}
void sky() {
	vec4 pal = mix(pal_avant, pal_apres, pal_plus.w);
	vec3 d = EYEDIR;
	float y = clamp(d.y, -1.0, 1.0);
	vec3 so = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	float au_soleil = max(0.0, dot(d, so));
	// le papier nu ; puis l'or du jaune ; puis le bleu
	vec3 papier = vec3(0.955, 0.92, 0.84);
	vec3 or_ = mix(mix(vec3(1.0, 0.885, 0.50), vec3(1.0, 0.72, 0.36), pal.w), mix(vec3(0.98, 0.945, 0.79), vec3(0.98, 0.90, 0.72), pal.w), smoothstep(-0.05, 0.45, y));      // du jaune tout seul ; l'orangé viendra avec le rouge
	vec3 bleu = mix(vec3(0.76, 0.90, 0.97), vec3(0.28, 0.58, 0.92), smoothstep(-0.02, 0.62, y));
	bleu = mix(bleu, mix(vec3(0.99, 0.945, 0.76), vec3(1.0, 0.90, 0.74), pal.w), (1.0 - smoothstep(-0.04, 0.16, abs(y))) * 0.75 * pal.x);
	bleu = mix(bleu, vec3(0.52, 0.72, 0.90), smoothstep(0.0, -0.35, y));
	vec3 c = mix(papier, or_, pal.x * 0.85);
	c = mix(c, bleu, pal.y);
	c += vec3(1.0, 0.80, 0.45) * (smoothstep(0.9990, 0.9994, au_soleil) + 0.35 * pow(au_soleil, 24.0)) * pal.x * (1.0 - nuit);
	vec2 p = d.xz / (abs(y) + 0.16) * 1.1;
	float n = nues(p * vec2(0.8, 1.7) + TIME * 0.012);
	float m = smoothstep(y < 0.0 ? 0.36 : 0.50, y < 0.0 ? 0.50 : 0.60, n) * smoothstep(0.02, 0.22, abs(y));
	float ombre = smoothstep(0.56, 0.74, n);
	if (lac > 0.5) c = mix(papier, ciel_lac(d, y, n, m, au_soleil, ombre), max(pal.x, pal.y));
	vec3 nuage = mix(vec3(1.0, 0.97, 0.92), mix(vec3(0.88, 0.82, 0.74), vec3(0.78, 0.80, 0.93), pal.y), ombre);
	// au crayon : seulement le contour des nuages
	float trait = (1.0 - smoothstep(0.0, 0.012, abs(n - 0.55))) * smoothstep(0.05, 0.25, abs(y));
	float vif = max(pal.x, pal.y);
	if (lac < 0.5) c = mix(c, nuage, m * mix(0.35, 0.92, vif));
	if (soir > 0.0) {
		vec3 s = mix(vec3(1.0, 0.74, 0.44), vec3(0.97, 0.52, 0.48), smoothstep(-0.02, 0.17, y));
		s = mix(s, vec3(0.58, 0.40, 0.68), smoothstep(0.12, 0.42, y));
		s = mix(s, vec3(0.25, 0.27, 0.56), smoothstep(0.36, 0.95, y));
		s += vec3(1.0, 0.78, 0.40) * (smoothstep(0.9975, 0.9983, au_soleil) + 0.38 * pow(au_soleil, 14.0));
		s = mix(s, mix(vec3(1.0, 0.76, 0.56), vec3(0.62, 0.42, 0.62), smoothstep(0.05, 0.5, y)), m * 0.80);
		c = mix(c, s, soir);
	}
	c = mix(c, vec3(0.45, 0.40, 0.38), trait * 0.55 * (1.0 - vif));
	vec3 nu = mix(vec3(0.10, 0.12, 0.30), vec3(0.03, 0.04, 0.16), smoothstep(-0.1, 0.6, y));
	nu = mix(nu, vec3(0.16, 0.18, 0.36), m * 0.7);
	vec2 e = floor(d.xz / (abs(y) + 0.3) * 90.0);
	vec3 re = mix(vec3(0.86, 0.60, 0.80), vec3(0.42, 0.33, 0.72), smoothstep(-0.10, 0.22, y));
	re = mix(re, vec3(0.13, 0.11, 0.36), smoothstep(0.15, 0.85, y));
	re = mix(re, vec3(0.50, 0.42, 0.78), smoothstep(-0.05, -0.5, y));
	re = mix(re, mix(vec3(0.98, 0.78, 0.88), vec3(0.62, 0.52, 0.88), smoothstep(0.0, 0.5, y)), m * 0.42);
	nu = mix(nu, re, reve);
	nu += step(0.9965 - 0.004 * reve, h2(e)) * (1.0 - m) * smoothstep(0.05, 0.3, y);
	COLOR = mix(c, nu, nuit);
	if (peint > 0.0) COLOR = mix(COLOR, ciel_peint(d), peint);
	if (couche.y > 3.5) COLOR = ciel_enfant(d);
	else if (couche.y < 0.5) COLOR = connu(COLOR);          // le soir, la nuit, les nuages : rien de ce qu'on n'a pas retrouvé
	else COLOR = mix(ciel_couche(couche.x, y, n, au_soleil), ciel_couche(couche.y, y, n, au_soleil), clamp(couche.w, 0.0, 1.0));
}
