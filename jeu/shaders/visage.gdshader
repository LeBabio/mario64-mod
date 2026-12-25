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
// les expressions (scripts/mines.gd) ; à zéro, rien ne change
uniform float paup = 0.0;                      // la paupière du haut descend (1 : fermée)
uniform float bas_p = 0.0;                      // celle du bas remonte
uniform float ecarquille = 0.0;                // de plus grands yeux
uniform float grimace = 0.0;                   // les yeux serrés : > <
uniform float clin_oeil = 0.0;                 // un seul oeil fermé
uniform float brille = 0.0;                    // des étoiles dans les yeux
uniform float larme = 0.0;
uniform float sourcil_h = 0.0;                 // les sourcils montent (1) ou descendent (-1)
uniform float sourcil_b = 0.0;                 // l'un monte, l'autre descend
uniform float rond = 0.0;                      // la bouche en O
uniform float dents = 0.0;                     // les dents serrées
uniform float langue = 0.0;                    // le bout de la langue, au coin
uniform float coin = 0.0;                      // la bouche de travers
uniform float ampleur = 0.0;                   // une plus grande bouche
uniform float feu_joues = 0.0;                 // des joues que le feu prête : rouges même quand on n'a pas encore le rouge
uniform float gonfle = 0.0;                    // les joues gonflées
uniform float pres = 0.0;
uniform vec3 teinte : source_color = vec3(1.0);         // la peau d'un buvard : ce qu'il a bu
uniform float efface = 0.0;                    // 1 : pas encore de visage (Sépia)
uniform float encre = 0.0;                     // sur une tache : le même dégradé que son corps
uniform vec3 encre_bas = vec3(1.35, 1.25, 1.45);
uniform vec3 encre_haut = vec3(0.72, 0.66, 0.92);
varying vec3 pm;
varying float hy;
varying float crayon;
void vertex() {
	hy = VERTEX.y;
	pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// de loin, la peau est simplifiée de quelques millimètres et passait par-dessus : le visage avance d'un rien vers l'oeil (à l'écran, il ne bouge pas)
	vec3 o = CAMERA_POSITION_WORLD - pm;
	float d = length(o);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(o / max(d, 0.01) * min(d * 0.0026, 0.016), 0.0)).xyz;
}
float net(float d) { float w = fwidth(d) + 0.0002; return 1.0 - smoothstep(-w, w, d); }
float ell(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
// un trait courbe : y = haut - courbe * x²
float arc(vec2 p, float l, float haut, float courbe, float ep) { return max(abs(p.y - haut + courbe * p.x * p.x) / sqrt(1.0 + 4.0 * courbe * courbe * p.x * p.x) - ep * (1.0 - 0.45 * smoothstep(0.4, 1.0, abs(p.x) / l)), abs(p.x) - l); }
void fragment() {
	if (pres > 0.0 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < pres) discard;      // (tout près de la caméra : on voit à travers)
	vec2 q = vec2((UV.x - 0.5) * taille.x, (0.5 - UV.y) * taille.y);
	vec3 peau = COLOR.rgb * teinte;
	if (encre > 0.5) peau = mix(peau * encre_bas, peau * encre_haut, smoothstep(0.05, 0.75, hy));
	vec3 c = peau;
	float s = q.x < 0.0 ? -1.0 : 1.0;
	vec2 m = vec2(abs(q.x), q.y);
	// les joues : deux pastilles roses, douces au bord
	vec2 G = grand * (1.0 + 0.15 * ecarquille);
	vec2 jo = (m - vec2(oeil.x + grand.x * (0.62 - 0.42 * gonfle), oeil.y - grand.y * (1.10 + 0.22 * gonfle))) / (vec2(grand.x * 1.05, grand.x * 0.72) * vec2(1.0 + 0.28 * gonfle, 1.0 + 0.75 * gonfle));
	c = mix(c, mix(c, rose, 0.62 + 0.10 * gonfle), joues * (1.0 - smoothstep(0.55, 1.10, length(jo))));
	// l'oeil
	vec3 dessous = c;                                              // (la peau, pour les paupières)
	float o = clamp(ouvert, 0.0, 1.0);
	float mal = smoothstep(0.4, 0.6, grimace);
	float ferme = (1.0 - smoothstep(0.05, 0.25, o)) * (1.0 - mal);
	float rit = max(smoothstep(1.15, 1.25, sourire), smoothstep(0.4, 0.6, clin_oeil) * step(0.0, s)) * (1.0 - ferme) * (1.0 - mal);
	vec2 e = m - oeil;                                             // en miroir : le coin extérieur est toujours à droite
	vec2 g = vec2(e.x * s, e.y);                                   // tel quel : le reflet est du même côté dans les deux yeux
	vec2 r = vec2(G.x, G.y * max(o, 0.06));
	vec3 oe;
	float dedans;
	if (genre == 2) {                                              // du blanc, et une grosse pupille qui suit
		dedans = net(ell(e, r));
		oe = mix(vec3(1.0, 0.99, 0.97), vec3(0.80, 0.80, 0.95), smoothstep(0.2, 1.0, e.y / G.y) * 0.7);
		vec2 k = g - regard * G * 0.30, ri = G * vec2(0.66, 0.70);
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
			c = mix(c, cil, max(net(pa), net(ci)) * (1.0 - ferme) * (1.0 - rit) * (1.0 - mal) * (1.0 - smoothstep(0.03, 0.12, paup)));
		}
	}
	if (brille > 0.02) {                                           // une étoile à quatre branches, qui scintille, et une petite
		float q_ = brille * (0.92 + 0.08 * sin(TIME * 7.0));
		vec2 k = g - regard * vec2(0.014, 0.012);
		vec2 u = abs(k - vec2(-0.22, 0.34) * G) / (G.x * 0.86 * q_), w = abs(k - vec2(0.34, -0.40) * G) / (G.x * 0.40 * q_);
		float d = min(sqrt(u.x) + sqrt(u.y) - 1.0, sqrt(w.x) + sqrt(w.y) - 1.0);
		oe = mix(oe, vec3(1.0, 0.99, 0.92), 1.0 - smoothstep(-0.05, 0.05, d));
	}
	float libre = (1.0 - ferme) * (1.0 - rit) * (1.0 - mal);
	c = mix(c, oe, dedans * libre);
	float autour = net(ell(e, G * vec2(1.22, 1.16)));
	if (paup > 0.01) {                                             // la paupière du haut : un pli de peau, et son trait
		float y = G.y * (1.10 - 2.1 * paup) + e.x * humeur * 0.42 - e.x * e.x * 0.9 / G.x * 0.42;
		c = mix(c, dessous * 0.955, autour * net(y - e.y) * libre);
		c = mix(c, cil, net(max(abs(e.y - y) - 0.0050, ell(e, G * vec2(1.16, 1.12)))) * libre * smoothstep(0.01, 0.08, paup));
	}
	if (bas_p > 0.01) {
		float y = -G.y * (1.10 - 2.1 * bas_p) - e.x * e.x * 0.35 / G.x;
		c = mix(c, dessous, autour * net(e.y - y) * libre);
		c = mix(c, mix(cil, dessous, 0.35), net(max(abs(e.y - y) - 0.0026, ell(e, G * vec2(1.02, 1.08)))) * libre * smoothstep(0.01, 0.08, bas_p));
	}
	if (mal > 0.0) c = mix(c, cil, net(min(seg(e, vec2(-0.72, 0.0) * G, vec2(0.80, 0.52) * G), seg(e, vec2(-0.72, 0.0) * G, vec2(0.80, -0.52) * G)) - 0.0068) * mal);
	if (larme > 0.02) {                                            // une larme au coin, qui tremble
		vec2 k = e - vec2(0.52 * G.x, -G.y * (0.98 + 0.05 * sin(TIME * 3.0)));
		k.x *= 1.0 + 2.2 * max(0.0, k.y) / G.x;
		float d = ell(k, vec2(0.0125, 0.0165) * larme);
		c = mix(c, vec3(0.36, 0.62, 0.86), net(d - 0.0022));
		c = mix(c, mix(vec3(0.62, 0.86, 1.0), vec3(1.0), net(ell(k - vec2(-0.004, 0.004) * larme, vec2(0.004) * larme))), net(d));
	}
	c = mix(c, genre == 2 ? cil * 0.6 : cil, net(arc(e, G.x * 0.98, -G.y * 0.42, -0.42 * G.y / (G.x * G.x), 0.0052 + 0.02 * G.x)) * ferme);
	c = mix(c, genre == 2 ? cil * 0.6 : cil, net(arc(e, G.x * 0.98, G.y * 0.30, 0.60 * G.y / (G.x * G.x), 0.0056 + 0.02 * G.x)) * rit);
	// les sourcils : deux petites virgules
	vec2 b = m - vec2(oeil.x + G.x * 0.10, oeil.y + G.y * (1.42 + 0.10 * max(0.0, -humeur) + 0.16 * bouche + 0.30 * sourcil_h + 0.26 * s * sourcil_b));
	b.y -= b.x * (humeur * 0.55 - 0.10);
	c = mix(c, genre == 2 ? cil * 0.6 : sourcil, net(arc(b, G.x * (genre == 2 ? 0.95 : 0.62), 0.0, 5.0, genre == 2 ? 0.014 : 0.0072)) * (genre == 2 ? smoothstep(0.15, 0.4, abs(humeur)) : 1.0));
	// la bouche
	float B = bouche_l * (1.0 + ampleur);
	vec2 k = vec2(q.x - coin * B * 0.42, q.y - bouche_y);
	k.y -= k.x * coin * 0.30;
	float l = B * mix(1.0, 0.86, bouche) * (1.0 - 0.50 * gonfle) * (1.0 - 0.75 * smoothstep(0.05, 0.4, rond));
	float so = clamp(sourire, -1.2, 1.2) * B * 0.42;
	float haut = -so + so * (k.x * k.x) / (B * B) * 1.7;
	if (langue > 0.05) {                                           // le bout de la langue, quand il s'applique
		vec2 b_ = k - vec2(l * 0.50, haut - 0.0085 * langue);
		c = mix(c, cil, net(ell(b_, vec2(0.0115, 0.0140) * langue) - 0.0030));
		c = mix(c, vec3(1.0, 0.45, 0.46), net(ell(b_, vec2(0.0115, 0.0140) * langue)));
		c = mix(c, vec3(0.85, 0.28, 0.34), net(max(abs(b_.x) - 0.0014, abs(b_.y + 0.003) - 0.006 * langue)) * 0.8);
	}
	if (rond > 0.4) {                                              // un petit O
		float d = ell(k - vec2(0.0, -B * 0.10), B * vec2(0.46, 0.62) * smoothstep(0.3, 1.0, rond) * (0.62 + 0.55 * bouche));
		c = mix(c, cil, net(d - 0.0040));
		c = mix(c, mix(vec3(0.42, 0.07, 0.12), vec3(1.0, 0.42, 0.42), smoothstep(-0.10, -0.75, k.y / B)), net(d));
	} else if (dents > 0.4) {                                      // les dents serrées
		vec2 b_ = abs(k) - B * vec2(0.98, 0.34 * smoothstep(0.3, 1.0, dents)) + 0.010;
		float d = length(max(b_, 0.0)) + min(max(b_.x, b_.y), 0.0) - 0.010;
		c = mix(c, cil, net(d - 0.0042));
		c = mix(c, vec3(1.0, 0.985, 0.95), net(d));
		c = mix(c, mix(cil, vec3(1.0), 0.45), net(max(d, min(abs(k.y), min(abs(abs(k.x) - B * 0.52), abs(k.x))) - 0.0014)));
	} else if (bouche > 0.05) {
		float bas = haut - bouche * B * 1.05 * sqrt(max(0.0, 1.0 - k.x * k.x / (l * l)));
		float in_ = max(max(k.y - haut, bas - k.y), abs(k.x) - l);
		vec3 int_ = mix(vec3(0.42, 0.07, 0.12), vec3(1.0, 0.42, 0.42), net(ell(k - vec2(0.0, haut - bouche * B * 0.98), vec2(l * 0.62, bouche * B * 0.42))));
		c = mix(c, cil, net(in_ - 0.0036));
		c = mix(c, int_, net(in_));
	} else c = mix(c, cil, net(max(abs(k.y - haut) - 0.0044, abs(k.x) - l)));
	if (gonfle > 0.05) c = mix(c, mix(cil, dessous, 0.30), net(max(abs(m.x - B * (1.55 + 0.35 * gonfle) - 9.0 * (k.y + 0.004) * (k.y + 0.004)) - 0.0026, abs(k.y + 0.004) - 0.017)) * gonfle);
	if (croc > 0.5) c = mix(c, vec3(1.0, 0.98, 0.94), net(max(abs(k.x - l * 0.52) - 0.010 * (1.0 - clamp((haut - k.y) / 0.026, 0.0, 1.0)), max(k.y - haut, haut - 0.024 - k.y))));
	c = mix(c, peau, efface);
	vec2 sa = vec2(vivant > 1.5 ? 1.0 : 0.0, 0.0);
	if (abs(vivant) < 0.5) sa = couleur_du_lieu(c, pm);
	else if (vivant > 0.5 && vivant < 1.5) sa.x = couleur_vive(c, pm);
	crayon = 1.0 - sa.x;
	vec3 a = mix(au_crayon(c, 0.0), c, sa.x), sec = a;
	if (feu_joues > 0.0) a = mix(a, vec3(0.96, 0.44, 0.30), feu_joues * 0.80 * (1.0 - smoothstep(0.45, 1.25, length(jo))) * (1.0 - dedans));
	EMISSION = sous_l_eau(a, pm, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) * 0.35;
	ALBEDO = mix(sec, a, vivant > 1.5 ? 0.45 : 1.0);
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float o = LIGHT_IS_DIRECTIONAL ? ATTENUATION : 1.0;
	float t = mix(LIGHT_IS_DIRECTIONAL ? doux : 0.0, 1.0, min(smoothstep(0.40, 0.62, nl), o));
	float dem = smoothstep(0.30, 0.50, nl) * (1.0 - smoothstep(0.50, 0.70, nl)) * o * (1.0 - crayon);
	DIFFUSE_LIGHT += (LIGHT_COLOR * t + vec3(0.62, 0.20, 0.10) * dem * 0.55 * LIGHT_COLOR) * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION) * hachures(FRAGCOORD.xy, t, crayon) / PI;
}
