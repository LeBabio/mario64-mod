class_name Objets
# La fabrique : d'une ligne du fichier de niveau à un objet du jeu.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"goutte": return Goutte.new(monde, false)
		"vermillon": return Goutte.new(monde, true)
		"eclat": return Eclat.new(monde, o)
		"tache": return Tache.new(monde)
		"gomme": return Gomme.new(monde)
		"pantin": return Pantin.new(monde, o["texte"])
		"miroir": return Miroir.new(monde, int(o["id"]))
		"caisse": return Caisse.new(monde)
		"arbre": return Arbre.new(o["taille"])
		"toile": return Toile.new(monde, o["vers"])
		"sortie": return Sortie.new(monde, o["vers"])
	push_warning("objet inconnu : %s" % o["genre"])
	return null

# ---------------------------------------------------------------- les gouttes de peinture
class Goutte extends Node3D:
	static var forme: ArrayMesh
	static var jaune: ShaderMaterial
	static var rouge: ShaderMaterial
	var monde
	var rare: bool
	var m: MeshInstance3D
	var saute := Vector3.ZERO          # lancée par un ennemi ou une caisse
	var vole := false
	var age := 0.0
	func _init(w, r: bool) -> void:
		monde = w
		rare = r
	func _ready() -> void:
		if forme == null:
			var p := []
			for i in 13:
				var a := PI * i / 12.0
				p.append(Vector2(0.2 * sin(a) * (1.0 - 0.45 * i / 12.0), -0.2 * cos(a) + 0.16 * pow(i / 12.0, 3)))
			forme = Formes.tour(p, 14)
			jaune = Formes.matiere(Color("f4b81f"), 0.22)
			rouge = Formes.matiere(Color("e23a2a"), 0.3)
		m = Formes.pose(self, forme, rouge if rare else jaune, Vector3.ZERO, Vector3.ONE * (1.45 if rare else 1.0))
		m.visibility_range_end = 75.0
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		age = randf() * 6.0
	func _process(dt: float) -> void:
		age += dt
		m.position.y = sin(age * 2.4) * 0.07
		m.rotation.y += dt * 2.0
		m.scale.y = (1.45 if rare else 1.0) * (1.0 + 0.06 * sin(age * 4.8))
	func _physics_process(dt: float) -> void:
		if vole:
			saute.y -= 24.0 * dt
			var a := global_position
			var b := a + saute * dt
			var h: Dictionary = monde.heros._rayon(a, b + Vector3.DOWN * 0.4)
			if h.is_empty(): global_position = b
			else:
				global_position = h.position + h.normal * 0.45
				if h.normal.y > 0.5 and saute.length() < 4.0: vole = false
				saute = saute.bounce(h.normal) * 0.5
			if global_position.y < monde.fond: queue_free()
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if absf(d.y) < 1.25 and Vector2(d.x, d.z).length() < (0.95 if rare else 0.85) and (not vole or saute.y < 2.0):
			if rare: monde.vermillon()
			else:
				Jeu.son("goutte", 1.0 + 0.02 * (monde.gouttes % 5))
				monde.goutte()
			Formes.particules(get_parent(), global_position, Color("e23a2a") if rare else Color("f4b81f"), 7, 3.5, 0.07, 0.4)
			queue_free()

static func jeter_gouttes(monde, p: Vector3, n: int) -> void:
	for i in n:
		var g := Goutte.new(monde, false)
		g.vole = true
		var a := TAU * i / n + randf() * 0.5
		g.saute = Vector3(cos(a) * 2.4, 7.5, sin(a) * 2.4)
		g.position = p
		monde.lieu.add_child(g)

