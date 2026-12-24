class_name Reveils
# Ce qu'un éclat remet en marche : un courant d'air, un pont, des nénuphars, des draps tendus...
# Chaque chose a une « cle » (« eclat:jardin:0 », ou une étape de l'histoire). Tant qu'elle n'est pas vraie, elle dort.
# « vue » : [d'où, vers où] pour la petite scène ; « dit » : ce qu'on lit alors.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Reveil
	match o["genre"]:
		"courant": x = Courant.new()
		"geyser": x = Geyser.new()
		"nenuphars": x = Nenuphars.new(); x.add_to_group("nenuphars")
		"draps": x = Draps.new()
		"monte": x = MonteCharge.new()
		"girouette": x = Girouette.new()
		"craies": x = Craies.new()
		"longuevue": x = LongueVue.new()
		"papillons": x = Papillons.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

# sans la scène : tout ce qui attendait cette clé se remet en marche
static func reveille(monde, cle: String) -> void:
	for x in monde.get_tree().get_nodes_in_group("reveils"): if x.cle() == cle and not x.on: x.eveil(false)

# après la danse de l'éclat : la caméra montre ce qui vient de se réveiller
static func scene(monde, cle: String) -> void:
	var l: Array = monde.get_tree().get_nodes_in_group("reveils").filter(func(x): return x.cle() == cle)
	if l.is_empty(): return
	var montre = null
	for x in l: if x.donnees().has("vue"): montre = x; break
	if montre == null:
		for x in l: x.eveil(false)
		return
	var d: Dictionary = montre.donnees()
	var v: Array = d["vue"]
	var his = monde.histoire
	his._debut()
	var a := Vector3(v[0], v[1], v[2]); var b := Vector3(v[3], v[4], v[5])
	his.vol(his.vue(a, b), his.vue(a.lerp(b, 0.12) + Vector3.UP * 0.4, b), 4.0)
	await his.attend(0.7)
	for x in l: if is_instance_valid(x): x.eveil(false)
	Jeu.message.emit(d["dit"], 3.4)
	await his.attend(3.3)
	his._fin()
	monde.cam.derriere()

class Reveil extends Node3D:
	var monde
	var o: Dictionary
	var on := false
	func cle() -> String: return o.get("cle", "")
	func donnees() -> Dictionary: return o
	func pt(q) -> Vector3: return Vector3(q[0], q[1], q[2])
	func _ready() -> void:
		add_to_group("reveils")
		construit()
		if cle() == "" or monde.vrai(cle()): eveil(true)
	func construit() -> void: pass
	func eveil(vite: bool) -> void: on = true

