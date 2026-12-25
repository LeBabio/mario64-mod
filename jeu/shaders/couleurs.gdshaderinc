// Le moteur (Compatibility) affiche les couleurs telles quelles : tout est donc écrit et calculé en couleurs d'écran, sans conversion.
// Le coeur du jeu : quelle part de sa couleur chaque point a-t-il retrouvée ?
// Cinq pigments (jaune, bleu, vert, rouge, violet), rendus un par un au monde entier ; et des « peintures »,
// les coins repeints pour de bon par les éclats.
#include "roue.gdshaderinc"
global uniform vec3 couleur_centre;
global uniform float couleur_rayon;
global uniform vec4 frole;           // Ocre : les feuilles et les fleurs s'écartent sur son passage
global uniform float pale;           // un lieu qu'on n'a pas fini : ses couleurs sont là, mais délavées, sauf autour des éclats trouvés
global uniform vec4 oubli0;         // les coins oubliés : ils restent au crayon (scripts/oublis.gd)
global uniform vec4 oubli1;
global uniform vec4 oubli2;
global uniform vec4 oubli3;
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
global uniform sampler2D carte_temps : filter_nearest, repeat_disable;      // quand la peinture sera sèche, case par case
global uniform float trace_heure;
global uniform vec4 lavage;                                                  // le grand lavage : d'où part la vague (xz), et jusqu'où elle est allée
global uniform float sombre;          // un endroit noir (une cave, un fond de mine) : la peinture jaune y éclaire (0 à 1)
global uniform vec4 carte_cadre;
global uniform vec4 blanc;          // ce que le Blanc a repris : direction (x, z), à partir d'où, force
global uniform vec4 couche;         // Sépia : la couche d'avant, celle d'après (1 l'esquisse, 2 la peinture, 3 le blanc ; 0 : ailleurs), le rayon du cercle, l'avancée
global uniform vec3 couche_ou;
global uniform vec4 onde;           // sous l'eau (scripts/sous_eau.gd) : la hauteur de la surface, si l'œil est dessous (0 à 1), s'il y a du soleil, combien l'eau teinte ce qu'on voit
global uniform vec4 feux;           // la lumière (scripts/lumiere.gd) : x : 0 rien, 0,5 un lieu en couleurs, 1 sur du blanc, 2 la nuit
global uniform vec4 feu0;           // la lanterne, puis les lampes : le foyer ; sa portée + 100 x sa couleur (rouge 1, vert 2, bleu 4)
global uniform vec4 feu1;
global uniform vec4 feu2;
global uniform vec4 feu3;
global uniform vec4 feu4;
global uniform vec4 feu5;
global uniform vec4 feu6;
global uniform vec4 feu7;