# ---------------------------------------------------------------- les éclats de couleur
class Eclat extends Node3D:
	var monde
	var id: int
	var titre: String
	var condition: String
	var actif := true
	var m: Node3D
	var mat: ShaderMaterial
	var age := 0.0
	var lumiere: OmniLight3D
	func _init(w, o: Dictionary) -> void:
		monde = w
		id = int(o["id"])
		titre = o["nom"]
		condition = o.get("condition", "")
	func _ready() -> void:
		add_to_group("eclats")
		m = Formes.noeud(self)
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/eclat.gdshader")
		var deja: bool = Jeu.a("eclats", monde.nom, id)
		mat.set_shader_parameter("pris", 1.0 if deja else 0.0)
		var trait_ := Formes.matiere(Color.WHITE).next_pass
		mat.next_pass = trait_
		# un cristal : un grand éclat et des petits autour
		var grand := Formes.tour([Vector2(0.0, -0.62), Vector2(0.34, 0.02), Vector2(0.22, 0.3), Vector2(0.0, 0.66)], 6)
		Formes.pose(m, grand, mat)
		for i in 4:
			var a := TAU * i / 4.0
			Formes.pose(m, grand, mat, Vector3(cos(a) * 0.55, -0.12 + 0.12 * (i % 2), sin(a) * 0.55), Vector3.ONE * 0.36, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
		lumiere = OmniLight3D.new()
		lumiere.light_color = Color(1.0, 0.85, 0.6)
		lumiere.light_energy = 0.0 if deja else 1.6
		lumiere.omni_range = 5.0
		add_child(lumiere)
		if condition != "":
			actif = false
			visible = false
	func apparait() -> void:
		actif = true
		visible = true
		Jeu.son("miroir")
		Formes.particules(monde.lieu, global_position, Color("f2c233"), 24, 7.0)
		m.scale = Vector3.ONE * 0.01
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Jeu.message.emit("Un éclat est apparu !", 2.0)
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation.y += dt * 1.6
		m.position.y = sin(age * 1.8) * 0.12
		if not actif:
			if condition == "vermillon" and monde.vermillons >= 8 or condition == "miroirs" and Jeu.nombre("miroirs", monde.nom) >= 3: apparait()
			return
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if absf(d.y) < 1.4 and Vector2(d.x, d.z).length() < 1.15 and not monde.occupe and monde.heros.etat != Heros.E.FIGE:
			Formes.particules(monde.lieu, global_position, Color("f2c233"), 20, 7.0)
			Formes.particules(monde.lieu, global_position, Color("1f8a8c"), 20, 6.0)
			Formes.particules(monde.lieu, global_position, Color("d8402b"), 20, 5.0)
			monde.eclat_pris(self, id, titre)
			queue_free()

# ---------------------------------------------------------------- la tache d'encre : elle rôde, bondit, éclate en couleur
class Tache extends CharacterBody3D:
	const COULEURS := [Color("d8402b"), Color("1f8a8c"), Color("f2c233"), Color("7a62c9"), Color("6eb23a")]
	var monde
	var rayon := 0.5
	var corps: Node3D
	var yeux: Array[Node3D] = []
	var depart := Vector3.ZERO
	var cap := 0.0
	var vy := 0.0
	var age := randf() * 5.0
	var mode := "rode"
	var t := 0.0
	var poussee := Vector3.ZERO
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("taches")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.3
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.42
		c.shape = s
		c.position.y = 0.43
		add_child(c)
		depart = global_position
		cap = randf() * TAU
		corps = Formes.noeud(self)
		var encre := Formes.matiere(Color("2b2140"))
		Formes.pose(corps, Formes.tour([Vector2(0.0, 0.0), Vector2(0.60, 0.0), Vector2(0.64, 0.07), Vector2(0.52, 0.2), Vector2(0.48, 0.42), Vector2(0.40, 0.64),
			Vector2(0.25, 0.80), Vector2(0.10, 0.92), Vector2(0.03, 1.08), Vector2(0.0, 1.12)], 16), encre)
		for i in 5:                     # les coulures du bas
			var a := TAU * i / 5.0 + 0.4
			Formes.pose(corps, Formes.boule(0.17, 10), encre, Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), Vector3(1, 0.5, 1))
		for s2 in [-1, 1]:
			var o := Formes.pose(corps, Formes.boule(0.13, 14), Formes.matiere(Color("fdf6e6"), 0.3, false), Vector3(s2 * 0.17, 0.56, 0.36), Vector3(0.9, 1.15, 0.6))
			Formes.pose(o, Formes.boule(0.055, 10), Formes.matiere(Color("20182c"), 0.0, false), Vector3(0, 0, 0.1))
			yeux.append(o)
			Formes.pose(corps, Formes.boite(Vector3(0.2, 0.045, 0.05)), encre, Vector3(s2 * 0.17, 0.72, 0.42), Vector3.ONE, Vector3(0, 0, s2 * 0.45))
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt
		age += dt
		var vit := 1.3
		match mode:
			"rode":
				if t > 2.5:
					t = 0.0
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 5.0 else randf() * TAU
				if plat.length() < 8.5 and absf(d.y) < 3.0 and h.etat != Heros.E.FIGE:
					mode = "vu"
					t = 0.0
					vy = 6.0
					Jeu.son("menu", 0.6, 0.6)
			"vu":
				vit = 0.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 9.0 * dt)
				if t > 0.55: mode = "court"
			"court":
				vit = 5.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.4 * dt)
				if plat.length() > 13.0 or absf(d.y) > 6.0 or global_position.distance_to(depart) > 22.0:
					mode = "rode"
					t = 0.0
		var av := Vector3(sin(cap), 0, cos(cap))
		if is_on_floor() and h._rayon(global_position + av * 0.9 + Vector3.UP * 0.5, global_position + av * 0.9 + Vector3.DOWN * 1.4).is_empty():
			vit = 0.0                       # pas de saut dans le vide
			if mode == "rode": cap += 2.5 * dt
		poussee = poussee.move_toward(Vector3.ZERO, 20.0 * dt)
		vy = maxf(vy - 26.0 * dt, -25.0)
		velocity = av * vit + poussee + Vector3(0, vy, 0)
		move_and_slide()
		if is_on_floor(): vy = maxf(vy, -1.0) if vy < 0 else vy
		rotation.y = cap
		var o := sin(age * (11.0 if mode == "court" else 5.0))
		corps.scale = Vector3(1.0 - 0.07 * o, 1.0 + 0.10 * o, 1.0 - 0.07 * o)
		corps.rotation.x = 0.16 if mode == "court" else 0.0
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.3:
			eclate(false)
			return
		# la rencontre
		if plat.length() < 0.95 and d.y < 1.15 and d.y > -1.3 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE]:
			if h.vy < -0.5 and d.y > 0.35 and h.etat == Heros.E.AIR:
				h.rebond()
				eclate(true)
			elif h.blesser(global_position):
				poussee = -plat.normalized() * 6.0
				mode = "rode"
				t = 0.0
	func frappe(_genre: String, _h) -> void: eclate(true)
	func eclate(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", randf_range(0.9, 1.15))
		var c: Color = COULEURS[randi() % COULEURS.size()]
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, c, 22, 7.0, 0.14)
		if gagne:
			Objets.flaque(monde, global_position, c)
			Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 2)
		queue_free()

