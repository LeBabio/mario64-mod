extends SceneTree
# Dessine les images des menus (assets/menu/i_*.png) à partir des objets sculptés :
#   xvfb-run godot --path jeu -s outils/icones.gd
# Un tour de plus que nécessaire : on rend en 512, on garde 256.
const N := 256
const VUES := {                    # nom du fichier : [modèle, teinte, rotation, zoom, décalage]
	"palette": ["etal_palette", "", Vector3(-0.35, 0.35, 0.12), 1.0, Vector2(0.02, 0.0)], "pot": ["etal_pot", "", Vector3(0.22, 0.35, 0.10), 1.05, Vector2.ZERO], "brosse": ["etal_brosse", "2f9fd8", Vector3(0.1, 0.25, 0), 0.98, Vector2.ZERO],
	"medium": ["etal_medium", "", Vector3(0.20, 0.35, 0.10), 1.05, Vector2.ZERO],
	"aimant": ["etal_aimant", "", Vector3(0.18, -0.15, 0), 0.92, Vector2(0, -0.04)], "grelot": ["etal_grelot", "", Vector3(0.12, 0.45, 0.12), 1.12, Vector2(0, 0.0)],
	"beret_2f5fb8": ["etal_beret", "2f5fb8", Vector3(0.30, 0.25, 0), 1.05, Vector2(0, 0.06)], "beret_4f8f3a": ["etal_beret", "4f8f3a", Vector3(0.30, 0.25, 0), 1.05, Vector2(0, 0.06)], "beret_3a3540": ["etal_beret", "4a4452", Vector3(0.30, 0.25, 0), 1.05, Vector2(0, 0.06)],
	"beret_": ["etal_beret", "f2553d", Vector3(0.30, 0.25, 0), 1.05, Vector2(0, 0.06)], "blouse_": ["etal_blouse", "2ba3ac", Vector3(0.12, 0.25, 0), 1.08, Vector2(0, -0.03)],
	"blouse_7a4fb0": ["etal_blouse", "8a5fc4", Vector3(0.12, 0.25, 0), 1.08, Vector2(0, -0.03)], "blouse_e08a2c": ["etal_blouse", "f09a3a", Vector3(0.12, 0.25, 0), 1.08, Vector2(0, -0.03)],
	"chapeau_papier": ["etal_chapeau", "", Vector3(0.22, 0.40, 0.08), 1.0, Vector2(0, 0.06)], "perle": ["etal_perle", "", Vector3.ZERO, 1.5, Vector2.ZERO],
	"chapeau_chat": ["chapeau_chat", "", Vector3(0, 0.30, 0), 1.30, Vector2(0, 1.27)], "chapeau_copeau": ["chapeau_copeau", "", Vector3(0, 0.40, 0), 1.18, Vector2(0, 1.34)], "chapeau_casquette": ["chapeau_casquette", "", Vector3(0, 0.55, 0), 1.30, Vector2(0, 1.22)],
	"p_": ["pinceau", "e2492f", Vector3(0.1, 0.5, -0.72), 0.86, Vector2(0, 0.13)], "p_plate": ["pinceau_plate", "2f9fd8", Vector3(0.1, 0.35, -0.72), 0.86, Vector2(0, 0.13)], "p_eventail": ["pinceau_eventail", "4fb84a", Vector3(0.1, 0.2, -0.72), 0.86, Vector2(0, 0.13)],
	"p_fusain": ["fusain_baton", "", Vector3(0.1, 0.5, -0.72), 0.80, Vector2(0, 0.0)],
	"p_craie": ["pinceau_craie", "ff9fc0", Vector3(0.1, 0.5, -0.72), 0.86, Vector2(0, 0.13)], "p_crayon": ["pinceau_crayon", "e2492f", Vector3(0.1, 0.35, -0.72), 0.86, Vector2(0, 0.13)], "p_plume": ["pinceau_plume", "3a4fc0", Vector3(0.1, 0.15, -0.72), 0.86, Vector2(0, 0.10)],
	"p_or": ["pinceau_or", "ffd34d", Vector3(0.1, 0.5, -0.72), 0.86, Vector2(0, 0.13)], "p_stylo": ["pinceau_stylo", "35e0d0", Vector3(0.1, 0.9, -0.72), 0.86, Vector2(0, 0.13)],
}
func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/menu")
	var seuls := OS.get_cmdline_user_args()
	for n in VUES:
		if not seuls.is_empty() and not seuls.has(n): continue
		var q: Array = VUES[n]
		var sv := SubViewport.new()
		sv.size = Vector2i(N * 2, N * 2)
		sv.transparent_bg = true
		sv.own_world_3d = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)
		var r := Node3D.new()
		sv.add_child(r)
		var c := Corps.new(q[0], true)
		if q[1] != "": c.teinte = Color(q[1])
		r.add_child(c)
		for m in c.matieres:
			m.set_shader_parameter("vivant", 1.0)
			if q[1] != "" and m == c.poils: m.set_shader_parameter("teinte", Color(q[1]))
			if m.next_pass: m.next_pass.set_shader_parameter("trait", 0.030)
		c.rotation = q[2]
		if n.begins_with("p_"): c.sk.scale = Vector3(1.3, 1, 1.3) if n in ["p_eventail", "p_plume"] else Vector3(1.75, 1, 1.75)
		var o := Camera3D.new()
		o.projection = Camera3D.PROJECTION_ORTHOGONAL
		o.size = 1.36 / q[3]
		o.position = Vector3(q[4].x, q[4].y, 4)
		r.add_child(o)
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.75, -0.6, 0); l.light_energy = 0.62; l.light_color = Color(1, 0.96, 0.88)
		r.add_child(l)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_CLEAR_COLOR
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.86, 0.88, 1.0); we.environment.ambient_light_energy = 0.62
		r.add_child(we)
		for i in 4: await process_frame
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.resize(N, N, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://assets/menu/i_%s.png" % n)
		sv.queue_free()
		await process_frame
	print("icones : ", VUES.size())
	quit()
