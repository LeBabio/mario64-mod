// Le moteur (Compatibility) affiche les couleurs telles quelles : tout est donc écrit et calculé en couleurs d'écran, sans conversion.
// Le coeur du jeu : quelle part de sa couleur chaque point a-t-il retrouvée ?
// Cinq pigments (jaune, bleu, vert, rouge, violet), rendus un par un au monde entier ; et des « peintures »,
// les coins repeints pour de bon par les éclats.
global uniform vec4 pal_avant;      // jaune, bleu, vert, rouge : avant la vague en cours
global uniform vec4 pal_apres;      //                            après la vague
global uniform vec4 pal_plus;       // violet avant, violet après, blanc (la Nuit Blanche), libre
global uniform vec3 couleur_centre;
global uniform float couleur_rayon;
global uniform vec4 peinture0;
global uniform vec4 peinture1;
global uniform vec4 peinture2;
global uniform vec4 peinture3;
global uniform vec4 peinture4;
global uniform vec4 peinture5;
global uniform vec4 peinture6;
global uniform vec4 peinture7;
// ce qu'Ocre a peint au sol, vu du ciel : la couleur et sa force ; la hauteur où elle est posée ; le cadre du lieu
global uniform sampler2D carte_teinte : filter_linear, repeat_disable;
global uniform sampler2D carte_haut : filter_nearest, repeat_disable;
global uniform vec4 carte_cadre;
global uniform vec4 blanc;          // ce que le Blanc a repris : direction (x, z), à partir d'où, force

float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float bande(float h, float a, float b) { return smoothstep(a - 0.018, a + 0.018, h) * (1.0 - smoothstep(b - 0.018, b + 0.018, h)); }

// la part de chaque famille dans une couleur (jaune, bleu, vert, rouge | violet), et sa part de gris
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
float goutte(vec4 p, vec3 pm, float n) { return p.w > 0.0 ? 1.0 - smoothstep(p.w - 1.6, p.w, distance(pm, p.xyz) + n) : 0.0; }