# une flaque de couleur qui reste au sol
static func flaque(monde, p: Vector3, c: Color) -> void:
	var h: Dictionary = monde.heros._rayon(p + Vector3.UP * 0.5, p + Vector3.DOWN * 2.0)
	if h.is_empty(): return
	var f := Node3D.new()
	monde.lieu.add_child(f)
	f.global_position = h.position + h.normal * 0.02
	f.quaternion = Quaternion(Vector3.UP, h.normal)
	var m := Formes.matiere(c, 0.1, false)
	for i in 7:
		var a := TAU * i / 7.0 + randf() * 0.6
		var r := 0.0 if i == 0 else randf_range(0.4, 0.95)
		var t := 0.62 if i == 0 else randf_range(0.14, 0.36)
		Formes.pose(f, Formes.cylindre(t, t * 0.92, 0.02, 14), m, Vector3(cos(a) * r, 0.004 * i, sin(a) * r))
	f.scale = Vector3(0.1, 1, 0.1)
	f.create_tween().tween_property(f, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- la gomme : elle attend en l'air, et s'écrase sur qui passe dessous
class Gomme extends AnimatableBody3D:
	var monde
	var rayon := 1.0
	var bas_y := 0.0
	var haut_y := 0.0
	var pret := false
	var mode := "guette"
	var t := 0.0
	var vy := 0.0
	var m: Node3D
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("gommes")
		sync_to_physics = false
		collision_layer = 0                 # (solide une fois le sol trouvé)
		collision_mask = 0
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.9, 1.7, 1.3)
		c.shape = b
		c.position.y = 0.85
		add_child(c)
		m = Formes.noeud(self)
		var rose := Formes.matiere(Color("ee8f9d"))
		var bleu := Formes.matiere(Color("5a78c8"))
		Formes.pose(m, Formes.boite(Vector3(1.86, 0.85, 1.26)), rose, Vector3(0, 0.425, 0))
		Formes.pose(m, Formes.boite(Vector3(1.96, 0.75, 1.36)), bleu, Vector3(0, 1.2, 0))
		Formes.pose(m, Formes.boite(Vector3(1.97, 0.12, 1.37)), Formes.matiere(Color("fdf6e6"), 0.0, false), Vector3(0, 1.2, 0))
		for s in [-1, 1]:
			Formes.pose(m, Formes.boule(0.15, 12), Formes.matiere(Color("fdf6e6"), 0.3, false), Vector3(s * 0.36, 0.58, 0.62), Vector3(1, 0.8, 0.5))
			Formes.pose(m, Formes.boule(0.07, 10), Formes.matiere(Color("20182c"), 0, false), Vector3(s * 0.34, 0.55, 0.69), Vector3(1, 1, 0.5))
			Formes.pose(m, Formes.boite(Vector3(0.42, 0.09, 0.08)), Formes.matiere(Color("8c3f52"), 0, false), Vector3(s * 0.36, 0.74, 0.65), Vector3.ONE, Vector3(0, 0, s * 0.4))
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		if not pret:
			var r: Dictionary = h._rayon(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 12.0)
			if r.is_empty() and t < 1.0:
				t += dt
				return
			pret = true
			collision_layer = 1
			bas_y = r.position.y if not r.is_empty() else global_position.y
			haut_y = bas_y + 3.6
			global_position.y = haut_y
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt
		match mode:
			"guette":
				global_position.y = haut_y + sin(t * 2.0) * 0.12
				rotation.y = rotate_toward(rotation.y, atan2(plat.x, plat.z), 1.8 * dt)
				if plat.length() < 1.9 and d.y < 0.5:
					mode = "tremble"
					t = 0.0
			"tremble":
				m.position.x = sin(t * 70.0) * 0.06
				if t > 0.38:
					mode = "tombe"
					m.position.x = 0.0
					vy = 0.0
			"tombe":
				vy = minf(vy + 75.0 * dt, 26.0)
				global_position.y = maxf(bas_y, global_position.y - vy * dt)
				var l := global_basis.inverse() * d
				if absf(l.x) < 1.2 and absf(l.z) < 0.95 and d.y < 0.3 and d.y > -1.9: h.blesser(global_position, 2)
				if global_position.y <= bas_y + 0.01:
					mode = "pose"
					t = 0.0
					Jeu.son("pilon", 0.8, 0.9)
					if plat.length() < 14.0: monde.cam.secoue(0.3)
					Formes.particules(monde.lieu, global_position, Color("f7ecd6"), 16, 6.0)
			"pose":
				m.scale.y = lerpf(m.scale.y, 1.0 if t > 0.12 else 0.72, 1.0 - exp(-20.0 * dt))
				if t > 2.2:
					mode = "monte"
			"monte":
				m.scale.y = 1.0
				global_position.y = minf(haut_y, global_position.y + 2.2 * dt)
				if global_position.y >= haut_y - 0.01:
					mode = "guette"
					t = 0.0
	func frappe(genre: String, h) -> void:              # seule une attaque au sol, sur son dos, en vient à bout
		if genre != "pilon" or h.global_position.y < global_position.y + 1.4 or is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", 0.7)
		Formes.particules(monde.lieu, global_position + Vector3.UP, Color("ee8f9d"), 26, 8.0, 0.18)
		Formes.particules(monde.lieu, global_position + Vector3.UP, Color("5a78c8"), 26, 8.0, 0.18)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 1.2, 5)
		queue_free()