# ---------------------------------------------------------------- un courant d'air : on saute dedans, il emporte ; saut pour en sortir
class Courant extends Reveil:
	const N := 46
	var c := Curve3D.new()
	var v := 13.0
	var r := 2.0
	var mm: MultiMesh
	var age := 0.0
	var force := 0.0
	var _graines: Array[Vector3] = []
	var _repos := 0.0
	func construit() -> void:
		position = Vector3.ZERO
		v = float(o.get("v", 13.0)); r = float(o.get("r", 2.0))
		var p: Array = o["pts"].map(pt)
		for i in p.size():
			var t: Vector3 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
			c.add_point(p[i], -t, t)
		c.bake_interval = 0.5
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := SphereMesh.new()                          # de longs traits de vent, effilés, comme au pinceau
		q.radius = 0.085 if monde.nom != "nuit" else 0.045; q.height = 3.8; q.radial_segments = 8; q.rings = 10
		mm.mesh = q
		mm.instance_count = N
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		var m := Formes.matiere(Color("e4f6ff") if monde.nom != "nuit" else Color("9fc4ff"), 0.5, monde.nom != "nuit")
		m.set_shader_parameter("vivant", 1.0)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		for i in N: _graines.append(Vector3(randf(), randf() * TAU, 0.35 + 0.65 * sqrt(randf())))
		visible = false
	func eveil(vite: bool) -> void:
		on = true
		visible = true
		force = 1.0 if vite else 0.0
		if not vite: Jeu.son("vent")
	func long() -> float: return c.get_baked_length()
	func en(s: float) -> Vector3: return c.sample_baked(clampf(s, 0.0, long()), true)
	func vers(s: float) -> Vector3: return (en(s + 0.6) - en(s - 0.6)).normalized()
	func quitte() -> void: _repos = 0.8
	func _physics_process(dt: float) -> void:
		if not on: return
		_repos = maxf(0.0, _repos - dt)
		var h: Heros = monde.heros
		if _repos > 0.0 or monde.occupe or monde.histoire.scene or h.etat not in ([Heros.E.AIR, Heros.E.PLONGEON, Heros.E.NAGE] if o.has("entree") else [Heros.E.AIR, Heros.E.PLONGEON]): return
		var p := h.global_position + Vector3.UP * 0.7
		var s := c.get_closest_offset(p)
		if s < float(o.get("entree", long() - 3.0)) and en(s).distance_to(p) < r: h.prendre_vent(self, s)      # (« entree » : on n'y monte qu'au début)
	func _process(dt: float) -> void:
		if not on: return
		age += dt
		force = move_toward(force, 1.0, dt * 0.7)
		var l := long()
		var oeil: Vector3 = monde.cam.oeil.global_position
		for i in N:
			var g := _graines[i]
			var s := fposmod(g.x * l + age * v * (0.85 + 0.3 * g.z), l)
			var d := vers(s)
			var cote := d.cross(Vector3.UP).normalized()
			var a := g.y + s * 0.10 + age * 0.8
			var e := smoothstep(0.0, 4.0, s) * smoothstep(0.0, 4.0, l - s) * force * smoothstep(3.0, 7.5, en(s).distance_to(oeil))      # (trop près de l'œil, un trait devient une lame)
			mm.set_instance_transform(i, Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.BACK) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(e, e * (0.6 + 0.8 * g.z), e) + Vector3.ONE * 0.001), en(s) + (cote * cos(a) + d.cross(cote) * sin(a)) * r * 0.8 * g.z))

# ---------------------------------------------------------------- l'air qui pousse vers le haut, tout seul
class Geyser extends Reveil:
	var haut := 10.0
	var r := 1.6
	var air: CPUParticles3D
	func construit() -> void:
		haut = float(o["haut"]); r = float(o.get("r", 1.6))
		air = CPUParticles3D.new()
		var q := SphereMesh.new()
		q.radius = 0.075; q.height = 1.7; q.radial_segments = 8; q.rings = 8
		var m := Formes.matiere(Color("e4f6ff"), 0.5)
		m.set_shader_parameter("vivant", 1.0)
		q.material = m
		air.mesh = q
		air.amount = int(10 + haut * 1.6)
		air.lifetime = haut / 9.0
		air.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		air.emission_sphere_radius = r * 0.75
		air.direction = Vector3.UP
		air.spread = 1.0
		air.gravity = Vector3.ZERO
		air.initial_velocity_min = 8.0
		air.initial_velocity_max = 10.0
		air.emitting = false
		air.visible = false
		add_child(air)
	func eveil(vite: bool) -> void:
		on = true
		air.visible = true
		air.emitting = true
		add_to_group("poussees")
		if not vite: Jeu.son("vent")
	func _physics_process(_dt: float) -> void:            # debout dedans, il s'envole
		if not on: return
		var h: Heros = monde.heros
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.NAGE] and pousse(h.global_position) > 3.0: h.souleve()
	func pousse(p: Vector3) -> float:
		var d := p - global_position
		if d.y < -0.4 or d.y > haut or Vector2(d.x, d.z).length() > r: return 0.0
		return clampf((haut - d.y) * 4.0, 0.5, 10.5)

# ---------------------------------------------------------------- des nénuphars géants : ils plient un peu quand on se pose dessus
class Nenuphars extends Reveil:
	var feuilles := []
	func construit() -> void:
		for q in o["pts"]:
			var f := Feuille.new()
			f.r = float(q[3]) if q.size() > 3 else 1.3
			f.position = pt(q) - position
			if o.has("bond"): f.set_meta("rebond", float(o["bond"])); f.set_meta("droit", 1)      # (celui-là renvoie)
			add_child(f)
			feuilles.append(f)
	func eveil(vite: bool) -> void:
		on = true
		for i in feuilles.size():
			if not vite:
				await get_tree().create_timer(0.05 if Jeu.vite else 0.28).timeout
				Jeu.son("pousse", 1.0 + 0.08 * i)
			if is_instance_valid(feuilles[i]): feuilles[i].ouvre(vite)
