class_name ObjetsC
# Ce qui répond aux couleurs : treilles et bourgeons (le vert), braséros et murs de papier (le rouge) ; et ce qui voyage.
# Ce qu'on a peint le reste pour toujours : c'est noté dans les étapes de la partie.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"lierre": return Lierre.new(monde, o)
		"bourgeon": return Bourgeon.new(monde, o)
		"brasero": return Brasero.new(monde, o)
		"papier": return ObjetsU.PapierMouille.new(monde, o) if o.has("mouille") else Papier.new(monde, o)
		"nacelle": return Nacelle.new(monde, o)
		"ballon": return Ballon.new(monde, o)
		"roi": return Roi.new(monde, o)
		"lumiere": return Lumiere.new(monde, o)
		"soufflet": return Soufflet.new(monde, o)
		"grande_roue": return GrandeRoue.new(monde, o)
		"manege": return Manege.new(monde, o)
		"wagon": return Wagon.new(monde, o)
		"defi": return Defi.new(monde, o)
		"guirlande": return Guirlande.new(monde, o)
	return null

# ---------------------------------------------------------------- la base : une chose qu'on peint
class Peignable extends StaticBody3D:
	var monde
	var o: Dictionary
	var couleur := "vert"
	var vif := false
	var portee := 1.8
	var au_sol := false                # une lumière, un trait par terre : il suffit de peindre à son pied, ou de l'entourer
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func au_cercle(k: String) -> void:
		if au_sol and not vif and k == couleur: peint_en(k, global_position)
	func cle() -> String: return "%s_%s_%d" % [o["genre"], monde.nom, int(o["id"])]
	func _ready() -> void:
		collision_layer = 0
		collision_mask = 0
		construit()
		if Jeu.fait(cle()): _eveille(true)
		else: add_to_group("peignables")
		if au_sol: add_to_group("cerclables")
	func construit() -> void: pass
	func eveil(_vite: bool) -> void: pass
	func _eveille(vite: bool) -> void:
		vif = true
		remove_from_group("peignables")
		eveil(vite)
	func consigne() -> String: return "peindre"
	func refus() -> String: return "Il faudrait du %s" % couleur
	func devant(h) -> bool:                    # Ocre est-il devant, tourné vers elle ?
		if h.couleur == "": return false
		var d: Vector3 = global_position - h.global_position
		var p := Vector3(d.x, 0, d.z)
		return absf(d.y) < 2.0 and p.length() < portee and (p.length() < 0.7 or p.normalized().dot(h.avant()) > 0.3)
	func peint_en(_c: String, _p: Vector3) -> void:
		Jeu.faire(cle())
		_eveille(false)
	func touche(p: Vector3) -> bool: return p.distance_to(global_position + Vector3.UP * 0.8) < 1.5      # (une étincelle)

# ---------------------------------------------------------------- l'étincelle (jaune + rouge) : elle vole, et allume de loin ce qui attend du feu ou de la lumière
class Etincelle extends Node3D:
	var monde
	var vitesse := Vector3.ZERO
	var age := 0.0
	var m: MeshInstance3D
	func _init(w) -> void: monde = w
	func _ready() -> void:
		var mat := Formes.matiere(Color("ff9a3a"), 1.0, false)
		mat.set_shader_parameter("vivant", 1.0)
		m = Formes.pose(self, Formes.boule(0.2, 10), mat)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.35)
		l.light_energy = 2.2
		l.omni_range = 7.0
		add_child(l)
	func _physics_process(dt: float) -> void:
		age += dt
		vitesse.y -= 8.0 * dt
		var a := global_position
		var b := a + vitesse * dt
		m.scale = Vector3.ONE * (1.0 + 0.2 * sin(age * 40.0))
		if fmod(age, 0.05) < dt: Formes.particules(monde.lieu, a, Color("ffb24a"), 2, 1.5, 0.08, 0.4)
		for o in get_tree().get_nodes_in_group("peignables"):
			if o.couleur in ["rouge", "jaune", "orange"] and o.touche(b): o.peint_en(o.couleur, b); _eclate(); return
		for t in get_tree().get_nodes_in_group("frappable"):
			if t is Duel and t.mode == "joue" and t.centre().distance_to(b) < 0.9: t.frappe("etincelle", monde.heros); _eclate(); return
			if t is Objets.Tache and t.global_position.distance_to(b) < (1.3 if t.encre == "bleu" else 0.9): t.frappe("etincelle", monde.heros); _eclate(); return
		if monde.eau_a(b) > b.y: global_position = b; Jeu.son("plouf", 1.5, 0.5); _eclate(false); return      # dans l'eau, elle s'éteint
		var r: Dictionary = monde.heros._rayon(a, b)
		if not r.is_empty(): global_position = r.position + r.normal * 0.12; _eclate(); return
		if age > 2.2: _eclate(); return
		global_position = b
	func _eclate(flaque := true) -> void:
		if Duel.en_cours: Duel.en_cours.colorie(global_position, "orange", 1.7)
		elif flaque: _flaque()
		Encres.bruit(monde, global_position)
		Formes.particules(monde.lieu, global_position, Color("ff9a3a"), 22, 6.0, 0.12)
		Jeu.son("feu", 1.3, 0.6)
		queue_free()
	func _flaque() -> void:                                      # elle éclabousse le sol : une vraie flaque, qui reste (contre un mur, elle coule au pied)
		var r: Dictionary = monde.heros._rayon(global_position + Vector3.UP * 0.1, global_position + Vector3.DOWN * 7.0)
		if r.is_empty() or r.normal.y < 0.45 or monde.eau_a(r.position) > r.position.y: return
		var p: Vector3 = r.position
		var tr: Trace = monde.trace
		var h: Heros = monde.heros
		tr.nouveau_trait()
		var gouttes := []                                          # des éclaboussures tout autour
		for i in 5: gouttes.append([p + Vector3(cos(TAU * i / 5.0 + p.x), 0, sin(TAU * i / 5.0 + p.x)) * randf_range(1.75, 2.3), randf_range(0.28, 0.5)])
		var verse := func(k: int):
			var o := tr.poser(p, "orange", [0.7, 1.15, 1.55][k])
			if o != "orange": h.melange_vu(p, "orange", o)
			if k == 1: for g in gouttes: tr.poser(g[0], "orange", g[1])
		verse.call(0)
		var tw := tr.create_tween()                                # elle s'étale en trois fois
		for k in [1, 2]: tw.tween_interval(0.07); tw.tween_callback(verse.bind(k))
		Jeu.son("flaque", randf_range(0.92, 1.08))
		if global_position.y - p.y > 0.8: for i in 6: Formes.particules(monde.lieu, global_position.lerp(p, i / 6.0), Color("f58a2a"), 3, 1.2, 0.09, 0.5)
		Formes.particules(monde.lieu, p + Vector3.UP * 0.1, Color("f58a2a"), 18, 5.0, 0.13, 0.7)