# ---------------------------------------------------------------- les pantins de bois : les habitants
class Pantin extends StaticBody3D:
	var monde
	var texte: String
	var tete: Node3D
	var bras: Array[Node3D] = []
	var corps: Node3D
	var angle0 := 0.0
	var age := randf() * 5.0
	func _init(w, s: String) -> void:
		monde = w
		texte = s
	func _ready() -> void:
		add_to_group("pantins")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.42
		k.height = 1.7
		c.shape = k
		c.position.y = 0.85
		add_child(c)
		angle0 = rotation.y
		var bois := Formes.matiere(Color("dba868"))
		var fonce := Formes.matiere(Color("a8703c"))
		var habit := Formes.matiere([Color("7a62c9"), Color("d8402b"), Color("3f7fc4"), Color("6eb23a")][absi(hash(texte)) % 4])
		corps = Formes.noeud(self)
		Formes.pose(corps, Formes.cylindre(0.34, 0.30, 0.07, 18), fonce, Vector3(0, 0.035, 0))
		Formes.pose(corps, Formes.cylindre(0.03, 0.03, 0.5), fonce, Vector3(0, 0.25, -0.1))
		for s in [-1, 1]:
			Formes.pose(corps, Formes.gelule(0.075, 0.34), bois, Vector3(s * 0.12, 0.55, 0))
			Formes.pose(corps, Formes.gelule(0.065, 0.34), bois, Vector3(s * 0.12, 0.27, 0))
			Formes.pose(corps, Formes.boule(0.075, 10), fonce, Vector3(s * 0.12, 0.40, 0))
		Formes.pose(corps, Formes.tour([Vector2(0, 0.62), Vector2(0.27, 0.62), Vector2(0.22, 0.85), Vector2(0.25, 1.05), Vector2(0.17, 1.2), Vector2(0.0, 1.22)], 16), habit)
		for s in [-1, 1]:
			var e := Formes.noeud(corps, Vector3(s * 0.29, 1.1, 0))
			Formes.pose(e, Formes.boule(0.08, 10), fonce)
			Formes.pose(e, Formes.gelule(0.06, 0.3), bois, Vector3(0, -0.17, 0))
			Formes.pose(e, Formes.gelule(0.055, 0.28), bois, Vector3(0, -0.42, 0.03))
			e.rotation.z = s * 0.2
			bras.append(e)
		tete = Formes.noeud(corps, Vector3(0, 1.25, 0))
		Formes.pose(tete, Formes.cylindre(0.06, 0.06, 0.1), fonce, Vector3(0, 0.02, 0))
		Formes.pose(tete, Formes.boule(0.22, 20), bois, Vector3(0, 0.27, 0), Vector3(0.92, 1.18, 0.95))
		for s in [-1, 1]: Formes.pose(tete, Formes.boule(0.032, 8), Formes.matiere(Color("20182c"), 0, false), Vector3(s * 0.08, 0.3, 0.195), Vector3(1, 1.4, 0.5))
		Formes.pose(tete, Formes.cylindre(0.23, 0.0, 0.3, 16), habit, Vector3(0, 0.63, 0))
	func _physics_process(dt: float) -> void:
		age += dt
		var d: Vector3 = monde.heros.global_position - global_position
		var pres: bool = Vector2(d.x, d.z).length() < 2.3 and absf(d.y) < 1.5
		var but := atan2(d.x, d.z) if Vector2(d.x, d.z).length() < 6.0 else angle0
		rotation.y = rotate_toward(rotation.y, but, 3.5 * dt)
		tete.rotation.z = sin(age * 1.7) * 0.07
		bras[1].rotation.z = 2.5 + sin(age * 7.0) * 0.35 if Vector2(d.x, d.z).length() < 9.0 and not pres else 0.2
		if pres and not monde.occupe: monde.ui.invite(self)
		if pres and monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			Jeu.son("parle")
			monde.pantins_dire(texte)