class Feuille extends ObjetsC.Porteur:
	var r := 1.3
	var y0 := 0.0
	var vy := 0.0
	var corps: Node3D
	var cs: CollisionShape3D
	var age := randf() * 6.0
	func bati() -> void:
		y0 = position.y
		corps = Formes.noeud(self)
		var vert := Formes.matiere(Color("6bb04a")); var clair := Formes.matiere(Color("8fcf62"), 0.0, false)
		Formes.pose(corps, Formes.tour([Vector2(0.0, -0.10), Vector2(r * 0.94, -0.08), Vector2(r, 0.10), Vector2(r * 0.93, 0.07), Vector2(r * 0.86, 0.0), Vector2(0.0, 0.0)], 30), vert)
		for i in 7: Formes.pose(corps, Formes.boite(Vector3(0.05, 0.02, r * 0.8)), clair, Vector3(sin(i * TAU / 7) * r * 0.42, 0.012, cos(i * TAU / 7) * r * 0.42), Vector3.ONE, Vector3(0, i * TAU / 7, 0))
		var fleur := Formes.matiere(Color("f7b6cf")); var coeur := Formes.matiere(Color("f7cf4a"))
		if int(absf(position.x * 7.0)) % 2 == 0:
			var n := Formes.noeud(corps, Vector3(r * 0.72, 0.04, 0))
			for i in 6: Formes.pose(n, Formes.boule(0.15, 10), fleur, Vector3(cos(i * TAU / 6) * 0.14, 0.09, sin(i * TAU / 6) * 0.14), Vector3(0.7, 1.1, 0.7))
			Formes.pose(n, Formes.boule(0.09, 10), coeur, Vector3(0, 0.15, 0))
		var s := CylinderShape3D.new()
		s.radius = r * 0.96; s.height = 0.16
		cs = CollisionShape3D.new()
		cs.shape = s
		cs.position.y = -0.06
		add_child(cs)
		cs.disabled = true
		visible = false
		set_meta("matiere", "sol")
	func ouvre(vite: bool) -> void:
		visible = true
		cs.set_deferred("disabled", false)
		if vite: return
		corps.scale = Vector3(0.05, 1, 0.05)
		create_tween().tween_property(corps, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _physics_process(dt: float) -> void:
		if not visible: return
		age += dt
		var h: Heros = get_parent().monde.heros
		var d := h.global_position - global_position
		var dessus: bool = h.is_on_floor() and absf(d.y) < 0.35 and Vector2(d.x, d.z).length() < r + 0.1
		var but := y0 + 0.03 * sin(age * 1.3) - (0.16 if dessus else 0.0)
		vy += ((but - position.y) * 60.0 - vy * 7.0) * dt
		position.y += vy * dt

# ---------------------------------------------------------------- des draps tendus sur des cordes à linge : on y rebondit, de toit en toit
class Draps extends Reveil:
	const FORCE := 18.6
	const TONS := ["f3e2c4", "f6b7a8", "a9d4ea", "f7dc8a", "c9b8ea", "b9e0a4"]
	var draps := []
	func construit() -> void:
		var i := 0
		for q in o["pts"]:                                 # x, y, z, cap (en degrés)
			var n := StaticBody3D.new()
			n.collision_layer = 1; n.collision_mask = 0
			n.position = pt(q) - position
			n.rotation.y = deg_to_rad(float(q[3]))
			n.set_meta("matiere", "toile")
			n.set_meta("rebond", FORCE)
			add_child(n)
			var bois := Formes.matiere(Color("a8683c"))
			var sol: float = float(q[4])                       # la hauteur du sol, sous lui
			for s in [-1.0, 1.0]:
				Formes.pose(n, Formes.cylindre(0.11, 0.08, q[1] - sol + 1.1, 10), bois, Vector3(s * 2.0, -(q[1] - sol) / 2 + 0.35, 0))
				Formes.pose(n, Formes.boule(0.16, 10), Formes.matiere(Color("d9b45a")), Vector3(s * 2.0, 0.95, 0))
				var c0 := CollisionShape3D.new()
				var k := CylinderShape3D.new()
				k.radius = 0.12; k.height = q[1] - sol + 0.6
				c0.shape = k
				c0.position = Vector3(s * 2.0, -(q[1] - sol) / 2 + 0.1, 0)
				var fin := StaticBody3D.new()                     # (la caméra ignore les poteaux)
				fin.collision_layer = 16; fin.collision_mask = 0
				fin.add_child(c0)
				n.add_child(fin)
			var toile := Formes.noeud(n)
			var m := Formes.matiere(Color(TONS[i % TONS.size()]))
			var st := SurfaceTool.new()                          # une toile qui fait un creux
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for cote in 2:
				for a in 13:
					for b in 9:
						var u := a / 6.0 - 1.0; var w := b / 4.0 - 1.0
						st.set_uv(Vector2(a / 12.0, b / 8.0))
						st.add_vertex(Vector3(u * 1.86, -0.30 * (1.0 - u * u) * (1.0 - 0.45 * w * w) + 0.05 * u * u - 0.04 * cote, w * 1.25))
				for a in 12:
					for b in 8:
						var z: int = cote * 117 + a * 9 + b
						for x in ([z, z + 9, z + 1, z + 1, z + 9, z + 10] if cote == 0 else [z, z + 1, z + 9, z + 1, z + 10, z + 9]): st.add_index(x)
			st.generate_normals()
			Formes.pose(toile, st.commit(), m)
			var cs := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = Vector3(3.6, 0.12, 2.5)
			cs.shape = f
			cs.position.y = -0.12
			cs.disabled = true
			n.add_child(cs)
			toile.visible = false
			draps.append([toile, cs, n])
			i += 1
		visible = false
	func eveil(vite: bool) -> void:
		on = true
		visible = true
		for d in draps:
			if not vite:
				await get_tree().create_timer(0.05 if Jeu.vite else 0.22).timeout
				Jeu.son("toile", 1.3)
			if not is_instance_valid(d[0]): return
			d[0].visible = true
			d[1].set_deferred("disabled", false)
			if vite: continue
			d[0].scale = Vector3(1, 1, 0.05)
			create_tween().tween_property(d[0], "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- un monte-sacs : on se pose dessus, il monte ; on le quitte, il redescend
class MonteCharge extends Reveil:
	var p: Plateau
	func construit() -> void:
		p = Plateau.new()
		p.monde = monde
		p.haut = float(o["haut"])
		add_child(p)
		p.position = Vector3(0, 0.02, 0)
		var bois := Formes.matiere(Color("8a5a38")); var fer := Formes.matiere(Color("5a5260"))
		var d := Vector3(sin(deg_to_rad(float(o.get("mat", 0)))), 0, cos(deg_to_rad(float(o.get("mat", 0))))) * 1.45      # le mât, et sa poulie
		Formes.pose(self, Formes.cylindre(0.14, 0.12, p.haut + 3.4, 10), bois, d + Vector3.UP * (p.haut + 3.4) / 2)
		var q := Formes.pose(self, Formes.cylindre(0.10, 0.10, 1.7, 8), bois, d * 0.5 + Vector3.UP * (p.haut + 3.3))
		q.look_at_from_position(q.position, q.position + d, Vector3.UP); q.rotate_object_local(Vector3.RIGHT, PI / 2)
		Formes.pose(self, Formes.cylindre(0.26, 0.26, 0.12, 16), fer, Vector3.UP * (p.haut + 3.05), Vector3.ONE, Vector3(PI / 2, 0, float(o.get("mat", 0))))
		var fin := StaticBody3D.new()
		fin.collision_layer = 16; fin.collision_mask = 0
		var k := CylinderShape3D.new()
		k.radius = 0.16; k.height = p.haut + 3.0
		var cs := CollisionShape3D.new()
		cs.shape = k; cs.position = d + Vector3.UP * (p.haut + 3.0) / 2
		fin.add_child(cs)
		add_child(fin)
	func eveil(vite: bool) -> void:
		on = true
		p.marche = true
		if not vite: Jeu.son("tic", 0.7); p.montre()
class Plateau extends ObjetsC.Porteur:
	var monde
	var haut := 7.0
	var marche := false
	var y := 0.0
	var vit := 0.0
	var _parti := 0.0
	var _montre := 0.0
	var corde: MeshInstance3D
	func bati() -> void:
		set_meta("matiere", "bois")
		var bois := Formes.matiere(Color("c08a54")); var sac := Formes.matiere(Color("e8d6ae"))
		Formes.pose(self, Formes.tour([Vector2(0.0, -0.14), Vector2(1.12, -0.14), Vector2(1.15, 0.0), Vector2(0.0, 0.0)], 22), bois)
		Formes.pose(self, Formes.tour([Vector2(0.95, -0.02), Vector2(1.18, -0.02), Vector2(1.18, 0.07), Vector2(1.05, 0.07), Vector2(0.95, 0.0)], 22), Formes.matiere(Color("8a5a38")))
		Formes.pose(self, Formes.boule(0.30, 14), sac, Vector3(-0.72, 0.22, -0.30), Vector3(1, 1.05, 0.9))
		corde = Formes.pose(self, Formes.cylindre(0.03, 0.03, 1.0, 6), Formes.matiere(Color("d8c08a"), 0.0, false))
		var s := CylinderShape3D.new()
		s.radius = 1.12; s.height = 0.18
		forme(s, Vector3(0, -0.09, 0))
	func montre() -> void: _montre = 3.0
	func _physics_process(dt: float) -> void:
		corde.position.y = (haut + 3.0 - y) / 2
		corde.scale.y = haut + 3.0 - y
		if not marche: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var dessus: bool = h.etat in [Heros.E.SOL, Heros.E.BAS] and absf(d.y) < 0.3 and Vector2(d.x, d.z).length() < 1.15
		_parti = 0.0 if dessus else _parti + dt
		_montre = maxf(0.0, _montre - dt)
		var but := haut if dessus or _montre > 1.2 or (_parti < 2.0 and y > 0.5) else 0.0
		var v := clampf((but - y) * 2.5, -3.6, 3.6)
		vit = move_toward(vit, v, 6.0 * dt)
		if absf(vit) > 0.3 and absf(y - but) > 0.3 and fmod(y, 0.8) < absf(vit) * dt: Jeu.son("tic", 0.9, 0.35)
		y += vit * dt
		position.y = 0.02 + y
		tient(h, dessus)

# ---------------------------------------------------------------- une girouette dorée : elle montre le prochain éclat du lieu
class Girouette extends Reveil:
	var tige: Node3D
	var a := 0.0
	func construit() -> void:
		var or_ := Formes.matiere(Color("f2b63c"), 0.15); var fer := Formes.matiere(Color("5a5260"))
		or_.set_shader_parameter("vivant", 1.0)
		Formes.pose(self, Formes.cylindre(0.07, 0.05, 2.2, 8), fer, Vector3(0, 1.1, 0))
		tige = Formes.noeud(self, Vector3(0, 2.1, 0))
		Formes.pose(tige, Formes.cylindre(0.05, 0.05, 2.6, 8), or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(tige, Formes.cylindre(0.34, 0.0, 0.75, 4), or_, Vector3(0, 0, 1.55), Vector3(0.4, 1, 1), Vector3(PI / 2, 0, 0))
		Formes.pose(tige, Formes.boite(Vector3(0.06, 0.62, 0.7)), or_, Vector3(0, 0, -1.15))
		# un petit oiseau dessus, comme Plume
		Formes.pose(tige, Formes.boule(0.24, 14), or_, Vector3(0, 0.36, 0), Vector3(0.6, 0.8, 1.2))
		Formes.pose(tige, Formes.boule(0.15, 12), or_, Vector3(0, 0.62, 0.22))
		Formes.pose(tige, Formes.cylindre(0.06, 0.0, 0.2, 6), or_, Vector3(0, 0.62, 0.42), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(tige, Formes.boite(Vector3(0.05, 0.30, 0.34)), or_, Vector3(0, 0.50, -0.34), Vector3.ONE, Vector3(-0.7, 0, 0))
	func but() -> Node3D:                                   # l'éclat le plus proche d'Ocre qu'on n'a pas encore
		var m: Node3D = null
		for x in get_tree().get_nodes_in_group("eclats"):
			if not monde.lieu.is_ancestor_of(x) or Jeu.a("eclats", monde.nom, x.id): continue
			if m == null or x.global_position.distance_to(monde.heros.global_position) < m.global_position.distance_to(monde.heros.global_position): m = x
		return m
	func _process(dt: float) -> void:
		var b := but() if on else null
		var c := a + dt * 0.5 if on and b == null else (0.5 + 0.12 * sin(Time.get_ticks_msec() * 0.0011) if not on else atan2(b.global_position.x - global_position.x, b.global_position.z - global_position.z) + 0.05 * sin(Time.get_ticks_msec() * 0.003))
		a = lerp_angle(a, c, 1.0 - exp(-2.0 * dt))
		tige.rotation.y = a - rotation.y

# ---------------------------------------------------------------- les marques à la craie des enfants : une croix au sol, près de chaque chose cachée
class Craies extends Reveil:
	const GROUPES := ["croquis", "trouvailles", "eclats"]
	var marques := []
	func eveil(vite: bool) -> void:
		on = true
		await get_tree().physics_frame                       # (le temps que tout soit posé)
		await get_tree().physics_frame
		if not is_inside_tree(): return
		var espace := get_world_3d().direct_space_state
		for g in GROUPES:
			for x in get_tree().get_nodes_in_group(g):
				if not monde.lieu.is_ancestor_of(x) or not x.visible or g == "eclats" and Jeu.a("eclats", monde.nom, x.id): continue
				for a in 8:                                          # à côté, sur du plat
					var p: Vector3 = x.global_position + Vector3(sin(a * TAU / 8 + 0.4), 0, cos(a * TAU / 8 + 0.4)) * (1.9 + 0.5 * (a % 3))
					var t := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p - Vector3.UP * 14.0, 1))
					if t.is_empty() or t.normal.y < 0.86 or monde.eau_a(t.position) > t.position.y: continue
					_marque(t.position, t.normal, x)
					break
			if not vite: await get_tree().create_timer(0.02 if Jeu.vite else 0.2).timeout
	func _marque(p: Vector3, n: Vector3, x: Node3D) -> void:
		var m := Formes.noeud(self)
		m.global_position = p + n * 0.03
		var craie := Formes.matiere(Color("fffdf4"), 0.35, false)
		craie.set_shader_parameter("vivant", 1.0)
		var d := x.global_position - p
		m.global_basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, atan2(d.x, d.z))
		var trait_ := func(a: Vector3, b: Vector3):
			var q := Formes.pose(m, Formes.boite(Vector3(0.085, 0.012, a.distance_to(b))), craie, (a + b) / 2)
			q.rotation.y = atan2(b.x - a.x, b.z - a.z)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 14: trait_.call(Vector3(sin(i * TAU / 14), 0, cos(i * TAU / 14)) * (0.62 + 0.03 * sin(i * 2.3)), Vector3(sin((i + 0.8) * TAU / 14), 0, cos((i + 0.8) * TAU / 14)) * (0.62 + 0.03 * sin(i * 2.3 + 1.0)))
		trait_.call(Vector3(0, 0, -0.40), Vector3(0.02, 0, 0.40))      # une flèche, vers la chose
		trait_.call(Vector3(0.02, 0, 0.42), Vector3(-0.24, 0, 0.12)); trait_.call(Vector3(0.02, 0, 0.42), Vector3(0.25, 0, 0.14))
		marques.append([m, x])
	func _process(_dt: float) -> void:
		for q in marques:
			if q[0].visible and not (is_instance_valid(q[1]) and q[1].is_inside_tree()): q[0].visible = false

# ---------------------------------------------------------------- la longue-vue : on regarde loin, et tout ce qui reste à trouver brille
class LongueVue extends Reveil:
	var tube: Node3D
	func construit() -> void:
		var laiton := Formes.matiere(Color("e0a93c"), 0.05); var bois := Formes.matiere(Color("8a5a38"))
		for i in 3: Formes.pose(self, Formes.cylindre(0.05, 0.05, 1.25, 8), bois, Vector3(sin(i * TAU / 3) * 0.25, 0.55, cos(i * TAU / 3) * 0.25), Vector3.ONE, Vector3(-cos(i * TAU / 3) * 0.42, 0, sin(i * TAU / 3) * 0.42))
		tube = Formes.noeud(self, Vector3(0, 1.18, 0))
		Formes.pose(tube, Formes.tour([Vector2(0.0, -0.62), Vector2(0.10, -0.62), Vector2(0.11, -0.10), Vector2(0.14, -0.10), Vector2(0.15, 0.40), Vector2(0.18, 0.40), Vector2(0.20, 0.80), Vector2(0.14, 0.80), Vector2(0.0, 0.70)], 18), laiton, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2 - 0.08, 0, 0))
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.3; k.height = 1.2
		c.shape = k; c.position.y = 0.6
		var b := StaticBody3D.new()
		b.collision_layer = 16; b.collision_mask = 0
		b.add_child(c)
		add_child(b)
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		if monde.occupe or monde.histoire.scene or monde.cam.jumelles or Engine.get_physics_frames() - monde.cam.pose_a < 20 or h.global_position.distance_to(global_position) > 1.8: return
		monde.ui.invite(self, "regarder au loin" if on else "une longue-vue rouillée")
		if on and h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			Jeu.son("miroir", 0.8)
			monde.cam.vise(global_position + Vector3.UP * 1.45, rotation.y)

