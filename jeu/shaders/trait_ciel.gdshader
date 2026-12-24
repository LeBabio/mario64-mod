shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Un trait entre deux étoiles : des pointillés à la craie, puis de l'or. UV.x : la distance le long du trait ; UV.y : en travers
uniform float avance = 0.0;         // jusqu'où l'or est arrivé, en mètres
uniform float force = 1.0;
uniform float craie = 0.55;         // ce qu'on voit des pointillés
uniform vec3 or_ : source_color = vec3(1.0, 0.82, 0.35);
void fragment() {
	float x = abs(UV.y - 0.5) * 2.0;
	float gris = step(fract(UV.x * 0.95), 0.52) * smoothstep(0.42, 0.26, x) * craie;
	float grain = 0.5 + 0.5 * sin(UV.x * 21.0 + sin(UV.y * 9.0) * 3.0);
	float oui = smoothstep(0.02, -0.02, UV.x - avance) * step(0.001, avance);
	float bout = smoothstep(1.3, 0.0, abs(UV.x - avance)) * step(0.001, avance);
	float or_a = smoothstep(1.0, 0.55, x) * 0.42 + smoothstep(0.55, 0.40, x);
	vec3 c = mix(or_, vec3(1.0, 0.97, 0.82), smoothstep(0.45, 0.10, x) * (0.65 + 0.35 * grain) + bout * 0.6);
	ALBEDO = mix(vec3(0.80, 0.90, 1.0), c, oui);
	ALPHA = mix(gris, clamp(or_a, 0.0, 1.0), oui) * force;
}
