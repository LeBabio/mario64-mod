shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "roue.gdshaderinc"
// Un vitrail : des éclats de verre coloré pris dans du plomb. Sans sa lumière, il ne reste que le plomb.
// Le signe gravé dit ce qu'il lui faut : un triangle (rouge), un carré (vert), un rond (bleu).
uniform vec3 teinte = vec3(1.0);
uniform vec3 demi = vec3(1.0);
uniform bool rond = false;
uniform int signe = 1;
uniform float allume = 0.0;
uniform float graine = 0.0;
uniform bool sombre = false;         // sur fond de nuit : le plomb est clair
varying vec3 pl;
varying vec3 nl;
void vertex() { pl = VERTEX; nl = NORMAL; }
vec2 h22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float tri(vec2 p, float r) { p.y += r * 0.22; float k = 1.7320508; p.x = abs(p.x) - r; p.y = p.y + r / k; if (p.x + k * p.y > 0.0) p = vec2(p.x - k * p.y, -k * p.x - p.y) / 2.0; p.x -= clamp(p.x, -2.0 * r, 0.0); return -length(p) * sign(p.y); }
float carre(vec2 p, float r) { vec2 q = abs(p) - r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
void fragment() {
	vec3 a = abs(nl);
	vec2 p; vec2 b;                                    // dans le plan de la face, et sa demi-taille
	bool dessus = a.y > 0.7;
	if (dessus) { p = pl.xz; b = demi.xz; }
	else if (rond) { p = vec2(atan(pl.x, pl.z) * demi.x, pl.y); b = vec2(1000.0, demi.y); }
	else if (a.x > a.z) { p = pl.zy; b = demi.zy; }
	else { p = pl.xy; b = demi.xy; }
	float bord = (rond && dessus) ? demi.x - length(p) : min(b.x - abs(p.x), b.y - abs(p.y));
	// les éclats
	float m = 0.95;
	vec2 g = p / m + graine;
	vec2 ig = floor(g), fg = fract(g);
	vec2 mg = vec2(0.0), mr = vec2(0.0), id = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 q = vec2(float(i), float(j)); vec2 o = h22(ig + q) * 0.8 + 0.1; vec2 r = q + o - fg; float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = q; id = ig + q; }
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 q = mg + vec2(float(i), float(j)); vec2 o = h22(ig + q) * 0.8 + 0.1; vec2 r = q + o - fg;
		if (dot(mr - r, mr - r) > 0.00001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	float loin = clamp(length(VERTEX) / 40.0, 0.0, 1.0);   // de loin, le plomb reste visible
	float e = 0.030 + 0.05 * loin;
	float plomb = step(md * m, e);
	plomb = max(plomb, step(bord, 0.085 + 0.06 * loin));
	// le signe, sur les grandes faces
	float gr = 0.0, cerne = 0.0;
	float r = min(min(b.x, b.y) * 0.42, 0.62);
	bool grande = min(b.x, b.y) > 0.5;
	if (grande) {
		int n = (signe & 1) + ((signe >> 1) & 1) + ((signe >> 2) & 1);
		if (n > 1) r *= n == 2 ? 0.66 : 0.56;
		float pas = r * 2.35, x0 = -pas * 0.5 * float(n - 1);
		vec2 q = dessus ? p : vec2(p.x, -p.y);
		float d = 100.0;
		int k = 0;
		if ((signe & 1) != 0) { d = min(d, tri(vec2(q.x - x0, -q.y), r * 0.95)); k++; }
		if ((signe & 2) != 0) { d = min(d, carre(q - vec2(x0 + pas * float(k), 0.0), r * 0.76)); k++; }
		if ((signe & 4) != 0) { d = min(d, length(q - vec2(x0 + pas * float(k), 0.0)) - r * 0.90); }
		gr = step(d, -0.02);
		cerne = step(abs(d), 0.055);
		if (d < 0.05) plomb = max(cerne, step(bord, 0.085));
	}
	plomb = max(plomb, cerne);
	float vu = h22(floor(p * 9.0) + graine).x;
	if (plomb < 0.5 && (allume < 0.02 || vu > allume)) discard;
	vec2 rnd = h22(id + graine);
	vec3 verre = teinte * (0.80 + 0.34 * rnd.x) + vec3(0.10) * rnd.y;
	verre = mix(verre, mix(teinte, vec3(1.0), 0.62), gr);
	verre += 0.12 * smoothstep(0.35, 0.0, md) ;
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	verre = mix(verre, vec3(1.0), 0.28 * fr);
	if (!dessus) verre *= 0.84;
	vec3 mort = sombre ? vec3(0.50, 0.50, 0.66) : vec3(0.60, 0.58, 0.68);
	mort = mix(mort, teinte, 0.38);
	vec3 pb = mix(mort, vec3(0.16, 0.14, 0.22), step(0.3, allume));
	ALBEDO = mix(verre, pb, plomb);
	ALBEDO = connu(ALBEDO);
}