# ---------------------------------------------------------------- là où un éclat a repeint, les papillons de papier reviennent
class Papillons extends Reveil:
	const TONS := ["f7cf4a", "6fb7ee", "f28a6a", "b79af0", "8fd06a", "f7a8c8"]
	var l := []
	var age := randf() * 20.0
	static var aile: ArrayMesh
	func construit() -> void:
		if aile == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var p := [Vector3(0, 0, 0.02), Vector3(0.11, 0, 0.13), Vector3(0.15, 0, 0.03), Vector3(0.07, 0, -0.01), Vector3(0.11, 0, -0.10), Vector3(0.0, 0, -0.04)]
			for k in [[0, 1, 2], [0, 2, 3], [0, 3, 5], [3, 4, 5]]:
				for i in [k[0], k[1], k[2], k[0], k[2], k[1]]: st.set_normal(Vector3.UP); st.add_vertex(p[i])
			aile = st.commit()
		for i in 5:
			var n := Formes.noeud(self)
			var m := Formes.matiere(Color(TONS[(i + int(absf(position.x) * 3.0)) % 6]), 0.25, false)
			var g := Formes.pose(n, aile, m); var d := Formes.pose(n, aile, m, Vector3.ZERO, Vector3(-1, 1, 1))
			for x in [g, d]: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.visibility_range_end = 45.0
			l.append([n, g, d, randf() * TAU, 1.2 + 2.6 * randf(), 0.4 + 1.6 * randf()])
		visible = false
	func eveil(_vite: bool) -> void: on = true; visible = true
	func _process(dt: float) -> void:
		if not on or monde.heros.global_position.distance_squared_to(global_position) > 2500.0: return
		age += dt
		for q in l:
			var a: float = q[3] + age * (0.35 + 0.08 * q[5])
			var p := Vector3(sin(a) * q[4] + 0.6 * sin(age * 0.7 + q[3]), q[5] + 0.45 * sin(age * 1.3 + q[3] * 3.0), cos(a * 1.1) * q[4])
			var d: Vector3 = p - q[0].position
			q[0].position = p
			if d.length() > 0.0005: q[0].rotation.y = lerp_angle(q[0].rotation.y, atan2(d.x, d.z), 0.1)
			var b := 0.9 * sin(age * 15.0 + q[3] * 5.0)
			q[1].rotation.z = b; q[2].rotation.z = -b