# ---------------------------------------------------------------- la treille : peinte en vert, le lierre pousse et on l'escalade
class Lierre extends Peignable:
	var l := 4.0
	var h := 8.0
	var feuilles: MultiMeshInstance3D
	func construit() -> void:
		add_to_group("lierres")
		l = float(o["l"]); h = float(o["h"])
		var bois := Formes.matiere(Color("b98550"))
		var n := maxi(2, roundi(l / 1.3))
		for i in n + 1: Formes.pose(self, Formes.boite(Vector3(0.10, h, 0.08)), bois, Vector3(-l / 2 + l * i / n, h / 2, 0.10))
		var m := maxi(2, roundi(h / 1.3))
		for i in m + 1: Formes.pose(self, Formes.boite(Vector3(l + 0.2, 0.09, 0.07)), bois, Vector3(0, minf(h - 0.05, h * i / m + 0.05), 0.14))
		var g := RandomNumberGenerator.new()
		g.seed = hash(cle())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var f := Formes.boule(0.30, 8)
		mm.mesh = f
		mm.instance_count = int(l * h * 4.0)
		for i in mm.instance_count:
			var p := Vector3(g.randf_range(-l / 2, l / 2), g.randf_range(0.1, h), g.randf_range(0.10, 0.24))
			var t := g.randf_range(0.7, 1.25)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), 0, g.randf() * TAU)).scaled(Vector3(t, t * 1.3, t * 0.45)), p))
			mm.set_instance_color(i, Color("f0a8c0") if i % 17 == 0 else Color("4f9a3a").lerp(Color("8fcf55"), g.randf()))
		feuilles = MultiMeshInstance3D.new()
		feuilles.multimesh = mm
		var mat := Formes.matiere(Color.WHITE, 0.0, false)
		mat.set_shader_parameter("par_sommet", true)
		mat.set_shader_parameter("vivant", 1.0)
		feuilles.material_override = mat
		feuilles.visible = false
		add_child(feuilles)
	func normale() -> Vector3: return global_basis.z.normalized()
	func contient(p: Vector3) -> bool:
		var q := to_local(p)
		return absf(q.x) < l / 2 + 0.2 and q.y > -0.6 and q.y < h + 0.5 and q.z > -0.3 and q.z < 1.0
	func devant(q) -> bool:
		var p := to_local(q.global_position)
		return Jeu.fait("nuit") and absf(p.x) < l / 2 + 0.6 and absf(p.y) < 2.0 and p.z > -0.2 and p.z < 2.6 and q.avant().dot(normale()) < 0.0
	func consigne() -> String: return "faire pousser" if Jeu.partie["pigments"].has("vert") else "une treille nue..."
	func eveil(vite: bool) -> void:
		feuilles.visible = true
		if vite: return
		Jeu.son("pousse")
		feuilles.scale = Vector3(1, 0.02, 1)
		create_tween().tween_property(feuilles, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		Jeu.message.emit("Le lierre a poussé : cours contre lui pour grimper !", 3.0)

# ---------------------------------------------------------------- le bourgeon : peint en vert, il s'ouvre et renvoie en l'air
class Bourgeon extends Peignable:
	var petales: Array[Node3D] = []
	var coeur: Node3D
	var tasse := 0.0
	func construit() -> void:
		var tige := Formes.matiere(Color("4f9a3a"))
		Formes.pose(self, Formes.cylindre(0.62, 0.42, 0.5, 14), tige, Vector3(0, 0.22, 0))
		coeur = Formes.noeud(self, Vector3(0, 0.5, 0))
		var c := Formes.matiere(Color("f2c233"))
		Formes.pose(coeur, Formes.boule(0.62, 16), c, Vector3.ZERO, Vector3(1, 0.42, 1))
		var ros := Formes.matiere(Color("ec7fa6"))
		for i in 7:
			var n := Formes.noeud(coeur)
			n.rotation.y = TAU * i / 7
			var p := Formes.noeud(n, Vector3(0, 0, 0.35))
			Formes.pose(p, Formes.boule(0.55, 12), ros, Vector3(0, 0, 0.55), Vector3(0.75, 0.22, 1.15))
			p.rotation.x = -1.45
			petales.append(p)
	func consigne() -> String: return "faire éclore" if Jeu.partie["pigments"].has("vert") else "un bourgeon endormi..."
	func eveil(vite: bool) -> void:
		for p in petales:
			if vite: p.rotation.x = -0.16
			else: create_tween().tween_property(p, "rotation:x", -0.16, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not vite: Jeu.son("pousse", 1.3)
	func _physics_process(dt: float) -> void:
		tasse = move_toward(tasse, 0.0, dt * 2.5)
		coeur.scale.y = 1.0 - 0.6 * tasse * absf(cos(tasse * 9.0))
		if not vif: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if Vector2(d.x, d.z).length() < 1.45 and d.y > 0.0 and d.y < 0.95 and h.vy <= 0.5 and h.etat in [Heros.E.AIR, Heros.E.SOL, Heros.E.PILON, Heros.E.AVION, Heros.E.GLISSE]:
			h.vh *= 0.5
			h.global_position.y = global_position.y + 0.95
			h.etat = Heros.E.AIR
			h.rebondir(float(o.get("force", 27.0)) * 0.894)
			tasse = 1.0

# ---------------------------------------------------------------- le braséro : peint en rouge, il brûle et souffle de l'air chaud
class Brasero extends Peignable:
	var haut := 12.0
	var r := 2.2
	var flammes: Node3D
	var air: CPUParticles3D
	func construit() -> void:
		couleur = "rouge"
		haut = float(o.get("haut", 12.0)); r = float(o.get("r", 2.2))
		portee = 2.2
		collision_layer = 1
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.75; k.height = 0.7
		c.shape = k
		c.position.y = 0.35
		add_child(c)
		var fer := Formes.matiere(Color("5a5260"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.40, 0.16), Vector2(0.34, 0.30), Vector2(0.80, 0.56), Vector2(0.90, 0.72), Vector2(0.74, 0.70), Vector2(0.0, 0.56)], 18), fer)
		Formes.pose(self, Formes.boule(0.6, 12), Formes.matiere(Color("3a3238")), Vector3(0, 0.56, 0), Vector3(1.1, 0.3, 1.1))
		flammes = Formes.noeud(self, Vector3(0, 0.6, 0))
		for i in 4:
			var m := Formes.matiere([Color("ec4a34"), Color("f58a2a"), Color("ffc93a"), Color("f58a2a")][i], 1.0, false)
			m.set_shader_parameter("vivant", 1.0)
			var a := TAU * i / 4
			var f := Formes.tour([Vector2(0.0, 0.0), Vector2(0.30, 0.20), Vector2(0.22, 0.55), Vector2(0.0, 1.15)], 10)
			Formes.pose(flammes, f, m, Vector3(cos(a), 0, sin(a)) * (0.0 if i == 2 else 0.30), Vector3.ONE * (1.25 if i == 2 else 0.85))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.65, 0.35)
		l.light_energy = 1.6
		l.omni_range = 8.0
		l.position.y = 0.9
		flammes.add_child(l)
		air = CPUParticles3D.new()
		air.mesh = Formes.boule(0.09, 6)
		var ma := Formes.matiere(Color("ffcf8a"), 0.8, false)
		ma.set_shader_parameter("vivant", 1.0)
		air.mesh.material = ma
		air.amount = int(12 + haut * 1.6)
		air.lifetime = haut / 6.5
		air.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		air.emission_sphere_radius = r * 0.7
		air.direction = Vector3.UP
		air.spread = 3.0
		air.gravity = Vector3.ZERO
		air.initial_velocity_min = 5.5
		air.initial_velocity_max = 7.5
		air.position.y = 0.8
		add_child(air)
		flammes.visible = false
		air.emitting = false
		air.visible = false
	func consigne() -> String: return "allumer" if Jeu.partie["pigments"].has("rouge") else "un braséro éteint..."
	func eveil(vite: bool) -> void:
		add_to_group("souffles")
		flammes.visible = true
		air.visible = true
		air.emitting = true
		if vite: return
		Jeu.son("feu")
		Jeu.message.emit("L'air chaud monte : saute, puis garde « %s » en l'air pour planer !" % Jeu.touche("saut"), 4.0)
		monde.histoire.brasero_allume.call_deferred()
	func souffle(p: Vector3) -> float:
		var d := p - global_position
		if d.y < -0.5 or d.y > haut + 1.0 or Vector2(d.x, d.z).length() > r: return 0.0
		return clampf((haut - d.y) * 3.0, 0.2, 9.5)
	func _process(_dt: float) -> void:
		if flammes.visible:
			var q := Time.get_ticks_msec() * 0.001
			for i in 4: flammes.get_child(i).scale.y = (1.25 if i == 2 else 0.85) * (1.0 + 0.22 * sin(q * (9.0 + i * 2.3) + i))