float part(vec4 pal, float pv, vec4 f, float violet, float gris) {
	float neutre = clamp(dot(pal, vec4(0.36, 0.22, 0.20, 0.14)) + pv * 0.08, 0.0, 1.0);
	return mix(dot(pal, f) + pv * violet, neutre, gris);
}
// rend (saturation, lueur du front de la vague)
vec2 couleur_ici(vec3 c, vec3 pm) {
	vec4 f; float violet, gris;
	familles(c, f, violet, gris);
	float n = bruit(pm.xz * 0.45 + pm.y * 0.3) * 4.0 + bruit(pm.xz * 1.7 + pm.yy) * 1.3 - 2.6;
	float d = distance(pm, couleur_centre) + n;
	float dedans = couleur_rayon > 0.01 ? smoothstep(couleur_rayon, couleur_rayon - 1.4, d) : 0.0;
	float s = mix(part(pal_avant, pal_plus.x, f, violet, gris), part(pal_apres, pal_plus.y, f, violet, gris), dedans);
	float bord = smoothstep(couleur_rayon - 3.4, couleur_rayon - 0.6, d) * dedans;
	n *= 0.8;
	s = max(s, goutte(peinture0, pm, n)); s = max(s, goutte(peinture1, pm, n));
	s = max(s, goutte(peinture2, pm, n)); s = max(s, goutte(peinture3, pm, n));
	s = max(s, goutte(peinture4, pm, n)); s = max(s, goutte(peinture5, pm, n));
	s = max(s, goutte(peinture6, pm, n)); s = max(s, goutte(peinture7, pm, n));
	if (blanc.w > 0.0) {
		float e = dot(pm.xz, blanc.xy) - blanc.z + n * 0.7;
		s *= 1.0 - blanc.w * smoothstep(-0.8, 0.8, e);
		bord += 0.7 * blanc.w * smoothstep(-2.2, -0.4, e) * (1.0 - smoothstep(-0.4, 0.8, e));
	}
	return vec2(clamp(s, 0.0, 1.0), bord);
}
// une image étirée, sans marches d'escalier : quatre lectures qui en valent seize (B-spline)
void lisse_poids(vec2 uv, vec2 ts, out vec4 o, out vec2 g) {
	vec2 p = uv * ts - 0.5, f = fract(p);
	p = floor(p);
	vec2 q = 1.0 - f, w0 = q * q * q / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w2 = 1.0 - w0 - w1 - w3;
	g = w2 + w3;
	o = vec4((p - 0.5 + w1 / (w0 + w1)) / ts, (p + 1.5 + w3 / g) / ts);
}
// la peinture d'Ocre. Une couleur grise dans la carte, c'est l'ocre : elle rend aux choses leur vraie couleur.
void trace_ici(inout vec3 c, vec3 pm, vec3 n, inout vec2 s) {
	if (carte_cadre.z <= carte_cadre.x || n.y < 0.25) return;
	vec2 u = (pm.xz - carte_cadre.xy) / (carte_cadre.zw - carte_cadre.xy);
	if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) return;
	vec4 t = texture(carte_teinte, u);
	if (t.a <= 0.02) return;
	vec4 o; vec2 g;
	lisse_poids(u, vec2(textureSize(carte_teinte, 0)), o, g);
	vec4 b = mix(mix(textureLod(carte_teinte, o.xy, 0.0), textureLod(carte_teinte, o.zy, 0.0), g.x),
		mix(textureLod(carte_teinte, o.xw, 0.0), textureLod(carte_teinte, o.zw, 0.0), g.x), g.y);
	t = vec4(b.rgb / max(b.a, 0.02) * b.a + t.rgb * (1.0 - b.a), b.a);
	float f = smoothstep(0.38, 0.46, t.a + 0.16 * (bruit(pm.xz * 2.6) - 0.5) + 0.07 * (bruit(pm.xz * 9.0) - 0.5));
	if (f <= 0.0) return;
	float y = texture(carte_haut, u).r * 100.0 - 30.0;
	f *= 1.0 - smoothstep(0.9, 1.3, abs(pm.y - y));
	float mx = max(t.r, max(t.g, t.b)), mn = min(t.r, min(t.g, t.b));
	float k = smoothstep(0.12, 0.35, (mx - mn) / max(mx, 0.01));
	float bord = f * (1.0 - smoothstep(0.50, 0.62, t.a));
	vec3 coul = t.rgb * (0.90 + 0.22 * bruit(pm.xz * vec2(2.0, 7.0))) * (1.0 - 0.26 * bord);
	c = mix(c, mix(coul, coul * (0.45 + 1.1 * dot(c, vec3(0.35, 0.5, 0.15))), 0.35), f * k * 0.90);
	s.x = max(s.x, f);
	s.y += f * k * 0.16 * step(0.55, t.g) * step(t.b, 0.4);      // le jaune éclaire un peu
}
// le même objet, au crayon sur du papier
vec3 au_crayon(vec3 c, float trait) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 p = mix(vec3(0.40, 0.36, 0.35), vec3(0.92, 0.87, 0.77), smoothstep(0.08, 0.80, l));
	return p * (1.0 - 0.6 * trait);
}
float hachures(vec2 e, float t, float crayon) {
	float a = smoothstep(0.30, 0.70, abs(fract((e.x + e.y) / 6.5) - 0.5) * 2.0);
	float b = smoothstep(0.30, 0.70, abs(fract((e.x - e.y) / 6.5) - 0.5) * 2.0);
	float h = mix(1.0, 0.70 + 0.30 * a, 1.0 - smoothstep(0.30, 0.62, t));
	h *= mix(1.0, 0.74 + 0.26 * b, 1.0 - smoothstep(0.08, 0.30, t));
	return mix(1.0, h, crayon);
}
