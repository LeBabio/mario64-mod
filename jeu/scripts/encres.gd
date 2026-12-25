class_name Encres
extends RefCounted
# Ce qui accompagne les taches de couleur (Objets.Tache) et les couleurs au sol (Sol) : les braises d'une rouge, l'ombre d'une verte et d'une jaune,
# et le monstre des ombres, qui prend la place de n'importe quel ennemi passé sur du violet frais.

# une ombre ronde et douce, posée au sol ; elle ne penche pas, ne fait pas d'ombre
static func rond_sombre(r: float, c := Color(0.10, 0.06, 0.20, 0.50)) -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.render_priority = 90
	for k in [1.0, 0.72]:
		var x := Formes.pose(n, Formes.cylindre(r * k, r * k, 0.01, 24), m, Vector3(0, 0.012 / k, 0))
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("mat", m)
	return n

# un bruit : les taches du coin tournent la tête et viennent voir
static func bruit(monde, p: Vector3, loin := 15.0) -> void:
	for x in monde.get_tree().get_nodes_in_group("taches"):
		if x.has_method("entend") and x.global_position.distance_to(p) < loin: x.entend(p)

# ---------------------------------------------------------------- ce qu'une rouge laisse derrière elle quand elle charge : quelques secondes de braises
class Braises extends Node3D:
	const DURE := 3.2
	var monde
	var l := []                            # [où, encore combien de temps, le dessin]
	var fini := false
	var _t := 0.0
	func _init(w) -> void: monde = w
	func pose(p: Vector3) -> void:
		var r: Dictionary = monde.heros._rayon(p + Vector3.UP * 0.6, p + Vector3.DOWN * 1.2)
		if r.is_empty(): return
		var m := Formes.matiere(Jeu.connue(Color("ff7a3a")), 1.0, false)
		m.set_shader_parameter("vivant", 1.0)
		var n := Formes.noeud(self)
		n.global_position = r.position + r.normal * 0.02
		n.quaternion = Quaternion(Vector3.UP, r.normal)
		for i in 3: Formes.pose(n, Formes.cylindre(randf_range(0.14, 0.27), 0.12, 0.03, 9), m, Vector3(randf_range(-0.22, 0.22), 0.0, randf_range(-0.22, 0.22))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.append([r.position, DURE, n])
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		_t += dt
		for x in l.duplicate():
			x[1] -= dt
			var k: float = clampf(x[1] / 0.8, 0.02, 1.0)
			x[2].scale = Vector3(k, 1.0, k) * (1.0 + 0.06 * sin(_t * 17.0 + x[0].x * 5.0))
			if x[1] <= 0.0: x[2].queue_free(); l.erase(x); continue
			if x[1] < DURE - 0.35 and h.is_on_floor() and Vector2(h.global_position.x - x[0].x, h.global_position.z - x[0].z).length() < 0.62 and absf(h.global_position.y - x[0].y) < 0.6: h.se_brule()
		if not l.is_empty() and fmod(_t, 0.16) < dt:
			var x: Array = l.pick_random()
			Formes.particules(monde.lieu, x[0] + Vector3.UP * 0.1, Jeu.connue(Color("ffb24a")), 2, 1.6, 0.06, 0.5)
		if fini and l.is_empty(): queue_free()

# ---------------------------------------------------------------- le monstre des ombres : un ennemi passé sur du violet frais. Il mord toujours, et on ne peut plus le toucher ; du jaune le rend
static func noircir(x: CharacterBody3D, monde) -> void:
	if x.is_queued_for_deletion() or x.process_mode == Node.PROCESS_MODE_DISABLED: return
	var m := Monstre.new(monde, x)
	monde.lieu.add_child(m)
	m.global_position = x.global_position
	x.visible = false
	x.remove_from_group("frappable")
	x.process_mode = Node.PROCESS_MODE_DISABLED

class Monstre extends CharacterBody3D:
	const VITE := 4.6
	var monde
	var qui: CharacterBody3D
	var depart := Vector3.ZERO
	var cap := 0.0
	var vy := 0.0
	var vit := 0.0
	var t := 0.0
	var age := randf() * 5.0
	var mode := "nait"
	var dessin: MeshInstance3D
	var mat := ShaderMaterial.new()
	var detour: Detour
	func _init(w, x) -> void: monde = w; qui = x; detour = Detour.new(self, w, 0.45)
	func _ready() -> void:
		add_to_group("ennemis")
		add_to_group("monstres")
		for k in ["code", "genre"]: if qui.has_meta(k): set_meta(k, qui.get_meta(k))
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.35
		var c := CollisionShape3D.new()
		c.shape = SphereShape3D.new(); c.shape.radius = 0.38; c.position.y = 0.39
		add_child(c)
		depart = qui.depart if "depart" in qui else qui.global_position
		cap = qui.rotation.y
		mat.shader = preload("res://shaders/ombre.gdshader")
		mat.render_priority = 100
		mat.set_shader_parameter("monstre", 1.0)
		if "encre" in qui:
			var e: Color = Objets.Tache.COULEURS[qui.encre]
			mat.set_shader_parameter("encre", Vector3(e.r, e.g, e.b))
		dessin = MeshInstance3D.new()
		dessin.mesh = PlaneMesh.new(); dessin.mesh.size = Vector2(2.9, 2.9)
		dessin.material_override = mat
		dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dessin.position.y = 0.06
		dessin.scale = Vector3.ONE * 0.3
		add_child(dessin)
		dessin.create_tween().tween_property(dessin, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Jeu.son("ombre", 0.7, 0.9)
		Formes.particules(monde.lieu, qui.global_position + Vector3.UP * 0.3, Color("5a3a9a"), 20, 4.5, 0.13)
		if not Jeu.fait("vu_monstre"):
			Jeu.faire("vu_monstre")
			Jeu.message.emit("Oh non : un monstre des ombres ! Il mord toujours, et on ne peut plus le toucher. De la lumière jaune le rendra comme avant.", 5.5)
	func _physics_process(dt: float) -> void:
		if not is_instance_valid(qui): queue_free(); return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt; age += dt
		if is_on_floor() and t > 0.25 and monde.trace.fraiche(global_position) == "jaune": revient(); return
		var but := 0.0
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		match mode:
			"nait": if t > 0.7: mode = "rode"
			"rode":
				but = 1.6
				if t > 2.4:
					t = 0.3
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 6.0 else randf() * TAU
				if libre and plat.length() < 9.5 and absf(d.y) < 3.0: mode = "court"; Jeu.son("ombre", 0.9, 0.5)
			"court":
				but = VITE * (0.75 + 0.25 * sin(age * 7.0))
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 3.0 * dt)
				if not libre or plat.length() > 14.0 or absf(d.y) > 5.0 or global_position.distance_to(depart) > 24.0: mode = "rode"; t = 0.3
			"mordu": if t > 1.1: mode = "rode"; t = 0.3
		var av := Vector3(sin(cap), 0, cos(cap))
		if but > 0.0 and is_on_floor() and (h._rayon(global_position + av * 0.8 + Vector3.UP * 0.5, global_position + av * 0.8 + Vector3.DOWN * 1.4).is_empty() or monde.eau_a(global_position + av * 0.8) > global_position.y):
			but = 0.0; vit = 0.0
			if mode == "rode": cap += 2.6 * dt
		vit = move_toward(vit, but, 18.0 * dt)
		vy = maxf(vy - 28.0 * dt, -25.0)
		velocity = detour.pas(dt, av * vit * Jeu.allure() + Vector3(0, vy, 0))
		move_and_slide()
		if is_on_floor() and vy < 0.0: vy = -1.0
		if is_on_wall() and mode == "rode": cap += 2.0 * dt
		rotation.y = cap
		mat.set_shader_parameter("allonge", clampf(vit / VITE, 0.0, 1.0))
		if is_on_floor():
			var n := global_basis.inverse() * get_floor_normal()
			dessin.quaternion = dessin.quaternion.slerp(Quaternion(Vector3.UP, n.normalized()), 1.0 - exp(-12.0 * dt))
		if fmod(age, 0.25) < dt and vit > 2.0: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.1 - av * 0.4, Color("5a3a9a"), 1, 0.8, 0.10, 0.6)
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.3: queue_free(); qui.queue_free(); return
		# il est couché par terre : on peut sauter par-dessus, pas marcher dessus
		if mode != "mordu" and t > 0.1 and plat.length() < 0.95 and d.y < 0.45 and d.y > -1.0 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE] and h.blesser(global_position):
			mode = "mordu"; t = 0.0
	func revient() -> void:
		qui.global_position = global_position + Vector3.UP * 0.12
		qui.rotation.y = cap
		qui.visible = true
		qui.process_mode = Node.PROCESS_MODE_INHERIT
		qui.add_to_group("frappable")
		qui.reset_physics_interpolation()
		if qui.has_method("revenu"): qui.revenu()
		Objets.Lueur.sur(monde, global_position, Color("ffd24a"), 2.0)
		Jeu.son("miroir", 1.2, 0.7)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Color("5a3a9a"), 14, 5.0, 0.11)
		queue_free()