# ---------------------------------------------------------------- les miroirs endormis
class Miroir extends Node3D:
	var monde
	var id: int
	var rayon := 1.1
	var glace: ShaderMaterial
	var disque: Node3D
	func _init(w, i: int) -> void:
		monde = w
		id = i
	func _ready() -> void:
		add_to_group("frappable")
		disque = Formes.noeud(self)
		Formes.pose(disque, Formes.cylindre(1.35, 1.35, 0.09, 28), Formes.matiere(Color("e0a92e")), Vector3(0, 0.03, 0))
		glace = Formes.matiere(Color("8a8f9c"), 0.0, false)
		Formes.pose(disque, Formes.cylindre(1.15, 1.15, 0.04, 28), glace, Vector3(0, 0.07, 0))
		if Jeu.a("miroirs", monde.nom, id): _eveille()
	func _eveille() -> void:
		glace.set_shader_parameter("teinte", Color("8fe0f2"))
		glace.set_shader_parameter("lueur", 0.7)
		var r := MeshInstance3D.new()
		r.mesh = Formes.cylindre(0.9, 1.1, 40.0, 20)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.7, 0.95, 1.0, 0.16)
		r.material_override = m
		r.position.y = 20.0
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
	func frappe(genre: String, _h) -> void:
		if genre != "pilon" or Jeu.a("miroirs", monde.nom, id): return
		Jeu.noter("miroirs", monde.nom, id)
		Jeu.son("miroir")
		_eveille()
		Formes.particules(monde.lieu, global_position, Color("8fe0f2"), 26, 8.0)
		var n := Jeu.nombre("miroirs", monde.nom)
		Jeu.message.emit("Un miroir s'éveille ! %d / 3" % n, 2.0)

