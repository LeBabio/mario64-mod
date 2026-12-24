shader_type spatial;
render_mode specular_disabled;
#include "couleurs.gdshaderinc"
// Un visage dessiné : de grands yeux ronds, des joues, une petite bouche, en mètres sur la peau.
uniform float doux = 0.0;          // les ombres restent claires sur les visages et les habits
uniform float vivant = 0.0;
uniform vec2 taille = vec2(0.50, 0.40);        // du masque
uniform vec2 oeil = vec2(0.128, -0.022);       // position de l'oeil gauche depuis le centre
uniform vec2 grand = vec2(0.050, 0.076);
uniform vec3 iris : source_color = vec3(0.10, 0.45, 0.48);
uniform vec3 cil : source_color = vec3(0.20, 0.10, 0.14);
uniform vec3 sourcil : source_color = vec3(0.45, 0.24, 0.12);
uniform vec3 rose : source_color = vec3(1.0, 0.50, 0.46);
uniform float bouche_y = -0.130;
uniform float bouche_l = 0.036;
uniform int genre = 0;                         // 0 : de grands yeux colorés ; 1 : des yeux de jouet, peints ; 2 : des yeux ronds de créature
uniform float croc = 0.0;                      // une petite dent qui dépasse
// ce qui bouge
uniform float ouvert = 1.0;
uniform vec2 regard = vec2(0.0);
uniform float sourire = 0.6;
uniform float bouche = 0.0;
uniform float humeur = 0.0;                    // -1 inquiet, 1 fâché
uniform float joues = 1.0;
uniform float pres = 0.0;
uniform vec3 teinte : source_color = vec3(1.0);         // la peau d'un buvard : ce qu'il a bu
uniform float efface = 0.0;                    // 1 : pas encore de visage (Sépia)
varying vec3 pm;
varying float crayon;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float net(float d) { float w = fwidth(d) + 0.0002; return 1.0 - smoothstep(-w, w, d); }
float ell(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
// un trait courbe : y = haut - courbe * x²
float arc(vec2 p, float l, float haut, float courbe, float ep) { return max(abs(p.y - haut + courbe * p.x * p.x) / sqrt(1.0 + 4.0 * courbe * courbe * p.x * p.x) - ep * (1.0 - 0.45 * smoothstep(0.4, 1.0, abs(p.x) / l)), abs(p.x) - l); }
void fragment() {
	if (pres > 0.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < pres) discard;      // (tout près de la caméra : on voit à travers)
	vec2 q = vec2((UV.x - 0.5) * taille.x, (0.5 - UV.y) * taille.y);
	vec3 peau = COLOR.rgb * teinte;
	vec3 c = peau;
	float s = q.x < 0.0 ? -1.0 : 1.0;
	vec2 m = vec2(abs(q.x), q.y);
	// les joues : deux pastilles roses, douces au bord
	vec2 jo = (m - vec2(oeil.x + grand.x * 0.62, oeil.y - grand.y * 1.10)) / vec2(grand.x * 1.05, grand.x * 0.72);
	c = mix(c, mix(c, rose, 0.62), joues * (1.0 - smoothstep(0.55, 1.10, length(jo))));
	// l'oeil
	float o = clamp(ouvert, 0.0, 1.0);
	float ferme = 1.0 - smoothstep(0.05, 0.25, o);
	float rit = smoothstep(1.15, 1.25, sourire) * (1.0 - ferme);
	vec2 e = m - oeil;                                             // en miroir : le coin extérieur est toujours à droite
	vec2 g = vec2(e.x * s, e.y);                                   // tel quel : le reflet est du même côté dans les deux yeux
	vec2 r = vec2(grand.x, grand.y * max(o, 0.06));
	vec3 oe;
	float dedans;
	if (genre == 2) {                                              // du blanc, et une grosse pupille qui suit
		dedans = net(ell(e, r));
		oe = mix(vec3(1.0, 0.99, 0.97), vec3(0.80, 0.80, 0.95), smoothstep(0.2, 1.0, e.y / grand.y) * 0.7);
		vec2 k = g - regard * grand * 0.30, ri = grand * vec2(0.66, 0.70);
		oe = mix(oe, mix(iris * 0.5, iris * 2.4 + 0.03, smoothstep(0.3, -1.0, k.y / ri.y)), net(ell(k, ri)));
		oe = mix(oe, vec3(1.0), net(ell(k - vec2(-0.30, 0.38) * ri, ri * vec2(0.34, 0.30))));
		oe = mix(oe, vec3(1.0), net(ell(k - vec2(0.36, -0.42) * ri, ri * 0.15)) * 0.9);
		c = mix(c, c * 0.45, net(ell(e, r + 0.008)) * (1.0 - rit));
	} else {                                                       // tout l'oeil est sombre et brillant, la couleur monte du bas
		vec2 k = g - regard * vec2(0.014, 0.012);
		vec2 km = vec2(k.x * s, k.y);
		dedans = net(ell(k, r));
		vec2 n = k / r;
		vec3 fonce = cil * 0.42;
		if (genre == 0) {
			oe = mix(fonce, iris * 0.55, net(ell(k, r * vec2(0.86, 0.90))));
			oe = mix(oe, mix(iris * 0.75, iris * 2.1 + 0.05, smoothstep(0.15, -0.85, n.y)), net(ell(k - vec2(0.0, -0.10) * r, r * vec2(0.80, 0.80))) * smoothstep(0.55, -0.25, n.y));
			oe = mix(oe, fonce * 0.6, net(ell(k - vec2(0.0, 0.06) * r, r * vec2(0.42, 0.46))));
		} else oe = mix(fonce, fonce * 2.6, smoothstep(0.2, -1.0, n.y));
		oe = mix(oe, vec3(1.0), net(ell(k - vec2(-0.26, 0.42) * r, r * vec2(0.34, 0.27))));
		oe = mix(oe, vec3(1.0), net(ell(k - vec2(0.34, -0.44) * r, r * 0.15)) * 0.92);
		// la paupière, et deux cils au coin
		if (genre == 0) {
			float pa = max(abs(length(km / vec2(r.x * 1.04, max(r.y, 0.006) * 1.03)) - 1.0) * min(r.x, max(r.y, 0.010)) - 0.0042 * smoothstep(-0.05, 0.5, n.y), -(n.y - 0.0) * r.y);
			vec2 c1 = km - vec2(0.90, 0.58) * r;
			float ci = max(abs(dot(c1, normalize(vec2(-0.55, 0.84)))) - 0.0030, abs(dot(c1, normalize(vec2(0.84, 0.55))) - 0.007) - 0.009);
			c = mix(c, cil, max(net(pa), net(ci)) * (1.0 - ferme) * (1.0 - rit));
		}
	}
	c = mix(c, oe, dedans * (1.0 - ferme) * (1.0 - rit));
	c = mix(c, genre == 2 ? cil * 0.6 : cil, net(arc(e, grand.x * 0.98, -grand.y * 0.42, -0.42 * grand.y / (grand.x * grand.x), 0.0052 + 0.02 * grand.x)) * ferme);
	c = mix(c, genre == 2 ? cil * 0.6 : cil, net(arc(e, grand.x * 0.98, grand.y * 0.30, 0.60 * grand.y / (grand.x * grand.x), 0.0056 + 0.02 * grand.x)) * rit);
	// les sourcils : deux petites virgules
	vec2 b = m - vec2(oeil.x + grand.x * 0.10, oeil.y + grand.y * (1.42 + 0.10 * max(0.0, -humeur) + 0.16 * bouche));
	b.y -= b.x * (humeur * 0.55 - 0.10);
	c = mix(c, genre == 2 ? cil * 0.6 : sourcil, net(arc(b, grand.x * (genre == 2 ? 0.95 : 0.62), 0.0, 5.0, genre == 2 ? 0.014 : 0.0072)) * (genre == 2 ? smoothstep(0.15, 0.4, abs(humeur)) : 1.0));
	// la bouche
	vec2 k = vec2(q.x, q.y - bouche_y);
	float l = bouche_l * mix(1.0, 0.86, bouche);
	float so = clamp(sourire, -1.2, 1.2) * bouche_l * 0.42;
	float haut = -so + so * (k.x * k.x) / (bouche_l * bouche_l) * 1.7;
	if (bouche > 0.05) {
		float bas = haut - bouche * bouche_l * 1.05 * sqrt(max(0.0, 1.0 - k.x * k.x / (l * l)));
		float in_ = max(max(k.y - haut, bas - k.y), abs(k.x) - l);
		vec3 int_ = mix(vec3(0.42, 0.07, 0.12), vec3(1.0, 0.42, 0.42), net(ell(k - vec2(0.0, haut - bouche * bouche_l * 0.98), vec2(l * 0.62, bouche * bouche_l * 0.42))));
		c = mix(c, cil, net(in_ - 0.0036));
		c = mix(c, int_, net(in_));
	} else c = mix(c, cil, net(max(abs(k.y - haut) - 0.0044, abs(k.x) - l)));
	if (croc > 0.5) c = mix(c, vec3(1.0, 0.98, 0.94), net(max(abs(k.x - l * 0.52) - 0.010 * (1.0 - clamp((haut - k.y) / 0.026, 0.0, 1.0)), max(k.y - haut, haut - 0.024 - k.y))));
	c = mix(c, peau, efface);
	vec2 sa = vec2(vivant > 1.5 ? 1.0 : 0.0, 0.0);
	if (abs(vivant) < 0.5) sa = couleur_du_lieu(c, pm);
	else if (vivant > 0.5 && vivant < 1.5) sa.x = couleur_vive(c, pm);
	crayon = 1.0 - sa.x;
	ALBEDO = mix(au_crayon(c, 0.0), c, sa.x);
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float o = LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0;
	float t = mix(LIGHT_IS_DIRECTIONAL ? doux : 0.0, 1.0, min(smoothstep(0.40, 0.62, nl), o));
	float dem = smoothstep(0.30, 0.50, nl) * (1.0 - smoothstep(0.50, 0.70, nl)) * o * (1.0 - crayon);
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.62, 0.20, 0.10) * dem * 0.55 * LIGHT_COLOR) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) * hachures(FRAGCOORD.xy, t, crayon) / PI;
}
