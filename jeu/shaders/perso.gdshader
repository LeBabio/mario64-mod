shader_type spatial;
render_mode specular_disabled;
// Les personnages : aplats, ombre franche, liseré clair. Toujours en couleur.
uniform vec3 teinte : source_color = vec3(1.0);
uniform float lueur = 0.0;
uniform float clignote = 0.0;
void fragment() {
	ALBEDO = mix(teinte, vec3(1.0), clignote);
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = teinte * (lueur + r * 0.25);
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float t = mix(0.42, 1.0, smoothstep(0.46, 0.56, nl)) * mix(0.55, 1.0, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * t / PI;
}
