shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_always;
#include "couleurs.gdshaderinc"
// Le grand paysage peint, au fond (outils/panorama.py, scripts/lointains.gd) : la côte, les montagnes. L'image est faite sans brume ; ici, on lui met celle du ciel du moment.
uniform sampler2D image : filter_linear_mipmap, repeat_disable;
uniform sampler2D brume : filter_linear_mipmap, repeat_disable;
uniform int rang = 0;                             // la côte (0) ou les montagnes (1) : le canal de la brume
uniform float soir = 0.0;
uniform float nuit = 0.0;
uniform float delave = 0.0;
varying vec3 pm;
void vertex() { pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 t = texture(image, UV);
	if (t.a < 0.02) discard;
	vec4 b = texture(brume, UV);
	float br = rang == 0 ? b.r : b.g;
	vec3 c = t.rgb;
	vec3 q = pm * 0.05;                               // (la vague de couleur passe aussi par là-bas)
	float s = couleur_vive(c, pm);
	float g = dot(c, vec3(0.25, 0.50, 0.25));
	c = mix(c, mix(vec3(g), vec3(0.93, 0.90, 0.83), 0.30), 0.55 * delave);
	c = mix(au_crayon(c, 0.0), c, s);
	c *= mix(vec3(1.0), vec3(1.06, 0.86, 0.74), soir);
	c *= mix(vec3(1.0), vec3(0.26, 0.29, 0.52), nuit);
	vec4 pal = mix(pal_avant, pal_apres, pal_plus.w);
	// (la même couleur que le bas du ciel : shaders/ciel.gdshader, shaders/mer.gdshader)
	vec3 ho = mix(vec3(0.955, 0.92, 0.84), mix(vec3(1.0, 0.89, 0.54), vec3(1.0, 0.74, 0.40), pal.w), pal.x * 0.85);
	ho = mix(ho, mix(vec3(0.76, 0.90, 0.97), mix(vec3(0.99, 0.945, 0.76), vec3(1.0, 0.90, 0.74), pal.w), 0.67 * pal.x), pal.y);
	ho = mix(ho, vec3(1.0, 0.725, 0.443), soir);
	ho = mix(ho, vec3(0.096, 0.115, 0.29), nuit);
	ho = connu(ho);
	vec3 bleue = mix(ho, mix(connu(vec3(0.60, 0.80, 0.94)), ho * vec3(0.80, 0.76, 0.92), max(soir, nuit)), 0.72 * pal.y);
	ALBEDO = mix(c, bleue, br);
	ALPHA = t.a;
}