float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
// Sépia, la ville aux trois couches : laquelle voit-on ici ? (scripts/couches.gd)
float couche_de(vec3 pm) {
	if (couche.y < 0.5) return 0.0;
	return distance(pm, couche_ou) + (bruit(pm.xz * 1.1 + pm.y * 0.9) - 0.5) * 1.8 < couche.z ? couche.y : couche.x;
}
float couche_bord(vec3 pm) {          // le bord du cercle : la peinture qui se soulève
	if (couche.y < 0.5 || couche.w >= 1.0) return 0.0;
	return 1.0 - smoothstep(0.05, 0.55, abs(distance(pm, couche_ou) + (bruit(pm.xz * 1.1 + pm.y * 0.9) - 0.5) * 1.8 - couche.z));
}
// la première page : du crayon de cire. Des traits qui se voient, et le papier entre les traits
vec3 cire(vec3 a, vec3 pm) {
	vec2 p = vec2(pm.x, pm.y + pm.z);
	float an = 0.5 + 2.1 * fract(dot(floor(a * 12.0 + 0.5), vec3(0.31, 0.57, 0.93)));
	vec2 q = vec2(cos(an) * p.x + sin(an) * p.y, cos(an) * p.y - sin(an) * p.x);
	q.y += 0.35 * sin(q.x * 0.5) + 0.10 * bruit(q * 1.3);
	float s = bruit(vec2(q.x * 0.30, q.y * 4.6)) * 0.62 + bruit(vec2(q.x * 0.9, q.y * 12.0)) * 0.38;
	float g = bruit(p * 21.0) * 0.55 + bruit(p * 47.0) * 0.45;
	float k = smoothstep(0.26, 0.50, s * 0.78 + g * 0.34);
	return mix(vec3(0.985, 0.965, 0.905), a * (0.86 + 0.26 * s), mix(0.42, 1.0, k));
}
// le blanc recouvre tout, avec les traces du rouleau ; la peinture est couleur de pain d'épices
vec3 couche_teinte(vec3 a, vec3 pm) {
	float q = couche_de(pm);
	if (q < 1.5) return a;
	if (q > 3.5) return cire(a, pm);
	float l = dot(a, vec3(0.3, 0.55, 0.15));
	if (q < 2.5) return mix(a, mix(vec3(0.20, 0.10, 0.07), vec3(1.0, 0.82, 0.55), smoothstep(0.02, 0.95, l)), 0.34);
	vec3 w = mix(vec3(0.80, 0.81, 0.86), vec3(0.985, 0.975, 0.95), smoothstep(0.05, 0.60, l));
	w *= 0.955 + 0.06 * bruit(vec2((pm.x + pm.z) * 6.0, pm.y * 0.7 + (pm.x - pm.z) * 0.5));
	return mix(w, a, 0.05);
}
// l'œil est sous l'eau : tout bleuit, et la lumière danse sur ce qui regarde vers le haut (les mêmes lignes que la surface)
vec3 sous_l_eau(inout vec3 a, vec3 pm, vec3 n) {
	if (onde.y <= 0.0 || pm.y > onde.x) return vec3(0.0);
	float prof = onde.x - pm.y;
	a *= mix(vec3(1.0), mix(vec3(0.50, 0.73, 0.84), vec3(0.32, 0.56, 0.88), smoothstep(0.0, 22.0, prof)), onde.y * onde.w);
	float t = TIME * 0.55;
	vec2 q = (pm.xz + vec2(0.42, -0.30) * prof) * 0.50;
	q += 0.35 * vec2(bruit(q * 0.8 + t * 0.3), bruit(q.yx * 0.8 - t * 0.25));
	float k = bruit(q + vec2(t * 0.35, t * 0.12)) + bruit(q * 2.1 - vec2(t * 0.28, 0.0)) * 0.6;
	float e = abs(fract(k * 1.6) - 0.5);
	float l = (1.0 - smoothstep(0.015, 0.055, e)) + 0.22 * (1.0 - smoothstep(0.0, 0.26, e));
	return vec3(0.55, 0.86, 0.90) * l * (0.06 + 0.94 * smoothstep(-0.1, 0.8, n.y)) * exp(-prof * 0.06) * 0.95 * onde.y * onde.z;
}
// la lumière des trois verres : elle s'additionne. Rouge et vert font du jaune, et les trois ensemble du blanc
void un_feu(vec4 f, vec3 pm, inout vec3 l, inout float bord) {
	if (f.w <= 0.0) return;
	float b = floor(f.w / 100.0), r = f.w - b * 100.0, d = distance(pm, f.xyz);
	l = max(l, (1.0 - smoothstep(r - 0.30, r, d)) * vec3(mod(b, 2.0), mod(floor(b / 2.0), 2.0), floor(b / 4.0)));
	bord = max(bord, 1.0 - smoothstep(0.03, 0.13, abs(d - r + 0.12)));
}
vec3 eclaire(vec3 a, vec3 pm, out vec3 lueur_) {
	lueur_ = vec3(0.0);
	if (feux.x <= 0.0) return a;
	vec3 l = vec3(0.0); float bord = 0.0;
	un_feu(feu0, pm, l, bord); un_feu(feu1, pm, l, bord); un_feu(feu2, pm, l, bord); un_feu(feu3, pm, l, bord);
	un_feu(feu4, pm, l, bord); un_feu(feu5, pm, l, bord); un_feu(feu6, pm, l, bord); un_feu(feu7, pm, l, bord);
	float q = max(l.r, max(l.g, l.b));
	if (feux.x > 1.5) {                                    // la nuit : on ne voit que ce qui est éclairé
		vec3 c = vec3(0.27, 0.25, 0.32) * q + l * 0.70;
		lueur_ = a * c * 0.92 + bord * q * 0.10;
		return a * mix(vec3(0.16, 0.17, 0.34), vec3(0.30), q);
	}
	float f = feux.x > 0.75 ? 0.30 : 0.20;
	vec3 c = mix(vec3(1.0 - f), vec3(1.0), l);
	a *= mix(vec3(1.0), c, q);
	return mix(a, a * mix(vec3(0.72), vec3(1.06), l), bord * q * 0.7);
}
float goutte(vec4 p, vec3 pm, float n) { return p.w > 0.0 ? 1.0 - smoothstep(p.w - 1.6, p.w, distance(pm, p.xyz) + n) : 0.0; }