# ---------------------------------------------------------------- le papier : le Blanc a fait des murs ; le rouge les brûle
class Papier extends Peignable:
	var l := 4.0
	var h := 4.0
	var feuille: Node3D
	var mat: ShaderMaterial
	func construit() -> void:
		couleur = "rouge"
		add_to_group("papiers")
		l = float(o["l"]); h = float(o["h"])
		collision_layer = 1
		var c := CollisionShape3D.new()
		c.position.y = h / 2
		if o.get("rond", false):                       # un bouchon de papier, dans un goulot
			var r := CylinderShape3D.new()
			r.radius = l / 2; r.height = 0.5
			c.shape = r
			c.rotation.x = PI / 2
		else:
			var b := BoxShape3D.new()
			b.size = Vector3(l, h, 0.5)
			c.shape = b
		add_child(c)
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/papier.gdshader")
		mat.set_shader_parameter("rond", o.get("rond", false))
		mat.set_shader_parameter("taille", Vector2(l, h))
		feuille = Formes.noeud(self)
		var q := QuadMesh.new()
		q.size = Vector2(l, h)
		q.subdivide_width = int(l * 2)
		q.subdivide_depth = int(h * 2)
		Formes.pose(feuille, q, mat, Vector3(0, h / 2, 0.0))
	func devant(q) -> bool:
		var p := to_local(q.global_position)
		return Jeu.fait("nuit") and absf(p.x) < l / 2 + 0.3 and p.y > -1.5 and p.y < h and absf(p.z) < 2.4 and q.avant().dot(global_basis.z) * p.z < 0.0
	func consigne() -> String: return "brûler" if Jeu.partie["pigments"].has("rouge") else "un mur de papier..."
	func eveil(vite: bool) -> void:
		collision_layer = 0
		if vite: queue_free(); return
		Jeu.son("papier")
		create_tween().tween_method(func(k): mat.set_shader_parameter("brule", k), 0.0, 1.3, 1.1)
		get_tree().create_timer(1.15).timeout.connect(queue_free)
		monde.histoire.papier_brule.call_deferred()
	func peint_en(c: String, p: Vector3) -> void:
		var q := to_local(p)
		mat.set_shader_parameter("point", Vector2(q.x / l + 0.5, 1.0 - clampf((q.y + 0.8) / h, 0.0, 1.0)))
		super(c, p)

# ---------------------------------------------------------------- une nacelle qui va et vient (grande roue, wagonnet, plateau)
class Nacelle extends AnimatableBody3D:
	var o: Dictionary
	var pts: Array[Vector3] = []
	var a0 := Vector3.ZERO
	var t := 0.0
	func _init(_w, d: Dictionary) -> void: o = d
	func _ready() -> void:
		sync_to_physics = false
		collision_layer = 1
		collision_mask = 0
		a0 = position
		t = float(o.get("phase", 0.0))
		var r: float = o.get("r", 1.6)
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = r; k.height = 0.4
		c.shape = k
		c.position.y = -0.2
		add_child(c)
		var teinte := Color(o.get("teinte", "e2574c"))
		Formes.pose(self, Formes.tour([Vector2(0, -0.55), Vector2(r * 0.55, -0.5), Vector2(r * 0.94, -0.25), Vector2(r, -0.08), Vector2(r * 0.95, 0.0), Vector2(0, 0.0)], 26), Formes.matiere(teinte))
		var bord := TorusMesh.new()
		bord.inner_radius = r - 0.12; bord.outer_radius = r + 0.06
		Formes.pose(self, bord, Formes.matiere(Color("f4d27a")), Vector3(0, -0.10, 0))
	func ou(q: float) -> Vector3:
		if o.has("cercle"):                    # une grande roue : un cercle debout
			var c: float = o["cercle"]
			var a := TAU * q
			return Vector3(sin(a) * c * cos(deg_to_rad(float(o.get("plan", 0.0)))), c - cos(a) * c, -sin(a) * c * sin(deg_to_rad(float(o.get("plan", 0.0)))))
		var v := Vector3(o["vers"][0], o["vers"][1], o["vers"][2])
		var k := 0.5 - 0.5 * cos(TAU * q)
		return v * smoothstep(0.08, 0.92, k)
	func _physics_process(dt: float) -> void:
		t += dt / float(o["duree"])
		position = a0 + ou(t)