# ---------------------------------------------------------------- caisses, arbres
class Caisse extends StaticBody3D:
	var monde
	var rayon := 0.7
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("frappable")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3.ONE * 1.1
		c.shape = b
		c.position.y = 0.55
		add_child(c)
		var bois := Formes.matiere(Color("c98a45"))
		var fonce := Formes.matiere(Color("8f5a2a"), 0.0, false)
		Formes.pose(self, Formes.boite(Vector3.ONE * 1.06), bois, Vector3(0, 0.55, 0))
		for f in [Vector3(0, 0, 0), Vector3(0, PI / 2, 0)]:
			for y in [0.09, 1.01]: Formes.pose(self, Formes.boite(Vector3(1.12, 0.14, 1.12)), fonce, Vector3(0, y, 0))
			Formes.pose(self, Formes.boite(Vector3(0.12, 1.2, 1.1)), fonce, Vector3(0, 0.55, 0), Vector3.ONE, f + Vector3(0.0, 0, 0))
	func frappe(_genre: String, _h) -> void:
		if is_queued_for_deletion(): return
		Jeu.son("chute", 1.5)
		Jeu.son("splotch", 1.6, 0.4)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("c98a45"), 18, 6.0, 0.14)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 3)
		remove_from_group("frappable")
		queue_free()

