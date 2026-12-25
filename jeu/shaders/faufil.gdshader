shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Le Faufil : une ombre énorme, couchée par terre. +z (le bas de l'image) est l'avant.
uniform float pas = 0.0;           // où en est sa foulée
uniform float gueule = 0.0;        // 1 : grande ouverte
uniform float peur = 0.0;          // la lumière la touche : elle se troue
uniform float alpha = 1.0;
float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}
float fond(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
float oeuf(vec2 p, vec2 c, vec2 r) { return (length((p - c) / r) - 1.0) * min(r.x, r.y); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p += 0.010 * vec2(sin(p.y * 11.0 + TIME * 4.0), sin(p.x * 9.0 - TIME * 3.1));
	float d = oeuf(p, vec2(0.0, -0.18), vec2(0.23, 0.40));
	d = fond(d, oeuf(p, vec2(0.0, 0.30), vec2(0.21, 0.24)), 0.10);
	// la gueule : deux mâchoires, et des dents entre les deux
	float o = 0.05 + 0.13 * gueule;
	for (int i = -1; i <= 1; i += 2) {
		float s = float(i);
		d = fond(d, seg(p, vec2(s * 0.10, 0.44), vec2(s * (0.06 + o), 0.80), 0.085, 0.018), 0.05);
		d = min(d, seg(p, vec2(s * 0.13, 0.20), vec2(s * 0.33, -0.10), 0.065, 0.004));                    // les oreilles, couchées en arrière
		float a = sin(pas + (s > 0.0 ? 0.0 : 3.14159));
		vec2 m = vec2(s * 0.50, 0.26 + 0.16 * a), q = vec2(s * 0.44, -0.62 - 0.14 * a);
		d = fond(d, seg(p, vec2(s * 0.16, 0.02), m, 0.085, 0.045), 0.06);
		d = fond(d, seg(p, vec2(s * 0.15, -0.42), q, 0.095, 0.045), 0.06);
		for (int k = -1; k <= 1; k++) {                                                                       // les griffes
			d = min(d, seg(p, m, m + vec2(s * 0.05 + 0.055 * float(k), 0.15), 0.026, 0.002));
			d = min(d, seg(p, q, q + vec2(s * 0.05 + 0.050 * float(k), 0.12), 0.024, 0.002));
		}
	}
	float w = 0.12 * sin(TIME * 2.3);
	d = fond(d, min(seg(p, vec2(0.0, -0.52), vec2(w * 0.6, -0.76), 0.07, 0.045), seg(p, vec2(w * 0.6, -0.76), vec2(w * 2.0, -0.98), 0.045, 0.002)), 0.05);
	d -= 0.022 * pow(abs(sin(atan(p.x, p.y + 0.1) * 17.0 + TIME)), 3.0);                                    // le poil hérissé
	d += peur * (0.05 + 0.06 * sin(p.x * 31.0 + TIME * 22.0) * sin(p.y * 27.0 - TIME * 19.0));
	float f = smoothstep(0.0, -0.022, d);
	vec3 c = mix(vec3(0.12, 0.06, 0.24), vec3(0.04, 0.02, 0.11), smoothstep(0.0, -0.10, d));
	c = mix(c, vec3(0.40, 0.25, 0.74), smoothstep(-0.040, -0.008, d) * 0.65);
	// deux yeux fendus
	vec2 e = vec2(abs(p.x) - 0.095, p.y - 0.36);
	e = mat2(vec2(0.86, -0.50), vec2(0.50, 0.86)) * e;
	float y = length(e / vec2(0.060, 0.022 + 0.010 * gueule));
	c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(1.0, 0.80, y));
	ALBEDO = c;
	ALPHA = f * 0.95 * alpha;
}
