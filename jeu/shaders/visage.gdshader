shader_type spatial;
render_mode specular_disabled;
#include "couleurs.gdshaderinc"
// Un visage dessiné : yeux, sourcils, bouche et joues, en mètres sur la peau.
uniform float doux = 0.0;          // les ombres restent claires sur les visages et les habits
uniform float vivant = 0.0;
uniform vec2 taille = vec2(0.40, 0.335);       // du masque
uniform vec2 oeil = vec2(0.085, -0.002);       // position de l'oeil gauche depuis le centre
uniform vec2 grand = vec2(0.037, 0.053);
uniform vec3 iris : source_color = vec3(0.10, 0.45, 0.48);
uniform vec3 cil : source_color = vec3(0.17, 0.09, 0.10);
uniform vec3 sourcil : source_color = vec3(0.36, 0.18, 0.10);
uniform float bouche_y = -0.098;
uniform float bouche_l = 0.034;
uniform int genre = 0;                         // 0 : Ocre, Garance ; 1 : pantin peint ; 2 : tache, gomme
// ce qui bouge
uniform float ouvert = 1.0;
uniform vec2 regard = vec2(0.0);
uniform float sourire = 0.6;
uniform float bouche = 0.0;
uniform float humeur = 0.0;                    // -1 inquiet, 1 fâché
uniform float joues = 1.0;
varying vec3 pm;
varying float crayon;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float net(float d) { float w = fwidth(d) + 0.0002; return 1.0 - smoothstep(-w, w, d); }
float ell(vec2 p, vec2 r) { float k = length(p / r); return (k - 1.0) * min(r.x, r.y); }
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * taille.x, (0.5 - UV.y) * taille.y);
	vec3 c = COLOR.rgb;
	float s = q.x < 0.0 ? -1.0 : 1.0;
	vec2 m = vec2(abs(q.x), q.y);
	// les joues
	c = mix(c, c * vec3(1.05, 0.62, 0.55), joues * (1.0 - smoothstep(0.012, 0.046, length((m - vec2(oeil.x * 1.32, oeil.y - grand.y * 1.18)) * vec2(1.0, 1.4)))) * 0.75);
	// l'oeil
	vec2 e = m - oeil;
	float o = clamp(ouvert, 0.0, 1.0);
	if (genre == 1) {
		vec2 r = vec2(grand.x, grand.y * max(o, 0.10));
		c = mix(c, cil, net(ell(e, r)));
		c = mix(c, vec3(1.0), net(length(vec2(e.x * s, e.y) - vec2(-0.3, 0.35) * r) - r.x * 0.28) * step(0.4, o));
	} else {
		vec2 r = vec2(grand.x, grand.y * max(o, 0.05));
		float dedans = net(ell(e, r));
		vec2 g = vec2(e.x * s, e.y) - regard * grand * 0.42 - vec2(-s * 0.004, -0.002);
		vec3 oe = mix(vec3(1.0, 0.985, 0.96), vec3(0.72, 0.76, 0.88), smoothstep(0.25, 1.0, e.y / grand.y) * 0.8);
		vec2 ri = grand * vec2(0.78, 0.74);
		float di = ell(g, ri);
		vec3 ir = mix(iris * 0.35, iris * 1.55 + 0.06, smoothstep(0.5, -0.9, g.y / ri.y));
		oe = mix(oe, ir, net(di));
		oe = mix(oe, cil * 0.6, net(abs(di + 0.0016) - 0.0016));
		oe = mix(oe, vec3(0.03, 0.02, 0.04), net(ell(g, ri * 0.50)));
		oe = mix(oe, vec3(1.0), net(ell(g - vec2(-0.34, 0.42) * ri, ri * vec2(0.30, 0.26))));
		oe = mix(oe, vec3(1.0), net(ell(g - vec2(0.36, -0.44) * ri, ri * 0.13)) * 0.85);
		c = mix(c, oe, dedans);
		// la paupière du haut, le cil
		float arc = abs(length(e / vec2(r.x * 1.06, max(r.y, 0.006))) - 1.0) * min(r.x, max(r.y, 0.010));
		float haut = smoothstep(-0.15, 0.35, e.y / max(r.y, 0.004));
		float ferme = 1.0 - smoothstep(0.05, 0.25, o);
		c = mix(c, cil, net(arc - mix(0.0028, 0.0052, haut)) * mix(0.35, 1.0, max(haut, ferme)) * (genre == 2 ? 0.0 : 1.0));
		if (ferme > 0.5) c = mix(COLOR.rgb, cil, net(abs(e.y + 0.012 - e.x * e.x * 14.0) - 0.0036) * step(abs(e.x), r.x));
	}
	// les sourcils
	vec2 b = m - vec2(oeil.x + 0.002, oeil.y + grand.y * 1.62 + 0.006 * (1.0 - o) * -1.0);
	float pente = humeur * -0.42 + 0.10;
	b.y -= -b.x * pente * -1.0 - b.x * b.x * 7.0;
	float ep = genre == 2 ? 0.013 : 0.0062;
	c = mix(c, genre == 2 ? cil : sourcil, net(abs(b.y) - ep * (1.0 - 0.45 * smoothstep(0.0, grand.x, b.x))) * net(abs(b.x) - grand.x * 1.02));
	// la bouche
	if (genre != 2) {
		vec2 k = vec2(q.x, q.y - bouche_y);
		float l = bouche_l * mix(1.0, 0.72, bouche);
		float cb = k.y + sourire * 0.016 - k.x * k.x * sourire * 13.0;
		if (bouche > 0.05) {
			float bas = k.y + sourire * 0.004 + bouche * 0.030 * sqrt(max(0.0, 1.0 - k.x * k.x / (l * l)));
			float in_ = max(max(cb - 0.001, -bas), abs(k.x) - l);
			vec3 int_ = mix(vec3(0.30, 0.05, 0.08), vec3(0.85, 0.32, 0.32), smoothstep(-0.012, -0.022, k.y));
			c = mix(c, cil, net(in_ - 0.0028));
			c = mix(c, int_, net(in_));
		} else c = mix(c, cil, net(max(abs(cb) - 0.0032, abs(k.x) - l)));
	}
	vec2 sa = vivant > 0.5 ? vec2(1.0, 0.0) : couleur_ici(COLOR.rgb, pm);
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
