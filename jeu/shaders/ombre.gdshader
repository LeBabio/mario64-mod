shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// L'ombre d'Ocre : +z (le bas de l'image) est l'avant.
uniform float allonge = 0.0;
uniform float charbon = 0.0;       // 1 : celle de Fusain, grise et poudreuse
uniform float monstre = 0.0;       // 1 : un ennemi passé dans le violet : des piquants, de gros yeux fâchés
uniform vec3 encre = vec3(0.42, 0.26, 0.78);
void fragment() {
	vec2 p = (UV - 0.5) * 2.6;
	p.y *= mix(1.0, 0.80, allonge);
	p.x *= mix(1.0, 1.18, allonge);
	float a = atan(p.x, p.y), r = length(p);
	float queue = allonge * 0.22 * smoothstep(0.6, -1.0, p.y / max(r, 0.01));
	float bord = 0.66 + 0.055 * sin(a * 5.0 + TIME * 3.0) + 0.035 * sin(a * 9.0 - TIME * 5.0) + queue;
	bord = mix(bord, 0.60 + 0.20 * pow(abs(sin(a * 4.0 + 0.6 * sin(TIME * 2.3))), 2.5) + 0.03 * sin(a * 13.0 - TIME * 9.0) + queue, monstre);
	float d = smoothstep(bord, bord - 0.05, r);
	vec3 c = mix(vec3(0.115, 0.055, 0.24), vec3(0.045, 0.02, 0.12), smoothstep(bord, 0.1, r));
	c = mix(c, mix(vec3(0.42, 0.26, 0.78), encre, monstre * 0.75), smoothstep(bord - 0.14, bord - 0.05, r) * 0.7);
	vec3 g = mix(vec3(0.10, 0.095, 0.125), vec3(0.55, 0.53, 0.60), smoothstep(bord - 0.12, bord - 0.04, r) * (0.6 + 0.4 * sin(p.x * 60.0 + p.y * 34.0)));
	c = mix(c, g, charbon);
	// les yeux, qui clignent
	vec2 e = vec2(abs(p.x) - 0.17, p.y - 0.26);
	float clin = 0.12 + 0.88 * smoothstep(0.0, 0.06, abs(fract(TIME * 0.31) - 0.5) - 0.012);
	float o = length(e / vec2(0.075, 0.13 * clin) / (1.0 + 0.55 * monstre));
	o = mix(o, max(o, 1.0 + (e.y - 0.05 - (abs(p.x) - 0.17) * 0.9) * 14.0), monstre);      // la paupière d'un monstre descend vers le milieu
	c = mix(c, mix(vec3(1.0, 0.97, 0.90), vec3(1.0, 0.86, 0.45), monstre), smoothstep(1.0, 0.85, o));
	ALBEDO = c;
	ALPHA = d * 0.96;
}
