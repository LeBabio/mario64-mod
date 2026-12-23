shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Le dernier tableau : une toile presque vide, avec un coin déchiré. Quand la lumière tombe dessus, on voit dedans.
uniform sampler2D dedans : source_color, filter_linear_mipmap;
uniform float coin = 0.0;
uniform float ouvert = 0.0;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float bruit(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = UV;
	vec2 m = u * vec2(6.4, 4.8);
	// le coin déchiré, en haut à droite
	float d = (6.4 - m.x) + m.y - 1.55 + 0.16 * bruit(m * 5.0) + 0.06 * bruit(m * 17.0);
	if (coin < 0.5 && d < 0.0) discard;
	vec3 toile = vec3(0.985, 0.98, 0.965) - 0.030 * bruit(m * 42.0) - 0.02 * bruit(m * 3.0);
	if (coin < 0.5) toile = mix(vec3(0.80, 0.74, 0.62), toile, smoothstep(0.0, 0.12, d));
	else toile = mix(toile, vec3(0.80, 0.78, 0.74), (1.0 - smoothstep(0.0, 0.035, abs(d))) * 0.8 * (1.0 - ouvert));
	// ce qu'elle a effacé se devine encore
	float t = smoothstep(0.012, 0.0, abs(m.y - 3.3 - 0.35 * sin(m.x * 1.1) - 0.1 * bruit(m * 2.0)));
	t = max(t, smoothstep(0.012, 0.0, abs(length(m - vec2(4.4, 1.5)) - 0.55 - 0.03 * bruit(m * 4.0))));
	toile = mix(toile, vec3(0.62, 0.60, 0.66), t * 0.30);
	vec2 q = (u - 0.5) * vec2(1.333, 1.0);
	float r = length(q) + 0.05 * bruit(q * 9.0 + TIME * 0.5);
	float k = ouvert * 1.15;
	float vu = 1.0 - smoothstep(k - 0.10, k, r);
	vec2 v = u + 0.004 * vec2(sin(u.y * 30.0 + TIME * 1.6), cos(u.x * 26.0 + TIME * 1.3)) * ouvert;
	vec3 c = texture(dedans, v).rgb;
	vec3 bord = vec3(0.5) + 0.5 * cos(6.283 * (vec3(0.0, 0.33, 0.67) + atan(q.y, q.x) / 6.283 + TIME * 0.12));
	c = mix(toile, c, vu);
	c = mix(c, mix(vec3(1.0), bord, 0.55), smoothstep(k - 0.16, k - 0.06, r) * (1.0 - smoothstep(k - 0.04, k + 0.02, r)) * step(0.01, ouvert));
	ALBEDO = c;
}
