class_name Remous extends MeshInstance3D
# Le petit tourbillon qu'on voit au sol quand deux couleurs se mélangent, et l'effet de la couleur juste (les trois ensemble).

static func sur(monde, p: Vector3, n: Vector3, couleurs: Array, obtenu: String, r := 1.1) -> void:
	var m := Remous.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.0
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/remous.gdshader")
	s.render_priority = 2
	var juste := obtenu == "ocre"
	for i in 3:
		var c: Color = Histoire.TEINTES[couleurs[mini(i, couleurs.size() - 1)]]
		s.set_shader_parameter(["ca", "cb", "cc"][i], Vector3(c.r, c.g, c.b))
	var f: Color = Color("fffbe8") if juste else Histoire.TEINTES[obtenu]
	s.set_shader_parameter("fin", Vector3(f.r, f.g, f.b))
	s.set_shader_parameter("nb", float(couleurs.size()))
	s.set_shader_parameter("juste", 1.0 if juste else 0.0)
	m.material_override = s
	m.basis = Basis(Quaternion(Vector3.UP, n if n.y > 0.3 else Vector3.UP)) * Basis(Vector3.UP, randf() * TAU)
	monde.lieu.add_child(m)
	m.global_position = p + n * 0.07
	m.reset_physics_interpolation()
	var tw := m.create_tween()
	tw.tween_method(func(k: float): s.set_shader_parameter("t", k), 0.0, 1.0, 0.95 if juste else 0.7)
	tw.tween_callback(m.queue_free)
	Jeu.son("retrouve" if juste else "remous", randf_range(0.95, 1.08) * (1.0 if juste else 1.35), 0.75 if juste else 0.45)
	for c in couleurs: Formes.particules(monde.lieu, p + n * 0.2, Histoire.TEINTES[c], 4, 3.4, 0.07, 0.5)
	if juste: for i in 3: fleur(monde, p + Vector3(cos(TAU * i / 3.0 + m.rotation.y), 0, sin(TAU * i / 3.0 + m.rotation.y)) * r * randf_range(0.35, 0.8), i)

# une fleur qui se rappelle sa couleur, se dresse, et rentre
static func fleur(monde, p: Vector3, k: int) -> void:
	var t: Dictionary = monde.heros._rayon(p + Vector3.UP * 0.8, p + Vector3.DOWN * 1.0)
	if t.is_empty() or t.normal.y < 0.7 or not Jeu.essais and monde.nom.begins_with("maison"): return
	var c: Color = Objets.Goutte.TEINTES[Jeu.ROUE[(k * 2 + randi() % 2) % 6]]
	var f := Formes.noeud(monde.lieu, monde.lieu.to_local(t.position))
	var m := Formes.matiere(c.lightened(0.25)); m.set_shader_parameter("vivant", 1.0)
	var v := Formes.matiere(Color("5fa53c")); v.set_shader_parameter("vivant", 1.0)
	Formes.pose(f, Formes.cylindre(0.018, 0.025, 0.30, 6), v, Vector3(0, 0.14, 0))
	for q in 5: Formes.pose(f, Formes.boule(0.062, 8), m, Vector3(cos(TAU * q / 5) * 0.075, 0.31, sin(TAU * q / 5) * 0.075), Vector3(1, 0.55, 1))
	f.scale = Vector3.ONE * 0.02
	var tw := f.create_tween()
	tw.tween_interval(0.25 + 0.08 * k)
	tw.tween_property(f, "scale", Vector3.ONE * randf_range(0.8, 1.2), 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(7.0)
	tw.tween_property(f, "scale", Vector3.ONE * 0.02, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.queue_free)