// le vent dans les feuilles : seulement là où le vert est revenu (avant, l'arbre est un dessin, il ne bouge pas)
vec3 vent_feuilles(vec3 v, vec3 p) {
	float vert = mix(pal_avant.z, pal_apres.z, couleur_rayon > 0.01 ? smoothstep(couleur_rayon + 1.0, couleur_rayon - 4.0, distance(p, couleur_centre)) : 0.0);
	float a = TIME * 1.15 + p.x * 0.35 + p.z * 0.25;
	float h = max(v.y - 0.15, 0.0);
	vec3 d = vec3(sin(a) + 0.45 * sin(a * 2.3 + 1.0), 0.0, 0.7 * cos(a * 0.83 + 2.0)) * 0.016 * h;
	d += vec3(0.5, 1.0, 0.5) * sin(TIME * 2.9 + v.x * 4.3 + v.z * 5.1 + v.y * 2.7 + p.x) * 0.016 * smoothstep(0.0, 0.5, h);
	return v + d * vert;
}
// un point du monde, dans l'herbe ou les feuilles, s'écarte d'Ocre
vec3 ecarte(vec3 q) {
	vec2 d = q.xz - frole.xz;
	float l = length(d), y = q.y - frole.y;
	float k = frole.w * smoothstep(1.05, 0.30, l) * smoothstep(-0.05, 0.35, y) * smoothstep(2.0, 1.4, y);
	return vec3(d.x, 0.0, d.y) / max(l, 0.08) * 0.40 * k - vec3(0.0, 0.20 * k * smoothstep(0.0, 0.8, y), 0.0);
}
// ce que les pigments trouvés rendent à cette couleur : la force (0 : au crayon), et la couleur elle-même, sans ce qui manque encore
float couleur_sue(inout vec3 c, vec3 pm, out float bord, out float n) {
	vec4 f; float violet, gris;
	familles(c, f, violet, gris);
	n = bruit(pm.xz * 0.45 + pm.y * 0.3) * 4.0 + bruit(pm.xz * 1.7 + pm.yy) * 1.3 - 2.6;
	float d = distance(pm, couleur_centre) + n;
	float dedans = couleur_rayon > 0.01 ? smoothstep(couleur_rayon, couleur_rayon - 1.4, d) : 0.0;
	bord = smoothstep(couleur_rayon - 3.4, couleur_rayon - 0.6, d) * dedans;
	c = mix(sans_rouge(c, mix(pal_avant.w, pal_apres.w, dedans)), c, gris);
	return mix(part(pal_avant, pal_plus.x, f, violet, gris), part(pal_apres, pal_plus.y, f, violet, gris), dedans);
}
// une chose qui n'est d'aucun lieu (Plume, une goutte, une toile) : elle a toutes les couleurs trouvées, et rien d'autre
float couleur_vive(inout vec3 c, vec3 pm) { float b, n; return clamp(couleur_sue(c, pm, b, n), 0.0, 1.0); }
// le décor d'un lieu ; rend (saturation, lueur du front de la vague)
vec2 couleur_du_lieu(inout vec3 c, vec3 pm) {
	if (couche.y > 0.5) return vec2(step(1.5, couche_de(pm)), couche_bord(pm) * 0.8);
	float bord, n;
	float vif = couleur_sue(c, pm, bord, n), s = vif;
	n *= 0.8;
	s *= 1.0 - pale * (1.0 - bord);                       // (le front d'une vague est toujours éclatant)
	float z = max(max(max(goutte(peinture0, pm, n), goutte(peinture1, pm, n)), max(goutte(peinture2, pm, n), goutte(peinture3, pm, n))),
		max(max(goutte(peinture4, pm, n), goutte(peinture5, pm, n)), max(goutte(peinture6, pm, n), goutte(peinture7, pm, n))));
	// autour d'un éclat trouvé, tout est peint et rien n'est délavé. Il n'invente pas une couleur qu'on n'a pas : à sa place, un lavis gris, avec ses ombres et sa matière
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, vec3(1.02, 1.0, 0.975) * smoothstep(-0.10, 1.02, l), smoothstep(0.0, 0.10, z) * (1.0 - clamp(vif, 0.0, 1.0)));
	s = max(s, z);
	if (blanc.w > 0.0) {
		float e = dot(pm.xz, blanc.xy) - blanc.z + n * 0.7;
		s *= 1.0 - blanc.w * smoothstep(-0.8, 0.8, e);
		bord += 0.7 * blanc.w * smoothstep(-2.2, -0.4, e) * (1.0 - smoothstep(-0.4, 0.8, e));
	}
	float o = 1.0 - max(max(goutte(oubli0, pm, n * 0.35), goutte(oubli1, pm, n * 0.35)), max(goutte(oubli2, pm, n * 0.35), goutte(oubli3, pm, n * 0.35)));
	return vec2(clamp(s, 0.0, 1.0) * o, bord * o);
}
vec2 couleur_ici(vec3 c, vec3 pm) { return couleur_du_lieu(c, pm); }
// l'ombre tourne au bleu-violet... quand on a du bleu. Avant, elle est grise
vec3 bleu_d_ombre() { return mix(vec3(0.135, 0.13, 0.125), vec3(0.10, 0.10, 0.26), mix(pal_avant.y, pal_apres.y, clamp(pal_plus.w, 0.0, 1.0))); }
vec3 rose_du_bord() { return mix(vec3(0.10, 0.09, 0.05), vec3(0.20, 0.07, 0.0), mix(pal_avant.w, pal_apres.w, clamp(pal_plus.w, 0.0, 1.0))); }
// une image étirée, sans marches d'escalier : quatre lectures qui en valent seize (B-spline)
void lisse_poids(vec2 uv, vec2 ts, out vec4 o, out vec2 g) {
	vec2 p = uv * ts - 0.5, f = fract(p);
	p = floor(p);
	vec2 q = 1.0 - f, w0 = q * q * q / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w2 = 1.0 - w0 - w1 - w3;
	g = w2 + w3;
	o = vec4((p - 0.5 + w1 / (w0 + w1)) / ts, (p + 1.5 + w3 / g) / ts);
}
// chaque pinceau laisse son trait. code : le pinceau (1 à 7) * 32 + sa direction en seize ; a : la force de la peinture ici
void trait_de(int code, vec2 p, float a, inout float f, inout vec3 c) {
	int st = code / 32;
	float an = float(code % 32) * 0.19634954;
	vec2 d = vec2(cos(an), sin(an));
	vec2 q = vec2(dot(p, d), d.x * p.y - d.y * p.x);           // le long du trait, en travers
	float bord = smoothstep(0.85, 0.45, a);
	if (st == 1) {                                             // la brosse plate : des poils
		float b = bruit(vec2(q.x * 0.55, q.y * 15.0)) * 0.6 + bruit(vec2(q.x * 0.9 + 9.0, q.y * 34.0)) * 0.4;
		f *= smoothstep(0.30, 0.42, b + 0.26 * (1.0 - bord));
		c *= 0.62 + 0.76 * b;
	} else if (st == 2) {                                      // la craie : des grains
		float b = bruit(p * 19.0) * 0.55 + bruit(p * 43.0) * 0.45;
		f *= smoothstep(0.36, 0.50, b + 0.20 * (1.0 - bord));
		c = mix(c, vec3(1.0), 0.20);
	} else if (st == 3) {                                      // le crayon : des hachures, et un lavis très pâle dessous
		float w = dot(p, vec2(0.80, 0.60)) * 4.6 + 0.45 * bruit(p * 1.4);
		float l = abs(fract(w) - 0.5) * 2.0;
		float g = bruit(p * vec2(31.0, 31.0));
		f *= max(0.26, smoothstep(0.30, 0.52, l + 0.24 * g) * (0.80 + 0.30 * g));
	} else if (st == 4) {                                      // la plume : de l'encre légère, le bord sèche plus foncé
		float w = bruit(p * 1.3) * 0.6 + bruit(p * 4.1) * 0.4;
		float r = smoothstep(0.98, 0.60, a) * smoothstep(0.36, 0.50, a);
		f *= mix(0.42 + 0.34 * w, 1.0, r);
		c *= mix(1.10, 0.60, r);
	} else if (st == 5) {                                      // l'éventail : des rayures fines
		float l = abs(fract(q.y * 3.1 + 0.30 * bruit(vec2(q.x * 0.5, q.y * 2.0))) - 0.5) * 2.0;
		f *= smoothstep(0.26, 0.46, l + 0.25 * bruit(vec2(q.x * 1.2, q.y * 24.0)));
		c *= 0.88 + 0.26 * l;
	} else if (st == 6) {                                      // le pinceau de Garance : de la poussière d'or
		vec2 i = floor(p * 9.0);
		float h = h2(i + 3.0);
		float e = step(0.80, h) * smoothstep(0.42, 0.18, distance(fract(p * 9.0), vec2(0.5) + 0.22 * vec2(h2(i) - 0.5, h2(i + 7.0) - 0.5)));
		c = mix(c, vec3(1.0, 0.88, 0.42) * (1.05 + 0.55 * sin(TIME * 2.6 + h * 90.0)), e);
		c = mix(c, vec3(1.0, 0.82, 0.36), 0.30 * smoothstep(0.80, 0.50, a));
	} else {                                                   // le stylo : des couches de fil
		float l = abs(fract(q.x * 5.5) - 0.5) * 2.0;
		c *= 0.80 + 0.34 * smoothstep(0.05, 0.60, l);
	}
}
// ce qui reste de fraîcheur à la peinture : 1, puis elle ternit pendant ses dernières secondes, et elle est sèche
float frais_a(vec2 u) {
	ivec2 t = textureSize(carte_temps, 0);
	vec2 p = u * vec2(t) - 0.5, f = fract(p);
	ivec2 i = ivec2(floor(p)), m = t - 1;
	vec4 r = vec4(texelFetch(carte_temps, clamp(i, ivec2(0), m), 0).r, texelFetch(carte_temps, clamp(i + ivec2(1, 0), ivec2(0), m), 0).r,
		texelFetch(carte_temps, clamp(i + ivec2(0, 1), ivec2(0), m), 0).r, texelFetch(carte_temps, clamp(i + ivec2(1, 1), ivec2(0), m), 0).r);
	r = clamp((r - trace_heure) / 5.0, 0.0, 1.0);
	return mix(mix(r.x, r.y, f.x), mix(r.z, r.w, f.x), f.y);
}
// dans le noir, la peinture jaune fraîche éclaire ce qui l'entoure
float lueur_jaune(vec3 pm) {
	if (sombre <= 0.0 || carte_cadre.z <= carte_cadre.x) return 0.0;
	vec2 l = carte_cadre.zw - carte_cadre.xy;
	float q = 0.0;
	for (int i = 0; i < 13; i++) {
		float a = float(i) * 2.39996, r = 3.4 * sqrt(float(i) / 13.0);
		vec2 u = (pm.xz + vec2(cos(a), sin(a)) * r - carte_cadre.xy) / l;
		vec4 t = textureLod(carte_teinte, u, 0.0);
		if (t.a < 0.3 || t.r < 0.85 || t.g < 0.60 || t.b > 0.45) continue;
		float y = textureLod(carte_haut, u, 0.0).r * 100.0 - 30.0;
		q += clamp((texelFetch(carte_temps, ivec2(u * vec2(textureSize(carte_temps, 0))), 0).r - trace_heure) / 5.0, 0.0, 1.0)
			* smoothstep(4.2, 0.4, abs(pm.y - y)) * (1.0 - 0.75 * r / 3.4);
	}
	return sombre * min(1.0, q * 0.30);
}
// la peinture d'Ocre. Une couleur grise dans la carte, c'est l'ocre : elle rend aux choses leur vraie couleur.
void trace_ici(inout vec3 c, vec3 pm, vec3 n, inout vec2 s) {
	if (carte_cadre.z <= carte_cadre.x || n.y < 0.25) return;
	if (lavage.z > 0.0) {                                          // derrière la vague, plus rien n'est peint ; à son bord, le sol est mouillé
		float d = distance(pm.xz, lavage.xy) - lavage.z + 0.7 * (bruit(pm.xz * 1.4) - 0.5);
		if (d < 0.0) { c = mix(c, vec3(0.74, 0.92, 1.0), 0.62 * smoothstep(-2.6, -0.1, d)); return; }
	}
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
	vec2 hs = texture(carte_haut, u).rg;
	float y = hs.r * 100.0 - 30.0;
	f *= 1.0 - smoothstep(0.9, 1.3, abs(pm.y - y));
	float mx = max(t.r, max(t.g, t.b)), mn = min(t.r, min(t.g, t.b));
	float k = smoothstep(0.12, 0.35, (mx - mn) / max(mx, 0.01));
	float bord = f * (1.0 - smoothstep(0.50, 0.62, t.a));
	vec3 coul = t.rgb * (0.90 + 0.22 * bruit(pm.xz * vec2(2.0, 7.0))) * (1.0 - 0.26 * bord);
	int code = int(hs.g * 255.0 + 0.5);
	if (code >= 32) trait_de(code, pm.xz, t.a, f, coul);
	// fraîche, elle brille et luit ; sèche, elle est mate, un peu usée, et on voit le sol au travers
	float fr = frais_a(u);
	fr *= 0.86 + 0.14 * sin(TIME * 7.0 + pm.x + pm.z) * step(fr, 0.98) + 0.14 * step(0.98, fr);
	float w = bruit(pm.xz * 1.5 + vec2(TIME * 0.10, -TIME * 0.07)) * 0.65 + bruit(pm.xz * 3.7 - vec2(TIME * 0.08, 0.0)) * 0.35;
	float reflet = smoothstep(0.045, 0.012, abs(w - 0.56)) + 0.55 * smoothstep(0.62, 0.80, w);
	vec3 sec = mix(coul, vec3(dot(coul, vec3(0.35, 0.5, 0.15))), 0.16) * (0.93 + 0.10 * bruit(pm.xz * 14.0));
	float or_ = step(0.55, t.g) * step(t.b, 0.4);            // le jaune : il éclaire, et il ne doit pas virer au blanc en plein soleil
	coul = mix(sec, coul * mix(1.05, 0.90, or_) * mix(vec3(1.0), vec3(1.0, 0.94, 0.70), or_) + vec3(0.42) * reflet, fr);
	c = mix(c, mix(coul, coul * (0.45 + 1.1 * dot(c, vec3(0.35, 0.5, 0.15))), mix(0.62, 0.30, fr)), f * k * mix(0.74, 0.94, fr));
	s.x = max(s.x, f);
	s.y += f * k * fr * (0.10 + 0.06 * or_) * (0.90 + 0.10 * sin(TIME * 2.6 + pm.x * 0.6));
}
// le même objet, au crayon sur du papier
vec3 au_crayon(vec3 c, float trait) {
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 p = mix(vec3(0.36, 0.345, 0.34), vec3(0.915, 0.893, 0.852), smoothstep(0.08, 0.80, l));
	return p * (1.0 - 0.6 * trait);
}
float hachures(vec2 e, float t, float crayon) {
	float a = smoothstep(0.30, 0.70, abs(fract((e.x + e.y) / 6.5) - 0.5) * 2.0);
	float b = smoothstep(0.30, 0.70, abs(fract((e.x - e.y) / 6.5) - 0.5) * 2.0);
	float h = mix(1.0, 0.70 + 0.30 * a, 1.0 - smoothstep(0.30, 0.62, t));
	h *= mix(1.0, 0.74 + 0.26 * b, 1.0 - smoothstep(0.08, 0.30, t));
	return mix(1.0, h, crayon);
}