# ---------------------------------------------------------------- la montgolfière du bourg : elle mène à la Fête
class Ballon extends StaticBody3D:
	var monde
	var o: Dictionary
	var corps: Node3D
	var age := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		collision_layer = 1
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 1.0; k.height = 1.1
		c.shape = k
		c.position.y = 0.55
		add_child(c)
		corps = Formes.noeud(self)
		var osier := Formes.matiere(Color("c08a4c"))
		Formes.pose(corps, Formes.tour([Vector2(0, 0.0), Vector2(0.85, 0.0), Vector2(1.02, 0.95), Vector2(1.10, 1.05), Vector2(0.95, 1.05), Vector2(0.80, 0.2), Vector2(0, 0.2)], 20), osier)
		for i in 6:
			var a := TAU * i / 6
			var q := Formes.pose(corps, Formes.cylindre(0.025, 0.025, 3.55, 6), osier, Vector3(cos(a) * 1.24, 2.74, sin(a) * 1.24))
			q.rotation = Vector3(sin(a) * 0.142, 0, -cos(a) * 0.142)
		var cs := [Color("ec5a48"), Color("fbe9c4"), Color("f2b63c"), Color("fbe9c4")]
		var prof := [Vector2(0.75, 3.8), Vector2(1.46, 4.44)]                    # un col étroit, puis une grosse boule bien ronde
		for j in 15: var a := deg_to_rad(135.0 * (1.0 - j / 14.0)); prof.append(Vector2(3.1 * sin(a), 7.3 + 3.1 * cos(a)))
		for i in 12:                          # des fuseaux de tissu
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in prof.size() - 1:
				for e in 2:
					var a0 := TAU * (i + e * 0.5) / 12; var a1 := TAU * (i + e * 0.5 + 0.5) / 12
					var b0 := 1.0 if e == 0 else 1.06; var b1 := 1.06 if e == 0 else 1.0
					var p := func(a: float, q: Vector2, g: float): return Vector3(cos(a) * q.x * g, q.y, sin(a) * q.x * g)
					var s := [p.call(a0, prof[j], b0), p.call(a1, prof[j], b1), p.call(a1, prof[j + 1], b1), p.call(a0, prof[j + 1], b0)]
					for x in [0, 1, 2, 0, 2, 3]: st.add_vertex(s[x])
			st.generate_normals()
			Formes.pose(corps, st.commit(), Formes.matiere(cs[i % 4])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# son ombre vient d'une boule un peu plus petite, dedans : la toile se faisait des dents d'ombre à elle-même, là où le soleil la frôle
		Formes.pose(corps, Formes.boule(2.7, 20), osier, Vector3(0, 7.2, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	func _process(dt: float) -> void:
		age += dt
		corps.rotation = Vector3(0.02 * sin(age * 0.9), 0, 0.025 * sin(age * 0.7))
	func _physics_process(_dt: float) -> void:
		var d: Vector3 = monde.heros.global_position - global_position
		if Vector2(d.x, d.z).length() > 2.4 or absf(d.y) > 1.6 or monde.occupe or monde.histoire.scene: return
		var pret: bool = not o.has("cle") or monde.vrai(o["cle"])
		monde.ui.invite(self, "monter à bord" if pret else "regarder")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			if pret: monde.histoire.envol(self, o["vers"])
			else: monde.histoire.dit([["plume", o.get("texte", "Un ballon ! Mais il n'y a pas de feu pour le gonfler.")]])

# ---------------------------------------------------------------- le Roi des taches : un vieux brouillon vexé
class Roi extends CharacterBody3D:
	var monde
	var rayon := 1.7
	var peau: Corps
	var corps: Node3D
	var couronne: Node3D
	var mode := "dort"                       # dort, parle, vise, bond, pose, ebloui, touche, ami
	var t := 0.0
	var vy := 0.0
	var vh := Vector3.ZERO
	var coups := 0
	var depart := Vector3.ZERO
	var cap := 0.0
	var bonds := 0
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void:
		add_to_group("roi")
		add_to_group("frappable")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 1.3
		c.shape = s
		c.position.y = 1.32
		add_child(c)
		depart = global_position
		cap = rotation.y
		corps = Formes.noeud(self)
		peau = Corps.new("roi", true)
		corps.add_child(peau)
		couronne = ObjetsH.couronne(peau)
		if Jeu.fait("roi"): _ami()
		_taille()
	func _taille() -> void: corps.scale = Vector3.ONE * (1.9 if mode == "ami" else 3.4 - 0.45 * coups)
	func _ami() -> void:
		mode = "ami"
		remove_from_group("frappable")
		vh = Vector3.ZERO
	func commence() -> void:                 # après sa tirade
		mode = "vise"
		t = 0.0
		Jeu.message.emit("Le jaune l'éblouit : peins le sol, et fais-le tomber dessus !", 4.5)
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 70.0: return
		t += dt
		peau.vit(dt)
		var e := 3.4 - 0.45 * coups
		if mode == "ami": e = 1.9
		var resp := 1.0 + 0.04 * sin(t * 3.0)
		var tasse := 1.0
		match mode:
			"dort":
				peau.mine("ouvert", 0.0)
				resp = 1.0 + 0.07 * sin(t * 1.6)
				if plat.length() < 11.0 and h.etat == Heros.E.SOL and not monde.parle():
					mode = "parle"
					peau.mine("ouvert", 1.0)
					monde.histoire.roi_defi(self)
			"parle", "ami":
				if plat.length() < 14.0: cap = rotate_toward(cap, atan2(plat.x, plat.z), 3.0 * dt)
				if mode == "ami":
					peau.mine("sourire", 1.0)
					if plat.length() < 3.2 and absf(d.y) < 2.0 and not monde.parle():
						monde.ui.invite(self)
						if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.parler("roi")
			"vise":
				peau.mine("humeur", 1.0)
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
				tasse = 1.0 - 0.22 * smoothstep(0.3, 0.9, t)
				if (h.global_position - depart).length() > 19.0:          # Ocre s'est sauvé : il se recouche
					if t > 3.0:
						mode = "dort"; t = 0.0; coups = 0
						global_position = depart
						Jeu.message.emit("Le Roi des taches se recouche en grognant...", 3.0)
						Jeu.musique(monde.air())
				elif t > maxf(0.55, 1.0 - 0.15 * coups):
					mode = "bond"
					t = 0.0
					var but := h.global_position + h.vh * 0.25
					but = depart + (but - depart).limit_length(12.5)
					vy = 15.5
					vh = Vector3(but.x - global_position.x, 0, but.z - global_position.z) / (2.0 * vy / 26.0)
					vh = vh.limit_length(13.0)
					Jeu.son("saut", 0.5)
			"bond":
				tasse = 1.12
				if is_on_floor() and t > 0.2:
					vh = Vector3.ZERO
					bonds += 1
					Jeu.son("pilon", 0.7)
					monde.cam.secoue(0.35)
					Formes.particules(monde.lieu, global_position, Color("7a62c9"), 20, 7.0, 0.15)
					var jaune := false
					for a in 8:
						if monde.trace.ici(global_position + Vector3(cos(TAU * a / 8), 0, sin(TAU * a / 8)) * (1.3 if a % 2 else 0.5)) == "jaune": jaune = true
					if jaune:
						mode = "ebloui"
						Jeu.son("mal", 0.5)
						Jeu.message.emit("Il n'y voit plus rien ! Saute-lui sur la tête !", 2.5)
					else:
						mode = "pose"
						if plat.length() < 3.4 and absf(d.y) < 0.8 and h.is_on_floor(): h.blesser(global_position)
					t = 0.0
			"pose":
				tasse = lerpf(0.65, 1.0, smoothstep(0.0, 0.5, t))
				if t > 1.0: mode = "vise"; t = 0.0
			"ebloui":
				cap += 6.0 * dt * sin(t * 5.0)
				tasse = 0.80 + 0.05 * sin(t * 14.0)
				peau.mine("humeur", -1.0)
				if t > 4.0: mode = "vise"; t = 0.0
			"touche":
				tasse = 0.45 + 0.55 * smoothstep(0.2, 0.9, t)
				if t > 1.1: mode = "vise"; t = 0.0
		vy = maxf(vy - 26.0 * dt, -28.0)
		if is_on_floor() and vy < 0.0 and mode != "bond": vy = -1.0
		velocity = vh + Vector3(0, vy, 0)
		move_and_slide()
		rotation.y = cap
		corps.scale = corps.scale.lerp(Vector3(e / sqrt(tasse), e * tasse * resp, e / sqrt(tasse)), 1.0 - exp(-14.0 * dt))
		ObjetsH.anime_roi(peau, 0.0, t, 1.2 if mode == "bond" else 0.0, mode == "dort")
		if global_position.y < monde.fond: global_position = depart
		# le contact
		if mode in ["vise", "bond", "pose", "ebloui"]:
			var gros := e * 0.42
			var haut := e * 0.80
			if plat.length() < gros + 0.35 and d.y > haut * 0.45 and d.y < haut + 0.7 and h.vy < -0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
				h._va(Heros.E.AIR)
				h.rebond()
				h.vh = plat.normalized() * 7.0 if plat.length() > 0.2 else h.avant() * 7.0
				if mode == "ebloui": _touche()
				else:
					Jeu.son("chute", 0.7)
					Jeu.message.emit("Il ne sent rien : il faut d'abord l'éblouir avec du jaune", 2.5)
			elif plat.length() < gros + 0.25 and d.y < haut * 0.45 and d.y > -0.5 and mode != "ebloui": h.blesser(global_position)
	func frappe(_genre: String, h) -> void:    # un coup de pinceau suffit quand il est ébloui, s'il vient d'en haut ou de près
		if mode == "ebloui" and t > 0.15: _touche(); h.vh = Vector3.ZERO
	func _touche() -> void:
		coups += 1
		mode = "touche"
		t = 0.0
		Jeu.son("splotch", 0.6)
		monde.cam.secoue(0.4)
		for c in Objets.Tache.COULEURS: Formes.particules(monde.lieu, global_position + Vector3.UP * 1.6, c, 12, 8.0, 0.2)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 2.0, 4)
		if coups >= 3:
			_ami()
			Jeu.faire("roi")
			monde.histoire.roi_battu(self)
		else: Jeu.message.emit("%d / 3" % coups, 1.5)


# ---------------------------------------------------------------- une lumière posée dans un lieu sombre
class Lumiere extends OmniLight3D:
	var monde
	var cond := ""
	var force := 1.5
	func _init(w, o: Dictionary) -> void:
		monde = w
		light_color = Color(o.get("couleur", "ffd08a"))
		omni_range = float(o.get("portee", 10.0))
		force = float(o.get("force", 1.5))
		cond = o.get("condition", "")
	func _ready() -> void:
		light_energy = force if cond == "" or monde.condition(cond) else 0.0
		distance_fade_enabled = true
		distance_fade_begin = 55.0
		distance_fade_length = 15.0
	func _process(dt: float) -> void:
		if cond != "" and light_energy < force and monde.condition(cond): light_energy = minf(force, light_energy + dt)

# ---------------------------------------------------------------- les soufflets de la forge : une attaque au sol les remet en marche
class Soufflet extends AnimatableBody3D:
	var monde
	var id := 0
	var rayon := 1.2
	var plis: Node3D
	var marche := false
	var age := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w
		id = int(o["id"])
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("soufflets")
		var cuir := Formes.matiere(Color("b5533c"))
		var bois := Formes.matiere(Color("a8703c"))
		Formes.pose(self, Formes.cylindre(1.30, 1.30, 0.14, 26), bois, Vector3(0, 0.07, 0))
		plis = Formes.noeud(self, Vector3(0, 0.12, 0))
		for i in 4: Formes.pose(plis, Formes.tour([Vector2(0, 0), Vector2(0.92, 0), Vector2(1.16, 0.11), Vector2(0.92, 0.22), Vector2(0, 0.22)], 24), cuir, Vector3(0, 0.22 * i, 0))
		Formes.pose(plis, Formes.cylindre(1.22, 1.22, 0.12, 26), bois, Vector3(0, 0.94, 0))
		Formes.pose(self, Formes.cylindre(0.10, 0.22, 0.9, 10), Formes.matiere(Color("5a6a86")), Vector3(0, 0.22, 1.5), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for q in [[1.24, 1.05, Vector3(0, 0.525, 0), 0.0], [0.24, 1.0, Vector3(0, 0.22, 1.55), PI / 2]]:      # le corps, et la buse
			var cs := CollisionShape3D.new()
			var k := CylinderShape3D.new()
			k.radius = q[0]; k.height = q[1]
			cs.shape = k; cs.position = q[2]; cs.rotation.x = q[3]
			add_child(cs)
		marche = Jeu.fait(cle())
		if not marche: plis.scale.y = 0.9
	func cle() -> String: return "soufflet_%s_%d" % [monde.nom, id]
	func _process(dt: float) -> void:
		if not marche: return
		age += dt
		plis.scale.y = 0.62 + 0.34 * sin(age * 2.2)
	func frappe(genre: String, _h) -> void:
		if genre != "pilon" or marche: return
		marche = true
		age = -1.2
		Jeu.faire(cle())
		Jeu.son("soufflet")
		Jeu.son("feu", 0.8)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("ffcf8a"), 26, 8.0)
		monde.histoire.soufflet.call_deferred()

# ---------------------------------------------------------------- un corps qui porte Ocre
class Porteur extends AnimatableBody3D:
	func _ready() -> void:
		sync_to_physics = false
		collision_layer = 1
		collision_mask = 0
		bati()
	func bati() -> void: pass
	func forme(s: Shape3D, p := Vector3.ZERO) -> void:
		var c := CollisionShape3D.new()
		c.shape = s
		c.position = p
		add_child(c)
	# quand Ocre ne bouge pas, il garde sa place à bord (sinon il glisse peu à peu vers l'extérieur du virage)
	var ancre := Vector3.INF
	func tient(h, a_bord: bool) -> void:
		if not a_bord or Vector2(h.velocity.x, h.velocity.z).length() > 0.05: ancre = Vector3.INF; return
		if ancre == Vector3.INF: ancre = to_local(h.global_position); return
		var d: Vector3 = to_global(ancre) - h.global_position
		if d.length() < 1.0: h.global_position += Vector3(d.x, 0, d.z) * 0.3

# ---------------------------------------------------------------- la grande roue : huit nacelles qui restent droites
class GrandeRoue extends Node3D:
	var r := 11.0
	var duree := 44.0
	var a := 0.0
	var jantes: Node3D
	var nacelles: Array[Nacelle2] = []
	func _init(_w, o: Dictionary) -> void:
		r = o["r"]; duree = o["duree"]
	func _ready() -> void:
		jantes = Formes.noeud(self)
		var rouge := Formes.matiere(Color("e2574c"))
		var or_ := Formes.matiere(Color("f4d27a"))
		for z in [-1.7, 1.7]:
			var t := TorusMesh.new()
			t.inner_radius = r - 0.16; t.outer_radius = r + 0.16
			t.rings = 64; t.ring_segments = 8
			Formes.pose(jantes, t, rouge, Vector3(0, 0, z), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for i in 4: Formes.pose(jantes, Formes.boite(Vector3(0.16, r * 2, 0.12)), or_, Vector3(0, 0, z), Vector3.ONE, Vector3(0, 0, TAU * i / 8))
		Formes.pose(jantes, Formes.cylindre(0.9, 0.9, 3.8, 20), or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		for i in 8:
			var b := TAU * i / 8
			Formes.pose(jantes, Formes.cylindre(0.07, 0.07, 3.6, 8), or_, Vector3(cos(b) * r, sin(b) * r, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
			var n := Nacelle2.new()
			n.teinte = [Color("4f86c8"), Color("f2b63c"), Color("6cb04a"), Color("e88ab0")][i % 4]
			add_child(n)
			nacelles.append(n)
		_physics_process(0.0)
	func _physics_process(dt: float) -> void:
		a += TAU / duree * dt
		jantes.rotation.z = a
		for i in 8:
			var b := a + TAU * i / 8
			nacelles[i].position = Vector3(cos(b) * r, sin(b) * r, 0)

class Nacelle2 extends Porteur:                # suspendue sous son axe : le plancher est à l'axe
	var teinte := Color.WHITE
	func bati() -> void:
		var k := CylinderShape3D.new()
		k.radius = 1.5; k.height = 0.4
		forme(k, Vector3(0, -0.2, 0))
		Formes.pose(self, Formes.tour([Vector2(0, -0.75), Vector2(0.9, -0.65), Vector2(1.42, -0.3), Vector2(1.5, -0.05), Vector2(1.44, 0.0), Vector2(0, 0.0)], 24), Formes.matiere(teinte))
		var t := TorusMesh.new()
		t.inner_radius = 1.40; t.outer_radius = 1.56
		Formes.pose(self, t, Formes.matiere(Color("f7ecd6")), Vector3(0, -0.02, 0))

# ---------------------------------------------------------------- le manège : il tourne, et ses chevaux montent et descendent
class Manege extends Porteur:
	var r := 6.0
	var vit := 0.3
	var age := 0.0
	var chevaux: Array[Node3D] = []
	func _init(_w, o: Dictionary) -> void:
		r = o["r"]; vit = o["vitesse"]
	func bati() -> void:
		var k := CylinderShape3D.new()
		k.radius = r; k.height = 0.4
		forme(k, Vector3(0, 0.2, 0))
		var m := CylinderShape3D.new()
		m.radius = 1.1; m.height = 5.0
		forme(m, Vector3(0, 2.5, 0))
		var toit := CylinderShape3D.new()
		toit.radius = r - 0.4; toit.height = 0.4
		forme(toit, Vector3(0, 5.0, 0))
		var creme := Formes.matiere(Color("f7ecd6")); var rouge := Formes.matiere(Color("e2574c")); var or_ := Formes.matiere(Color("f4d27a"))
		Formes.pose(self, Formes.tour([Vector2(0, 0), Vector2(r, 0), Vector2(r + 0.08, 0.2), Vector2(r, 0.4), Vector2(0, 0.4)], 48), rouge)
		Formes.pose(self, Formes.cylindre(r - 0.5, r - 0.5, 0.02, 48), Formes.matiere(Color("d9a066")), Vector3(0, 0.41, 0))
		Formes.pose(self, Formes.cylindre(1.05, 1.05, 4.8, 24), creme, Vector3(0, 2.6, 0))
		Formes.pose(self, Formes.tour([Vector2(0, 4.8), Vector2(r, 4.8), Vector2(r + 0.12, 5.0), Vector2(r, 5.2), Vector2(r * 0.55, 5.9), Vector2(r * 0.2, 7.0), Vector2(0, 7.4)], 48), Formes.matiere(Color("4f86c8")))
		Formes.pose(self, Formes.boule(0.4), or_, Vector3(0, 7.6, 0))
		for i in 24:                           # le feston
			var b := TAU * i / 24
			Formes.pose(self, Formes.boule(0.42, 10), rouge if i % 2 else creme, Vector3(cos(b) * (r - 0.02), 4.75, sin(b) * (r - 0.02)), Vector3(1, 0.9, 1))
		for i in 6:
			var b := TAU * i / 6
			var p := Vector3(cos(b), 0, sin(b)) * (r - 1.6)
			Formes.pose(self, Formes.cylindre(0.05, 0.05, 4.5, 8), or_, p + Vector3(0, 2.6, 0))
			var c := Formes.noeud(self, p)
			c.rotation.y = -b if vit > 0 else PI - b
			_cheval(c, [Color("f7ecd6"), Color("c98a5a"), Color("8fb4dc")][i % 3], [Color("e2574c"), Color("4f86c8"), Color("f2b63c")][i % 3])
			chevaux.append(c)
	func _cheval(n: Node3D, robe: Color, selle: Color) -> void:       # tourné vers -z
		var m := Formes.matiere(robe); var s := Formes.matiere(selle); var cr := Formes.matiere(Color("6b3f22"))
		Formes.pose(n, Formes.boule(0.42, 16), m, Vector3(0, 1.0, 0), Vector3(0.8, 0.85, 1.45))
		Formes.pose(n, Formes.gelule(0.20, 0.95), m, Vector3(0, 1.45, -0.62), Vector3.ONE, Vector3(-0.55, 0, 0))
		Formes.pose(n, Formes.gelule(0.17, 0.58), m, Vector3(0, 1.80, -0.98), Vector3.ONE, Vector3(-1.9, 0, 0))
		Formes.pose(n, Formes.boule(0.26, 12), cr, Vector3(0, 1.62, -0.50), Vector3(0.35, 1.5, 0.7), Vector3(-0.5, 0, 0))
		Formes.pose(n, Formes.boule(0.20, 12), cr, Vector3(0, 1.0, 0.72), Vector3(0.6, 1.5, 0.8), Vector3(-0.5, 0, 0))
		Formes.pose(n, Formes.boule(0.40, 14), s, Vector3(0, 1.12, 0.02), Vector3(0.92, 0.75, 0.8))
		for x in [-1, 1]:
			Formes.pose(n, Formes.gelule(0.09, 0.7), m, Vector3(x * 0.2, 0.55, -0.42), Vector3.ONE, Vector3(0.7, 0, 0))
			Formes.pose(n, Formes.gelule(0.09, 0.7), m, Vector3(x * 0.2, 0.52, 0.42), Vector3.ONE, Vector3(-0.5, 0, 0))
			Formes.pose(n, Formes.boule(0.035, 8), Formes.matiere(Color("2a2238")), Vector3(x * 0.14, 1.86, -1.05))
	func _physics_process(dt: float) -> void:
		age += dt
		rotate_y(vit * dt)
		for i in chevaux.size(): chevaux[i].position.y = 0.55 + 0.35 * sin(age * 2.0 + i * PI)

# ---------------------------------------------------------------- le petit train : il attend au quai, part quand on monte, et fait le tour
class Wagon extends Porteur:
	const H_SOL := 0.32
	var monde
	var pts: Array = []
	var s := 0.0                           # où il en est, en points
	var roule := false
	var pause := 0.6
	var caisse: Node3D
	func _init(w, _o: Dictionary) -> void:
		monde = w
		pts = w.infos["chemins"]["train"].map(func(p): return Vector3(p[0], p[1], p[2]))
	func bati() -> void:
		var b := BoxShape3D.new()
		b.size = Vector3(2.1, 0.3, 2.7)
		forme(b, Vector3(0, H_SOL - 0.15, 0))
		caisse = Formes.noeud(self)
		var rouge := Formes.matiere(Color("e2574c")); var or_ := Formes.matiere(Color("f4d27a")); var gris := Formes.matiere(Color("5a6a86"))
		Formes.pose(caisse, Formes.boite(Vector3(2.1, 0.3, 2.7)), rouge, Vector3(0, H_SOL - 0.15, 0))
		for x in [-1, 1]:
			Formes.pose(caisse, Formes.gelule(0.10, 2.8), or_, Vector3(x * 1.03, H_SOL + 0.04, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for z in [-0.85, 0.85]: Formes.pose(caisse, Formes.cylindre(0.24, 0.24, 0.14, 16), gris, Vector3(x * 0.78, 0.06, z), Vector3.ONE, Vector3(0, 0, PI / 2))
		Formes.pose(caisse, Formes.boule(0.62, 18), rouge, Vector3(0, H_SOL + 0.02, 1.35), Vector3(1.55, 0.75, 0.75))
		Formes.pose(caisse, Formes.boule(0.18, 12), or_, Vector3(0, H_SOL + 0.18, 1.80))
		_place()
	func _place() -> void:
		var n := pts.size()
		var i := int(s) % n
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % n]
		var p: Vector3 = a.lerp(b, s - floorf(s))
		var d: Vector3 = ((pts[(i + 3) % n] - pts[(i + 1) % n]).lerp(b - a, 1.0 - (s - floorf(s)))).normalized()
		global_position = p
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.25 if roule else 1.0)
		caisse.rotation.x = -asin(clampf(d.y, -0.6, 0.6)) * 0.5
	func dessus() -> bool:
		var q := to_local(monde.heros.global_position)
		return absf(q.x) < 1.2 and absf(q.z) < 1.5 and q.y > 0.0 and q.y < 0.9 and monde.heros.is_on_floor()
	func _physics_process(dt: float) -> void:
		if not roule:
			pause = pause - dt if dessus() else 0.6
			if pause <= 0.0:
				roule = true
				Jeu.son("porte", 1.3)
			return
		if monde.heros.etat == Heros.E.FIGE: return          # (il admire un éclat : le train l'attend)
		var debut := minf(1.0, 0.25 + s / 14.0)
		s += 6.2 * debut * dt / 0.8
		if s >= pts.size():
			s = 0.0
			roule = false
			pause = 1.6
		_place()
		tient(monde.heros, dessus())

# ---------------------------------------------------------------- les dix ballons : à éclater avant la fin du temps
class Defi extends Node3D:
	const DUREE := 40.0
	var monde
	var reste := 0.0
	var ballons: Array[Ballonnet] = []
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void: add_to_group("defi")
	func commence() -> void:
		_vide()
		reste = DUREE * Jeu.large()
		for i in monde.infos["chemins"]["ballons"].size():
			var p: Array = monde.infos["chemins"]["ballons"][i]
			var b := Ballonnet.new(self, i)
			monde.lieu.add_child(b)
			b.global_position = Vector3(p[0], p[1], p[2])
			ballons.append(b)
		Jeu.message.emit("Éclate les dix ballons !", 2.5)
	func _vide() -> void:
		for b in ballons: if is_instance_valid(b): b.queue_free()
		ballons = []
	func eclate(b: Ballonnet) -> void:
		ballons.erase(b)
		Jeu.message.emit("%d / 10   -   %d s" % [10 - ballons.size(), ceili(reste)], 1.2)
		if ballons.is_empty():
			reste = 0.0
			Jeu.faire("defi_ballons")
	func _physics_process(dt: float) -> void:
		if reste <= 0.0: return
		var avant := ceili(reste)
		reste -= dt
		if ceili(reste) != avant and avant <= 11 and avant > 1: Jeu.message.emit("%d..." % (avant - 1), 0.9)
		if reste <= 0.0:
			_vide()
			Jeu.message.emit("Trop tard ! Reparle à Vermeil pour recommencer", 3.0)

class Ballonnet extends Node3D:
	var defi
	var i := 0
	var rayon := 0.65
	var age := 0.0
	var corps: Node3D
	func _init(d, k: int) -> void:
		defi = d
		i = k
	func _ready() -> void:
		add_to_group("frappable")
		corps = Formes.noeud(self)
		var c: Color = [Color("ec5a48"), Color("f2b63c"), Color("4f9ae0"), Color("6cb04a"), Color("b07ae0")][i % 5]
		var m := Formes.matiere(c, 0.15)
		m.set_shader_parameter("vivant", 1.0)
		Formes.pose(corps, Formes.boule(0.55, 18), m, Vector3.ZERO, Vector3(1, 1.18, 1))
		Formes.pose(corps, Formes.cylindre(0.0, 0.10, 0.14, 8), m, Vector3(0, -0.68, 0))
		Formes.pose(corps, Formes.cylindre(0.015, 0.015, 1.2, 5), Formes.matiere(Color("f7ecd6")), Vector3(0, -1.3, 0))
	func _physics_process(dt: float) -> void:
		age += dt
		corps.position = Vector3(0.15 * sin(age + i), 0.18 * sin(age * 1.6 + i * 2.0), 0)
		var d: Vector3 = defi.monde.heros.global_position + Vector3.UP * 0.8 - global_position
		if absf(d.y) < 1.45 and Vector2(d.x, d.z).length() < 0.85: frappe("", null)
	func frappe(_g: String, _h) -> void:
		if is_queued_for_deletion(): return
		Jeu.son("ballon", 1.0 + 0.05 * i)
		Formes.particules(defi.monde.lieu, global_position, Color("fbe9c4"), 14, 6.0)
		remove_from_group("frappable")
		queue_free()
		defi.eclate(self)

# ---------------------------------------------------------------- une guirlande de fanions entre deux mâts
class Guirlande extends Node3D:
	var o: Dictionary
	func _init(_w, d: Dictionary) -> void: o = d
	func _ready() -> void:
		var b := Vector3(o["vers"][0], o["vers"][1], o["vers"][2])
		var hm: float = o.get("h", 5.0)
		var bois := Formes.matiere(Color("b9794a")); var or_ := Formes.matiere(Color("f4d27a"))
		for q in ([Vector3.ZERO, b] if o.get("mats", 2) == 2 else [Vector3.ZERO]):
			Formes.pose(self, Formes.cylindre(0.07, 0.10, hm + 0.6, 10), bois, q + Vector3(0, hm / 2 - 0.2, 0))
			Formes.pose(self, Formes.boule(0.17, 12), or_, q + Vector3(0, hm + 0.15, 0))
			var fin := StaticBody3D.new()                        # (un poteau arrête Ocre ; la caméra passe à travers)
			fin.collision_layer = 16; fin.collision_mask = 0
			var cs := CollisionShape3D.new(); var k := CylinderShape3D.new()
			k.radius = 0.12; k.height = hm
			cs.shape = k; cs.position = q + Vector3(0, hm / 2, 0)
			fin.add_child(cs); add_child(fin)
		var n := maxi(6, roundi(b.length() / 0.75))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lat := Vector3(b.z, 0, -b.x).normalized() * 0.02
		var pt := func(u: float) -> Vector3: return b * u + Vector3(0, hm - b.length() * 0.10 * 4.0 * u * (1.0 - u), 0)
		var cs := [Color("e2574c"), Color("f2b63c"), Color("4f86c8"), Color("6cb04a"), Color("f7ecd6")]
		for i in n:
			var p: Vector3 = pt.call(float(i) / n); var q: Vector3 = pt.call(float(i + 1) / n)
			st.set_color(Color("8a5a36"))
			for x in [p + Vector3.UP * 0.03, q + Vector3.UP * 0.03, q, p + Vector3.UP * 0.03, q, p]: st.add_vertex(x)
			st.set_color(cs[i % 5])
			var u := p.lerp(q, 0.12); var v := p.lerp(q, 0.88); var w := p.lerp(q, 0.5) + Vector3.DOWN * 0.55
			for x in [u, v, w + lat, v - lat, u - lat, w - lat]: st.add_vertex(x)
		st.generate_normals()
		var m := Formes.matiere(Color.WHITE, 0.0, false)
		m = m.duplicate()
		m.set_shader_parameter("par_sommet", true)
		Formes.pose(self, st.commit(), m)