class Arbre extends StaticBody3D:
	var taille: float
	static var tronc: ArrayMesh
	func _init(t) -> void: taille = t
	func _ready() -> void:
		collision_layer = 1
		if tronc == null:
			tronc = Formes.tour([Vector2(0.5, 0), Vector2(0.32, 0.4), Vector2(0.25, 1.4), Vector2(0.24, 2.6), Vector2(0.12, 3.4)], 10)
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.3 * taille
		k.height = 3.0 * taille
		c.shape = k
		c.position.y = 1.5 * taille
		add_child(c)
		var mo = load("res://scripts/monde.gd")
		Formes.pose(self, tronc, mo.matiere_unie(Color("7d5236")), Vector3.ZERO, Vector3.ONE * taille)
		var g := RandomNumberGenerator.new()
		g.seed = int(position.x * 13 + position.z * 7)
		var verts := [Color("4f9a35"), Color("5fae3c"), Color("3f8638"), Color("79bb45")]
		for i in 6:
			var a := TAU * i / 5.0
			var p := Vector3(cos(a) * 0.95, 3.3 + g.randf_range(-0.25, 0.35), sin(a) * 0.95) if i < 5 else Vector3(0, 4.35, 0)
			Formes.pose(self, Formes.boule(1.15 if i < 5 else 1.3, 14), mo.matiere_unie(verts[(i + g.randi() % 2) % 4], 0.012), p * taille, Vector3(1, 0.82, 1) * taille)

# ---------------------------------------------------------------- la toile : on saute dedans
class Toile extends Node3D:
	const L := 3.6
	const H := 2.7
	var monde
	var vers: String
	var mat: ShaderMaterial
	var onde := 0.0
	func _init(w, v: String) -> void:
		monde = w
		vers = v
	func _ready() -> void:
		add_to_group("toiles")
		var bois := Formes.matiere(Color("a8703c"))
		var or_ := Formes.matiere(Color("e0a92e"))
		var c := Formes.noeud(self, Vector3(0, 2.2, 0))
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/toile.gdshader")
		mat.set_shader_parameter("image", load("res://assets/textures/toile_%s.png" % vers))
		var q := QuadMesh.new()
		q.size = Vector2(L, H)
		Formes.pose(c, q, mat, Vector3(0, 0, 0.02))
		Formes.pose(c, Formes.boite(Vector3(L, H, 0.06)), bois, Vector3(0, 0, -0.05))
		for s in [-1, 1]:
			Formes.pose(c, Formes.boite(Vector3(0.2, H + 0.4, 0.2)), or_, Vector3(s * (L / 2 + 0.08), 0, 0))
			Formes.pose(c, Formes.boite(Vector3(L + 0.36, 0.2, 0.2)), or_, Vector3(0, s * (H / 2 + 0.08), 0))
			Formes.pose(self, Formes.boite(Vector3(0.14, 4.4, 0.14)), bois, Vector3(s * 1.2, 2.1, -0.4), Vector3.ONE, Vector3(-0.09, 0, s * 0.12))
		Formes.pose(self, Formes.boite(Vector3(L * 0.8, 0.14, 0.4)), bois, Vector3(0, 0.72, 0.0))
		Formes.pose(self, Formes.boite(Vector3(0.14, 4.3, 0.14)), bois, Vector3(0, 2.0, -1.0), Vector3.ONE, Vector3(0.22, 0, 0))
	func _physics_process(dt: float) -> void:
		onde = move_toward(onde, 0.0, dt * 0.7)
		var l: Vector3 = global_transform.affine_inverse() * (monde.heros.global_position + Vector3.UP * 0.75)
		if absf(l.x) < L / 2 and l.y > 0.8 and l.y < 3.7 and l.z < 0.6 and l.z > -0.5 and not monde.occupe:
			mat.set_shader_parameter("point", Vector2(l.x / L + 0.5, 0.5 - (l.y - 2.2) / H))
			onde = 1.0
			monde.heros.visible = false
			monde.aller(vers)
		mat.set_shader_parameter("onde", onde)

class Sortie extends Node3D:
	var monde
	var vers: String
	func _init(w, v: String) -> void:
		monde = w
		vers = v
	func _ready() -> void:
		var t := Toile.new(monde, vers)
		t.rotation.y = PI
		add_child(t)
