shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Une ombre sur laquelle on marche. force : 0, un simple contour en pointillé ; 1, pleine.
uniform float force = 0.0;
uniform float rayon = 1.5;
uniform float dessous = 0.0;
varying vec3 q;
void vertex() { q = VERTEX; }
float b2(vec2 p) { return sin(p.x * 2.1 + sin(p.y * 1.7 + TIME * 0.7)) * sin(p.y * 2.3 + TIME * 0.5 + sin(p.x * 1.3)); }
void fragment() {
	float r = length(q.xz), a = atan(q.z, q.x);
	if (dessous > 0.5) {
		ALBEDO = mix(vec3(0.05, 0.02, 0.13), vec3(0.16, 0.08, 0.34), smoothstep(-0.34, 0.0, q.y));
		ALPHA = 0.92 * force;
	} else {
		float R = rayon * (1.0 + 0.025 * sin(a * 6.0 + TIME * 2.0) + 0.015 * sin(a * 11.0 - TIME * 3.0));
		float d = smoothstep(R, R - 0.06, r);
		float lis = smoothstep(R - 0.22, R - 0.10, r) * d;
		float onde = smoothstep(0.35, 0.9, b2(q.xz * 1.6));
		vec3 c = mix(vec3(0.10, 0.045, 0.23), vec3(0.24, 0.12, 0.50), onde * 0.7);
		c = mix(c, vec3(0.80, 0.62, 1.0), lis);
		float pointille = step(0.45, fract(a * rayon * 1.9 / 3.14159 * 2.0 + TIME * 0.15));
		ALBEDO = mix(vec3(0.55, 0.42, 0.80), c, force);
		ALPHA = mix(lis * pointille * 0.55 + d * 0.07, d * 0.95, force);
	}
}
