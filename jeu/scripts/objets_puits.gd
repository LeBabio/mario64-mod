class_name ObjetsU
# Le Puits (outils/puits.py, docs/puits.md) : l'eau qui vient jusqu'aux conques, les bouchons, les coquillages, la bonde et ses chaînes, les courants,
# la sépiole, l'oursin, et Outremer, le poisson trop grand. Les scènes sont dans scripts/puits.gd.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"niveau_eau": x = NiveauEau.new()
		"conque": x = Conque.new()
		"bouchon": x = Bouchon.new()
		"benitier": x = Benitier.new()
		"huitre": x = Huitre.new()
		"grosse_huitre": x = GrosseHuitre.new()
		"chaine": x = Chaine.new()
		"bonde": x = Bonde.new()
		"courant_eau": x = CourantEau.new()
		"sepiole": x = Sepiole.new()
		"oursin": x = Oursin.new()
		"outremer": x = Planche.new() if o.get("couche") else Outremer.new()
		"dechiree": x = Dechiree.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

static func niveau(monde) -> NiveauEau: return monde.get_tree().get_first_node_in_group("niveau_eau")
static func outremer(monde) -> Outremer: return monde.get_tree().get_first_node_in_group("outremer")
static func chaines() -> int: return range(3).filter(func(i): return Jeu.fait("chaine_puits_%d" % i)).size()
static func bulles(monde, p: Vector3, n := 10, v := 2.5, taille := 0.09) -> void: Formes.particules(monde.lieu, p, Color("dff6ff"), n, v, taille, 0.8)

# ---------------------------------------------------------------- la toile déchirée, au fond du vieux puits du bourg : il en manque la moitié, et c'est Miel qui l'a
class Dechiree extends Node3D:
	var monde
	var o: Dictionary
	var toile: Node3D
	var coin: MeshInstance3D
	var mat: ShaderMaterial
	var age := 0.0
	func centre() -> Vector3: return to_global(Vector3(0, float(o["centre"]), 0.05))
	func _ready() -> void:
		add_to_group("dechiree")
		var l := float(o["l"])
		var haut := float(o["h"])
		var bois := Formes.matiere(Color("b98a4a"))
		var c := Formes.noeud(self, Vector3(0, o["centre"], 0))
		for s in [-1, 1]:
			Formes.pose(c, Formes.boite(Vector3(0.22, haut + 0.44, 0.2)), bois, Vector3(s * (l / 2 + 0.09), 0, 0))
			Formes.pose(c, Formes.boite(Vector3(l + 0.40, 0.22, 0.2)), bois, Vector3(0, s * (haut / 2 + 0.09), 0))
		for s in [-1, 1]: Formes.pose(self, Formes.boite(Vector3(0.2, 0.7, 0.3)), bois, Vector3(s * l * 0.36, 0.28, 0))
		if Jeu.fait("vu_" + o["vers"]): _ouvre(); return
		Formes.pose(c, Formes.boite(Vector3(l, haut, 0.05)), Formes.matiere(Color("8a6a44")), Vector3(0, 0, -0.06))        # le carton du fond, qu'on voit par le trou
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/toile.gdshader")
		mat.set_shader_parameter("image", load("res://assets/textures/toile_%s.png" % o["vers"]))
		toile = Formes.noeud(self, Vector3(0, o["centre"], 0.05))
		var d := dechirure(l, haut)
		var bas := PackedVector2Array([Vector2(-l / 2, -haut / 2), Vector2(-l / 2, haut / 2)])
		toile.add_child(morceau(bas + d, l, haut))
		coin = morceau(d + PackedVector2Array([Vector2(l / 2, -haut / 2), Vector2(l / 2, haut / 2)]), l, haut)
		coin.visible = false
		toile.add_child(coin)
	static func dechirure(l: float, haut: float) -> PackedVector2Array:         # du haut jusqu'en bas, en dents de papier
		var r := PackedVector2Array()
		var a := Vector2(l * 0.03, haut / 2)
		var b := Vector2(-l * 0.09, -haut / 2)
		for i in 13:
			var k := i / 12.0
			r.append(a.lerp(b, k) + Vector2((0.06 if i % 2 else -0.04) + 0.10 * sin(k * 7.0) if i > 0 and i < 12 else 0.0, 0))
		return r
	func morceau(pts: PackedVector2Array, l: float, haut: float) -> MeshInstance3D:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in Geometry2D.triangulate_polygon(pts):
			st.set_uv(Vector2(pts[i].x / l + 0.5, 0.5 - pts[i].y / haut))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(pts[i].x, pts[i].y, 0))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
	func _ouvre() -> void:
		if toile: toile.queue_free()
		toile = Objets.Toile.new(monde, {"vers": o["vers"], "l": o["l"], "h": o["h"], "centre": o["centre"]})
		add_child(toile)
	func _physics_process(dt: float) -> void:
		age += dt
		if Jeu.fait("vu_" + o["vers"]) or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		if h.global_position.distance_to(centre()) > 3.6 or monde.cam.premiere: return
		monde.ui.invite(self, "recoller" if Jeu.fait("a_coin") else "regarder")
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.NAGE] and Input.is_action_just_pressed("parler"): Puits.cadre(monde, self)
	func recolle() -> void:                    # la moitié sort de la poche, tourne, et reprend sa place
		var l := float(o["l"])
		var haut := float(o["h"])
		coin.visible = true
		var de: Vector3 = toile.to_local(monde.heros.global_position + Vector3.UP * 0.9)
		var pivot := Vector3(l * 0.24, 0, 0)
		var pose := func(k: float) -> void:
			var b := Basis(Vector3(0.3, 0.2, 1).normalized(), (1.0 - k) * 5.0).scaled(Vector3.ONE * lerpf(0.35, 1.0, k))
			coin.transform = Transform3D(b, (de.lerp(pivot, k) + Vector3(0, 0, sin(k * PI) * 0.7)) - b * pivot)
		create_tween().tween_method(pose, 0.0, 1.0, 0.05 if Jeu.vite else 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await monde.histoire.attend(1.55)
		pose.call(1.0)
		Jeu.son("revele")
		mat.set_shader_parameter("onde", 1.0)
		for k in ["f2c233", "4f9fe0", "e8566c"]: Formes.particules(monde.lieu, centre(), Color(k), 16, 5.0)
		await monde.histoire.attend(0.5)
		Jeu.faire("vu_" + o["vers"])
		_ouvre()

# un ballon au bout d'un fil : celui de Miel
static func ballon(p: Node3D) -> Node3D:
	var n := Formes.noeud(p, Vector3(0.26, 0.62, 0.10))
	var c: Color = Color("4f9fe0") if int(Jeu.partie["choix"].get("vermeil", 0)) == 1 else Color("ec4a3c")
	var m := Formes.matiere(c, 0.25)
	m.set_shader_parameter("vivant", 1.0)
	Formes.pose(n, Formes.tour([Vector2(0.0, 1.10), Vector2(0.05, 1.09), Vector2(0.03, 1.14), Vector2(0.16, 1.24), Vector2(0.29, 1.42), Vector2(0.33, 1.62), Vector2(0.28, 1.82), Vector2(0.15, 1.95), Vector2(0.0, 1.98)], 20), m)
	Formes.pose(n, Formes.cylindre(0.008, 0.008, 1.12, 5), Formes.matiere(Color("fff6e4")), Vector3(0, 0.55, 0))
	Formes.pose(n, Formes.boule(0.05, 8), Formes.matiere(Color("fffaf0"), 0.4, false), Vector3(-0.13, 1.78, 0.24), Vector3(1.0, 1.5, 0.5))
	var tw := n.create_tween().set_loops()
	for a in [0.10, -0.08]: tw.tween_property(n, "rotation", Vector3(a * 0.6, 0, a), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return n

# ---------------------------------------------------------------- l'eau : un seul niveau pour tout le puits
class NiveauEau extends Node3D:
	const VITE := 5.0
	static var dernier := 26.0                 # (« recharger » garde l'eau où elle était)
	var monde
	var o: Dictionary
	var y := 26.0
	var cible := 26.0
	var v := 0.0
	var nappe: MeshInstance3D
	func _ready() -> void:
		add_to_group("niveau_eau")
		y = position.y
		if monde.porte == "ici": y = dernier
		elif monde.porte == "vallee": y = float(o["niveaux"][0])
		dernier = y
		cible = y
		position = Vector3.ZERO
		for x in monde.lieu.get_children(): if x.has_meta("nappe"): nappe = x
		_pose()
	func _pose() -> void:
		monde.eaux[0][4] = y
		if nappe: nappe.position.y = y
	func va(n: float) -> void:
		cible = n
		dernier = n
		Jeu.son("eau_monte" if n > y else "eau_descend")
	func met(n: float) -> void: cible = n; dernier = n; y = n; v = 0.0; _pose()
	func calme() -> bool: return absf(y - cible) < 0.05
	func _physics_process(dt: float) -> void:
		if y == cible: return
		v = move_toward(v, clampf((cible - y) * 1.5, -VITE, VITE), 7.0 * dt)
		var d := v * dt
		if absf(cible - y) < 0.02 and absf(v) < 0.3: d = cible - y; v = 0.0
		var h: Heros = monde.heros
		if h.etat == Heros.E.NAGE and y - h.global_position.y < 2.3 and not h.test_move(h.global_transform, Vector3(0, d, 0)): h.global_position.y += d      # (à la surface, l'eau l'emporte)
		y += d
		_pose()

# ---------------------------------------------------------------- la conque : on souffle, et l'eau vient jusqu'à elle
class Conque extends StaticBody3D:
	const E := 1.25
	var monde
	var o: Dictionary
	var m: Corps
	var t := 9.0
	func felee() -> bool: return o.has("felee")
	func _ready() -> void:
		add_to_group("conques")
		collision_layer = 1; collision_mask = 0
		m = Corps.new("conque", true)
		m.scale = Vector3.ONE * E
		add_child(m)
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.8; s.height = 1.7
		c.shape = s; c.position.y = 0.85
		add_child(c)
		if felee():                                        # une fente, et un pansement
			var noir := Formes.matiere(Color("5a3a3a"), 0.0, false); var ros := Formes.matiere(Color("f2b48a"), 0.0, false)
			for x in [noir, ros]: x.set_shader_parameter("vivant", 1.0)
			for q in 4: Formes.pose(self, Formes.boite(Vector3(0.05, 0.24, 0.05)), noir, Vector3(0.02 + 0.09 * (q % 2), 1.62 - 0.19 * q, 0.52 + 0.05 * q), Vector3.ONE, Vector3(0.3, 0, 0.7 if q % 2 else -0.7))
			for q in [0.6, -0.6]: Formes.pose(self, Formes.boite(Vector3(0.62, 0.15, 0.05)), ros, Vector3(-0.30, 1.42, 0.60), Vector3.ONE, Vector3(-0.35, 0, q))
	func bouche() -> Vector3: return to_global(Vector3(0.6, 0.95, 0.7))
	func _physics_process(dt: float) -> void:
		t += dt
		var k := exp(-t * 2.4) * sin(t * 24.0) if t < 2.5 else 0.0
		m.scale = Vector3(1.0 + 0.10 * k, 1.0 - 0.10 * k, 1.0 + 0.10 * k) * E
		if monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		if h.global_position.distance_to(global_position + Vector3.UP * 0.2) > (2.4 if h.etat != Heros.E.NAGE else 3.1): return
		monde.ui.invite(self, "souffler")
		if t > 0.6 and h.controle and h.etat in [Heros.E.SOL, Heros.E.NAGE] and Input.is_action_just_pressed("parler"): souffle()
	func souffle() -> void:
		t = 0.0
		var n := ObjetsU.niveau(monde)
		var eau := float(o["eau"])
		if felee() and absf(n.cible - eau) < 0.1: eau = float(o["niveaux"][2])      # (fêlée, elle a deux notes : la deuxième fait remonter l'eau tout en haut)
		var note: float = {2.0: 0.75, 14.0: 1.0, 26.0: 1.33}.get(eau, 0.94)
		Jeu.son("conque_felee" if felee() else "conque", 1.0 if felee() and eau < 20.0 else note)
		var mou: bool = monde.eau_a(bouche()) > bouche().y
		for i in 3: _onde(0.12 * i)
		if mou: ObjetsU.bulles(monde, bouche(), 22, 4.0)
		if absf(n.cible - eau) < 0.1:
			Jeu.message.emit("L'eau est déjà là : elle vient toujours jusqu'à la conque.", 3.2)
			return
		n.va(eau)
		if felee() and not Jeu.fait("conque_felee"):
			Jeu.faire("conque_felee")
			Jeu.message.emit("Elle sonne faux : l'eau s'est arrêtée un peu à côté. Et si on soufflait une deuxième fois ?", 4.5)
		elif not Jeu.fait("outremer"): Puits.eveil.call_deferred(monde)
	func _onde(d: float) -> void:                          # un rond qui part de sa bouche
		var a := TorusMesh.new()
		a.inner_radius = 0.90; a.outer_radius = 1.0; a.rings = 40; a.ring_segments = 8
		var ma := Formes.matiere(Color("fff0c8"), 0.8, false)
		ma.set_shader_parameter("vivant", 1.0)
		var x := Formes.pose(self, a, ma, Vector3(0.45, 0.9, 0.55), Vector3.ONE * 0.05, Vector3(PI / 2, 0, 0))
		x.rotation = Vector3(PI / 2, deg_to_rad(24), 0)
		var tw := create_tween()
		tw.tween_interval(d)
		tw.tween_property(x, "scale", Vector3(2.6, 0.5, 2.6), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(x, "scale", Vector3(3.2, 0.01, 3.2), 0.25)
		tw.tween_callback(x.queue_free)

# ---------------------------------------------------------------- un mur de papier qui trempe dans l'eau : mouillé, il ne brûle pas
class PapierMouille extends ObjetsC.Papier:
	var _sec := 0.0
	func trempe() -> bool: return monde.eau_a(global_position + Vector3.UP * 0.35) > global_position.y + 0.35
	func consigne() -> String: return "le papier est trempé" if trempe() else super()
	func touche(p: Vector3) -> bool: return not trempe() and super(p)
	func _physics_process(dt: float) -> void:
		if vif: return
		_sec = move_toward(_sec, 1.0 if trempe() else 0.0, dt / (0.4 if trempe() else 3.0))
		mat.set_shader_parameter("mouille", _sec)
	func peint_en(c: String, p: Vector3) -> void:
		if not trempe(): super(c, p); return
		Jeu.son("gresille", 0.7)
		Formes.particules(monde.lieu, p + Vector3.UP * 1.0, Color("e8eef2"), 18, 3.0, 0.16)
		Jeu.message.emit("Pschhh... Trempé, le papier ne brûle pas. Il faudrait que l'eau s'en aille.", 3.4)

# ---------------------------------------------------------------- un gros bouchon de liège : il flotte, et s'enfonce doucement quand on reste dessus
class Bouchon extends ObjetsC.Porteur:
	const FRANC := 0.55                      # ce qui dépasse de l'eau
	var monde
	var o: Dictionary
	var r := 1.3
	var fond := 0.0
	var corps: Node3D
	var _bas := 0.0
	var _dessus := 0.0
	var _pose := 9.0                         # depuis combien de temps il n'a plus les pieds dessus
	var _penche := Vector2.ZERO
	var age := randf() * 6.0
	var on := true
	func cle() -> String: return o.get("cle", "")
	func donnees() -> Dictionary: return o
	func bati() -> void:
		r = float(o["r"]); fond = float(o["fond"])
		set_meta("matiere", "bois")
		corps = Formes.noeud(self)
		var liege := Formes.matiere(Color("dca566")); var clair := Formes.matiere(Color("eec48c")); var brun := Formes.matiere(Color("b57a42"), 0.0, false)
		for x in [liege, clair, brun]: x.set_shader_parameter("vivant", 1.0)
		Formes.pose(corps, Formes.tour([Vector2(0.0, -1.5), Vector2(r * 0.80, -1.5), Vector2(r * 0.88, -1.38), Vector2(r * 0.98, -0.14), Vector2(r * 0.92, 0.0), Vector2(0.0, 0.0)], 30), liege)
		Formes.pose(corps, Formes.tour([Vector2(0.0, 0.0), Vector2(r * 0.80, 0.0), Vector2(r * 0.80, 0.02), Vector2(0.0, 0.02)], 30), clair)
		var g := RandomNumberGenerator.new()
		g.seed = hash(position)
		for i in 22:                                       # les petits trous du liège
			var a := g.randf() * TAU; var y := g.randf_range(-1.25, -0.2)
			var q := r * lerpf(0.98, 0.88, (-0.14 - y) / 1.24)
			Formes.pose(corps, Formes.boule(g.randf_range(0.05, 0.10), 8), brun, Vector3(sin(a) * q, y, cos(a) * q), Vector3(1, 0.6, 1))
		for i in 7:
			var a := g.randf() * TAU; var q := g.randf_range(0.2, 0.7) * r
			Formes.pose(corps, Formes.boule(g.randf_range(0.05, 0.09), 8), brun, Vector3(sin(a) * q, 0.01, cos(a) * q), Vector3(1.3, 0.25, 1))
		var s := CylinderShape3D.new()
		s.radius = r * 0.95; s.height = 1.4
		forme(s, Vector3(0, -0.68, 0))
		if cle() != "" and not monde.vrai(cle()): _dors(true); add_to_group("reveils")
	func _dors(oui: bool) -> void:
		on = not oui
		visible = on
		for c in get_children(): if c is CollisionShape3D: c.set_deferred("disabled", oui)
	func eveil(vite: bool) -> void:
		_dors(false)
		if not vite: Jeu.son("plouf", 0.8); _bas = 2.4
	func _physics_process(dt: float) -> void:
		if not on: return
		age += dt
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var a_bord: bool = h.is_on_floor() and absf(d.y) < 0.35 and Vector2(d.x, d.z).length() < r + 0.2
		var eau: float = monde.eaux[0][4] if monde.eaux.size() else -99.0
		var flotte := eau + FRANC > fond + 1.5
		_pose = 0.0 if a_bord else _pose + dt
		_dessus = _dessus + dt if _pose < 0.2 and flotte else 0.0
		_bas = move_toward(_bas, (2.6 if r < 2.0 else 0.35) if _dessus > 0.8 else 0.0, dt * (0.9 if _dessus > 0.8 else 1.6))
		if _dessus > 0.8 and randf() < 0.12: ObjetsU.bulles(monde, global_position + Vector3(randf_range(-r, r), -0.3, randf_range(-r, r)), 2, 1.5)
		var y := maxf(fond + 1.5, eau + FRANC + 0.06 * sin(age * 1.4)) - (_bas if flotte else 0.0)
		position.y = lerpf(position.y, y, 1.0 - exp(-9.0 * dt)) if absf(position.y - y) < 3.0 else y
		var p := Vector2(d.x, d.z) / r * 0.10 if a_bord else Vector2.ZERO
		_penche = _penche.lerp(p + Vector2(0.03 * sin(age * 1.1), 0.03 * cos(age * 0.9)) * float(flotte), 1.0 - exp(-4.0 * dt))
		corps.rotation = Vector3(_penche.y, 0, -_penche.x)
		tient(h, a_bord)

# ---------------------------------------------------------------- deux valves et une charnière : ce qui est commun à l'huître et au bénitier
class Coquille extends StaticBody3D:
	var monde
	var o: Dictionary
	var m: Corps
	var ouvert := 0.0                        # 0 fermé, 1 grand ouvert
	var age := randf() * 5.0
	var dome: CollisionShape3D
	func _coquille(nom: String, e: float, r: float, bas: float, haut: float) -> void:
		collision_layer = 1; collision_mask = 0
		m = Corps.new(nom, true)
		m.scale = Vector3.ONE * e
		add_child(m)
		for q in [[r, bas], [r * 0.86, haut]]:
			var c := CollisionShape3D.new()
			var s := CylinderShape3D.new()
			s.radius = q[0]; s.height = q[1]
			c.shape = s; c.position.y = q[1] / 2
			add_child(c)
			dome = c
	func sous() -> bool: return monde.eau_a(global_position) > global_position.y + 1.2
	func _bouge(k: float, dt: float, vite := 5.0) -> void:
		ouvert = move_toward(ouvert, k, dt * vite)
		m.os["haut"].rotation = Vector3(-0.95 * smoothstep(0.0, 1.0, ouvert), 0, 0)
		var f := ouvert > 0.35
		if dome.disabled != f: dome.set_deferred("disabled", f)

# une huître : elle ne s'ouvre que sous l'eau
class Huitre extends Coquille:
	var perle: Node3D
	func _ready() -> void:
		add_to_group("huitres")
		_coquille("huitre", 1.6, 0.95, 0.34, 0.80)
		(func():
			for x in monde.get_tree().get_nodes_in_group("perles_ici"): if x.global_position.distance_to(global_position) < 1.2: perle = x).call_deferred()
	func _physics_process(dt: float) -> void:
		age += dt
		_bouge(1.0 if sous() else 0.0, dt, 1.6)
		if is_instance_valid(perle):
			perle.dort = ouvert < 0.6
			perle.m.visible = ouvert > 0.12
		var h: Heros = monde.heros
		if ouvert < 0.1 and not monde.occupe and not monde.histoire.scene and h.global_position.distance_to(global_position) < 2.0 and is_instance_valid(perle) and perle.visible:
			monde.ui.invite(self, "regarder")
			if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
				monde.histoire.dit([["plume", "Une huître. Elle boude, bien fermée."], ["plume", "À sec, ça ne s'ouvre pas. Il lui faudrait de l'eau par-dessus la tête."]])

# ---------------------------------------------------------------- le grand bénitier : sous l'eau, il bâille en rythme ; on attrape l'éclat pendant qu'il est ouvert
class Benitier extends Coquille:
	const OUVERT := 1.7
	const FERME := 2.1
	var t := 0.0
	var eclat: Node3D
	func fini() -> bool: return Jeu.a("eclats", monde.nom, int(o["id"]))
	func _ready() -> void:
		_coquille("benitier", 2.7, 2.0, 0.85, 1.9)
		(func():
			for x in monde.get_tree().get_nodes_in_group("eclats"): if x.id == int(o["id"]): eclat = x).call_deferred()
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector2(d.x, d.z).length()
		if is_instance_valid(eclat):
			eclat.dort = ouvert < 0.45 and not fini()
			eclat.m.visible = ouvert > 0.10 or fini()
		if fini(): _bouge(1.0, dt, 1.0); return
		if not sous():
			t = 0.0
			_bouge(0.0, dt, 1.4)
			if ouvert < 0.1 and plat < 3.6 and absf(d.y) < 1.6 and not monde.occupe and not monde.histoire.scene:
				monde.ui.invite(self, "regarder")
				if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
					monde.histoire.dit([["plume", "Ça brille, par la fente ! Mais il est fermé à double tour."], ["plume", "C'est un grand bénitier. Il ne mange que sous l'eau. Et il mange tout le temps..."]])
			return
		t = fposmod(t + dt, OUVERT + FERME)
		var bouge := t < OUVERT
		if bouge and t - dt < 0.0: Jeu.son("coquille", 1.2, clampf(1.4 - plat / 14.0, 0.0, 0.9)); ObjetsU.bulles(monde, global_position + Vector3.UP * 1.4, 10)
		_bouge(1.0 if bouge else 0.0, dt, 3.4 if bouge else 7.0)
		if not bouge and t > FERME + OUVERT - 0.5: m.rotation.z = 0.05 * sin(age * 40.0)      # (il frémit avant de s'ouvrir)
		else: m.rotation.z = 0.0
		if not bouge and t - dt < OUVERT:
			Jeu.son("coquille", 0.8, clampf(1.4 - plat / 14.0, 0.0, 1.0))
			if plat < 2.1 and d.y > -0.6 and d.y < 2.6 and h.etat != Heros.E.FIGE:       # clac ! il recrache Ocre
				h.blesser(global_position - to_global(Vector3(0, 0, 1)) + global_position, 2)
				var v := to_global(Vector3(0, 0, 1)) - global_position
				h.vh = v * 9.0; h.vy = 7.0
				ObjetsU.bulles(monde, global_position + Vector3.UP * 1.4, 26, 6.0)

# ---------------------------------------------------------------- les grosses huîtres des autres lacs : seul le grand souffle les ouvre
class GrosseHuitre extends Coquille:
	var rayon := 1.6
	var _ouverte := false
	func cle() -> String: return "huitre_" + monde.nom
	func _ready() -> void:
		add_to_group("grosses_huitres")
		_coquille("huitre", 2.6, 1.5, 0.55, 1.35)
		_ouverte = Jeu.fait(cle())
		if _ouverte: _bouge(1.0, 1.0, 99.0)
		else: add_to_group("frappable")
	func coeur() -> Vector3: return global_position + Vector3.UP * 0.9
	func frappe(genre: String, _h) -> void:
		if _ouverte or genre != "souffle": return
		_ouverte = true
		remove_from_group("frappable")
		Jeu.faire(cle())
		Jeu.son("coquille", 1.0)
		ObjetsU.bulles(monde, global_position + Vector3.UP, 40, 7.0, 0.14)
		await get_tree().create_timer(0.05 if Jeu.vite else 0.55).timeout
		Habitants.donner({"perles": 3}, monde)
		Jeu.message.emit("Trois perles, dans la grosse huître !", 2.6)
	func _physics_process(dt: float) -> void:
		age += dt
		_bouge(1.0 if _ouverte else 0.03 + 0.03 * sin(age * 1.2), dt, 2.2)
		if _ouverte or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		if h.global_position.distance_to(global_position) > 3.4: return
		monde.ui.invite(self, "regarder")
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.NAGE] and Input.is_action_just_pressed("parler"):
			monde.histoire.dit([["plume", "Une huître grosse comme un coussin. Et bien fermée !"], ["plume", "Un bon coup de grand souffle, peut-être ?" if Jeu.geste("souffle") else "Il faudrait pouvoir la chatouiller très fort... ou lui souffler dessus."]])

# ---------------------------------------------------------------- une chaîne de la bonde : on la tire, mais seulement à sec
class Chaine extends Node3D:
	const HAUT := 3.4
	var monde
	var o: Dictionary
	var chaine: Node3D
	var age := randf() * 5.0
	var tire := 0.0
	func cle() -> String: return "chaine_puits_%d" % int(o["id"])
	func _ready() -> void:
		add_to_group("chaines")
		var fer := Formes.matiere(Color("8d96b4")); var or_ := Formes.matiere(Color("eab84a")); var bois := Formes.matiere(Color("d9573f")); var pierre := Formes.matiere(Color("d8c8a6"))
		for x in [fer, or_, bois, pierre]: x.set_shader_parameter("vivant", 1.0)
		# un pied, une potence, une poulie
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.58, 0.22), Vector2(0.30, 0.34), Vector2(0.0, 0.34)], 24), pierre, Vector3(0, 0, -0.55))
		Formes.pose(self, Formes.cylindre(0.13, 0.17, HAUT + 0.3, 14), or_, Vector3(0, (HAUT + 0.3) / 2, -0.55))
		Formes.pose(self, Formes.cylindre(0.10, 0.10, 0.95, 12), or_, Vector3(0, HAUT + 0.15, -0.18), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(self, Formes.boule(0.20, 16), or_, Vector3(0, HAUT + 0.3, -0.55))
		var a := TorusMesh.new()
		a.inner_radius = 0.12; a.outer_radius = 0.24; a.rings = 24; a.ring_segments = 12
		Formes.pose(self, a, fer, Vector3(0, HAUT + 0.02, 0.24), Vector3.ONE, Vector3(0, 0, PI / 2))
		chaine = Formes.noeud(self, Vector3(0, HAUT, 0.42))
		var l := TorusMesh.new()
		l.inner_radius = 0.055; l.outer_radius = 0.115; l.rings = 16; l.ring_segments = 8
		for i in 11: Formes.pose(chaine, l, fer, Vector3(0, -0.10 - 0.165 * i, 0), Vector3(0.8, 1.0, 1.15), Vector3(PI / 2, 0, 0) if i % 2 else Vector3(PI / 2, PI / 2, 0))
		Formes.pose(chaine, Formes.tour([Vector2(0.0, -0.42), Vector2(0.15, -0.36), Vector2(0.20, -0.20), Vector2(0.13, -0.02), Vector2(0.05, 0.05), Vector2(0.0, 0.05)], 20), bois, Vector3(0, -1.92, 0))
		var c := StaticBody3D.new()
		c.collision_layer = 16; c.collision_mask = 0
		var s := CylinderShape3D.new()
		s.radius = 0.22; s.height = HAUT
		var cs := CollisionShape3D.new()
		cs.shape = s; cs.position = Vector3(0, HAUT / 2, -0.55)
		c.add_child(cs)
		add_child(c)
		tire = 1.0 if Jeu.fait(cle()) else 0.0
	func sous() -> bool: return monde.eau_a(global_position + Vector3.UP) > global_position.y + 1.0
	func _physics_process(dt: float) -> void:
		age += dt
		tire = move_toward(tire, 1.0 if Jeu.fait(cle()) else 0.0, dt * 2.2)
		chaine.position.y = HAUT - 0.62 * smoothstep(0.0, 1.0, tire)
		var flotte := sous()                                 # sous l'eau, la poignée remonte : elle ne pèse rien, elle non plus
		chaine.rotation = chaine.rotation.lerp(Vector3((0.35 * sin(age * 0.7) if flotte else 0.05 * sin(age * 1.3)), 0, (0.9 + 0.3 * sin(age * 0.9) if flotte else 0.05 * sin(age))), 1.0 - exp(-2.5 * dt))
		if Jeu.fait(cle()) or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y) > (1.4 if h.etat != Heros.E.NAGE else 3.0) or Vector2(d.x, d.z).length() > 1.9: return
		monde.ui.invite(self, "tirer")
		if h.controle and h.etat in [Heros.E.SOL, Heros.E.NAGE] and Input.is_action_just_pressed("parler"): tirer()
	func tirer() -> void:
		if sous():
			Jeu.son("tic", 0.6)
			ObjetsU.bulles(monde, monde.heros.global_position + Vector3.UP, 8)
			Jeu.message.emit("Dans l'eau, Ocre ne pèse rien : il s'accroche, et c'est lui qui monte.", 3.4)
			return
		Jeu.faire(cle())
		monde.heros.modele.gratte()
		Jeu.son("chaine")
		monde.cam.secoue(0.2)
		Formes.particules(monde.lieu, global_position + Vector3(0, HAUT, 0), Color("eab84a"), 14, 4.0)
		Puits.chaine.call_deferred(monde)

# ---------------------------------------------------------------- la bonde : un grand bouchon rond, au fond, devant la rivière de dessous
class Bonde extends StaticBody3D:
	var monde
	var o: Dictionary
	var r := 4.7
	var corps: Node3D
	var y0 := 0.0
	func _ready() -> void:
		add_to_group("bonde")
		r = float(o["r"])
		y0 = position.y
		collision_layer = 1; collision_mask = 0
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = r; s.height = 0.9
		c.shape = s; c.rotation.x = PI / 2
		add_child(c)
		corps = Formes.noeud(self)
		corps.rotation.x = PI / 2                             # (sculptée à plat ; son dessus regarde le puits)
		var noir := Formes.matiere(Color("4f5a86")); var or_ := Formes.matiere(Color("eab84a")); var fer := Formes.matiere(Color("8d96b4"))
		for x in [noir, or_, fer]: x.set_shader_parameter("vivant", 1.0)
		Formes.pose(corps, Formes.tour([Vector2(0.0, -0.45), Vector2(r, -0.45), Vector2(r, 0.20), Vector2(r - 0.25, 0.45), Vector2(r - 0.9, 0.45), Vector2(r - 1.1, 0.25), Vector2(0.0, 0.25)], 56), noir)
		for q in [r - 0.55, 1.5]:
			var a := TorusMesh.new()
			a.inner_radius = q - 0.13; a.outer_radius = q + 0.13; a.rings = 56; a.ring_segments = 10
			Formes.pose(corps, a, or_, Vector3(0, 0.45 if q > 2.0 else 0.30, 0))
		for i in 12: Formes.pose(corps, Formes.boule(0.17, 12), or_, Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12)) * (r - 1.35) + Vector3.UP * 0.27)
		var l := TorusMesh.new()                              # l'anneau du milieu, et les trois chaînes tendues
		l.inner_radius = 0.42; l.outer_radius = 0.62; l.rings = 28; l.ring_segments = 10
		Formes.pose(corps, l, fer, Vector3(0, 0.75, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var m := TorusMesh.new()
		m.inner_radius = 0.10; m.outer_radius = 0.20; m.rings = 16; m.ring_segments = 8
		for i in 3:
			var d := Vector3(sin(TAU * i / 3 + 0.5), 0, cos(TAU * i / 3 + 0.5))
			for j in 10: Formes.pose(corps, m, fer, d * (0.75 + 0.30 * j) + Vector3.UP * (0.75 - 0.03 * j), Vector3(0.8, 1, 1.2), Vector3(0, atan2(d.x, d.z), 0) if j % 2 else Vector3(0, atan2(d.x, d.z), PI / 2))
		if Jeu.fait("bonde_puits"): _partie()
	func _partie() -> void:
		visible = false
		collision_layer = 0
	func ouvre() -> void:                                  # elle tremble, tourne d'un quart de tour, et s'enfonce dans la roche
		var tw := create_tween()
		var dur := 0.05 if Jeu.vite else 1.0
		tw.tween_method(func(k): corps.position = Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.12 * k, 1.0, 0.4, 0.7 * dur)
		tw.tween_property(corps, "rotation:z", 1.2, 0.9 * dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "position:y", y0 - 2.0 * r - 0.6, 1.8 * dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(_partie)

# ---------------------------------------------------------------- un courant sous l'eau : il pousse de a vers b, plus fort qu'Ocre ne nage
class CourantEau extends Node3D:
	const N := 34
	var monde
	var o: Dictionary
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var r := 5.0
	var v := 9.5
	var mm: MultiMesh
	var age := 0.0
	var _g: Array[Vector3] = []
	func _ready() -> void:
		add_to_group("courants_eau")
		position = Vector3.ZERO
		a = Vector3(o["a"][0], o["a"][1], o["a"][2]); b = Vector3(o["b"][0], o["b"][1], o["b"][2])
		r = float(o["r"]); v = float(o["v"])
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := SphereMesh.new()
		q.radius = 0.05; q.height = 3.0; q.radial_segments = 6; q.rings = 8
		mm.mesh = q
		mm.instance_count = N
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		var m := Formes.matiere(Color("c8f0ff"), 0.7, false)
		m.set_shader_parameter("vivant", 1.0)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		for i in N: _g.append(Vector3(randf(), randf() * TAU, 0.25 + 0.70 * sqrt(randf())))
	func pousse_eau(p: Vector3) -> Vector3:
		var d := b - a
		var k := (p - a).dot(d) / d.length_squared()
		if k < 0.0 or k > 1.0 or (a + d * k).distance_to(p) > r: return Vector3.ZERO
		return d.normalized() * v * smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.86, k)
	func _process(dt: float) -> void:
		if a.distance_to(monde.heros.global_position) > 70.0: return
		age += dt
		var d := b - a
		var l := d.length()
		var n := d / l
		var c := n.cross(Vector3.UP).normalized(); var e := c.cross(n)
		var base := Basis.looking_at(n, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2)
		for i in N:
			var g := _g[i]
			var s := fposmod(g.x * l + age * v * (0.9 + 0.4 * g.z), l)
			var w := smoothstep(0.0, 2.0, s) * smoothstep(0.0, 2.0, l - s)
			mm.set_instance_transform(i, Transform3D(base * Basis.from_scale(Vector3(w, w, w) + Vector3.ONE * 0.001), a + n * s + (c * cos(g.y + age * 0.5) + e * sin(g.y + age * 0.5)) * g.z * (r - 1.0)))

# ---------------------------------------------------------------- un nuage d'encre : il pique, puis se défait
class Encre extends Node3D:
	const DUREE := 3.2
	var monde
	var t := 0.0
	var b: Array[MeshInstance3D] = []
	func _init(w) -> void: monde = w
	func _ready() -> void:
		var m := Formes.matiere(Color("4a2f7a"))
		m.set_shader_parameter("vivant", 1.0)
		for i in 9: b.append(Formes.pose(self, Formes.boule(0.42, 12), m, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 1.1))
	func _physics_process(dt: float) -> void:
		t += dt
		if t > DUREE: queue_free(); return
		var k := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(DUREE - 0.9, DUREE, t))
		for i in b.size(): b[i].scale = Vector3.ONE * maxf(0.01, k * (0.8 + 0.3 * sin(t * 3.0 + i * 1.7))); b[i].position += b[i].position.normalized() * dt * 0.10
		var h: Heros = monde.heros
		if k > 0.5 and (h.global_position + Vector3.UP * 0.75).distance_to(global_position) < 1.15 and not monde.occupe and not monde.histoire.scene: h.blesser(global_position, 2)

# ---------------------------------------------------------------- la sépiole : sous l'eau, elle recule en lâchant son encre ; à sec, elle fait la crêpe
class Sepiole extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.6
	var corps: Node3D
	var peau: Corps
	var depart := Vector3.ZERO
	var cap := randf() * TAU
	var vit := Vector3.ZERO
	var age := randf() * 6.0
	var attend := 0.0
	var vy := 0.0
	var _plat := 0.0
	var _boing := 0.0
	func _ready() -> void:
		for g in ["frappable", "ennemis", "sepioles"]: add_to_group(g)
		depart = position
		corps = Formes.noeud(self)
		peau = Corps.new("sepiole", true)
		corps.add_child(peau)
	func sous() -> bool: return monde.eau_a(global_position + Vector3.UP * 0.6) > global_position.y + 0.6
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position + Vector3.UP * 0.5 - global_position
		if d.length() > 55.0: return
		age += dt
		attend = maxf(0.0, attend - dt)
		_boing = maxf(0.0, _boing - dt * 2.0)
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.occupe and not monde.histoire.scene
		var hum := 0.1
		if sous():
			vy = 0.0
			_plat = move_toward(_plat, 0.0, dt * 3.0)
			var vu := libre and d.length() < 7.0 and h.etat == Heros.E.NAGE
			if vu:
				hum = 0.9
				cap = rotate_toward(cap, atan2(d.x, d.z), 4.0 * dt)
				if attend <= 0.0 and d.length() < 3.4: _crache(d)
			var but := depart + Vector3(0.8 * sin(age * 0.5), 0.35 * sin(age * 1.6), 0.8 * cos(age * 0.43))
			if vu and attend <= 0.0: but += Vector3(d.x, d.y * 0.6, d.z).limit_length(4.0)      # (curieuse, elle vient voir)
			vit = vit.lerp((but - global_position).limit_length(1.0) * 1.7, 1.0 - exp(-1.6 * dt))
			_avance(vit * dt)
			if libre and d.length() < 0.95: h.blesser(global_position)
		else:
			hum = -0.7
			_plat = move_toward(_plat, 1.0, dt * 4.0)
			vy = maxf(vy - 26.0 * dt, -18.0)
			var r: Dictionary = h._rayon(global_position + Vector3.UP * 0.4, global_position + Vector3.UP * (vy * dt - 0.02))
			if r.is_empty(): global_position.y += vy * dt
			else:
				if vy < -6.0: Jeu.son("splotch", 1.4, 0.4)
				global_position.y = r.position.y; vy = 0.0
			if global_position.y < monde.fond: queue_free(); return
			var p := Vector2(d.x, d.z).length()
			if libre and p < 1.05 and h.vy < -0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON] and h.global_position.y - global_position.y < 0.75 and h.global_position.y >= global_position.y - 0.1: _trampoline(h)
		corps.scale = Vector3(1.0 + 0.55 * _plat + 0.3 * _boing, 1.0 - 0.72 * _plat + 0.5 * _boing, 1.0 + 0.55 * _plat + 0.3 * _boing)
		rotation.y = cap
		peau.vit(dt)
		peau.mine("humeur", hum)
		peau.mine("sourire", -0.8 if _plat > 0.5 else 0.6)
		var w := age * (4.0 + vit.length() * 3.0)
		for i in 6: peau.os["t%d" % i].rotation = Vector3(0.35 * sin(w + i * 0.4), 0, 0.35 * cos(w + i * 0.4)) * (1.0 - _plat)
		for q in [["aileG", 1.0], ["aileD", -1.0]]: peau.os[q[0]].rotation = Vector3(0, 0, q[1] * 0.5 * sin(age * 11.0) * (1.0 - _plat))
	func _avance(p: Vector3) -> void:                       # (elle ne traverse pas la roche)
		if p.length() < 0.0001: return
		var c := global_position + Vector3.UP * 0.4
		if monde.heros._rayon(c, c + p + p.normalized() * 0.5).is_empty(): global_position += p
		else: vit = -vit * 0.5
	func _crache(d: Vector3) -> void:                       # hop, en arrière, et son nuage à la place
		attend = 4.0
		var e := Encre.new(monde)
		e.position = position + Vector3.UP * 0.4 + d.normalized() * 0.5
		monde.lieu.add_child(e)
		vit = -Vector3(d.x, d.y * 0.3, d.z).normalized() * 9.0
		Jeu.son("encre", randf_range(0.95, 1.1), 0.8)
		if not Jeu.fait("vu_sepiole"):
			Jeu.faire("vu_sepiole")
			Jeu.message.emit("Une sépiole ! Son encre pique : laisse-la se défaire, ou passe au large.", 3.4)
	func _trampoline(h: Heros) -> void:
		var fort := h.etat == Heros.E.PILON
		h.rebondir(24.0 if fort else (19.0 if h._tenu("saut") else 15.0), "sepiole")
		_boing = 1.0
		Jeu.son("boing", 1.25)
	func frappe(genre: String, h) -> void:
		if genre == "souffle": eclate(true)
		elif genre == "pilon" and not sous(): _trampoline(h)
		elif genre in ["coup", "plongeon"] and not sous() and _boing <= 0.0: _boing = 1.0; Jeu.son("boing", 1.6, 0.6)
	func eclate(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", randf_range(1.2, 1.35))
		for q in [["ff9ec4", 16], ["dff6ff", 14]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(q[0]), q[1], 6.0, 0.13)
		if gagne: Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 3)
		queue_free()

# ---------------------------------------------------------------- un oursin : il ne bouge pas, il pique
class Oursin extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.5
	var peau: Corps
	var age := randf() * 6.0
	func _ready() -> void:
		for g in ["frappable", "ennemis", "oursins"]: add_to_group(g)
		peau = Corps.new("oursin", true)
		peau.scale = Vector3.ONE * 1.35
		add_child(peau)
		rotation.y = randf() * TAU
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position + Vector3.UP * 0.4 - (global_position + Vector3.UP * 0.35)
		if d.length() > 30.0: return
		age += dt
		peau.vit(dt)
		peau.scale = Vector3.ONE * 1.35 * (1.0 + 0.04 * sin(age * 2.2))
		if d.length() < 5.0: rotation.y = rotate_toward(rotation.y, atan2(d.x, d.z), 1.5 * dt)
		if absf(d.y) < 0.95 and Vector2(d.x, d.z).length() < 0.85 and not monde.occupe and not monde.histoire.scene: h.blesser(global_position)
	func frappe(genre: String, _h) -> void:
		if genre != "souffle" or is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", 1.0)
		for q in [["7a5cc8", 16], ["dff6ff", 14]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(q[0]), q[1], 6.0, 0.13)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 2)
		queue_free()

# ---------------------------------------------------------------- Outremer : le poisson du puits. Il flotte debout, le nez en l'air, et suit l'eau
class Outremer extends ObjetsC.Porteur:
	const E := 5.4                           # (sculpté à la taille d'un pantin, puis agrandi)
	const TETE := 13.35                      # la hauteur du dessus de sa tête, et ce qui en dépasse de l'eau
	const FRANC := 1.55
	const DORT_Y := 2.0
	var monde
	var o: Dictionary
	var qui := "outremer"
	var corps: Corps
	var porteur: Node3D
	var rayon := 1.4
	var age := 0.0
	var _vy := 0.0
	var _nez := 0.0                          # le nez écrasé
	var _atchoum := -1.0
	var _dit := 0
	var scene_ := false                      # (une scène le fait bouger)
	func bati() -> void:
		add_to_group("outremer")
		add_to_group("frappable")
		porteur = Formes.noeud(self)
		corps = Corps.new("outremer", true)
		corps.scale = Vector3.ONE * E
		porteur.add_child(corps)
		corps.regle("doux", 0.35)
		for x in corps.find_children("*", "MeshInstance3D", true, false): x.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.3), Vector3(3.2, 3.6, 2.6))
		var t := SphereShape3D.new()                          # la tête, le corps
		t.radius = 3.10
		forme(t, Vector3(0, TETE - 3.10, 0))
		var c := CapsuleShape3D.new()
		c.radius = 3.65; c.height = 9.6
		forme(c, Vector3(0, 7.9, 0))
		position.y = _but()
		if not eveille(): corps.mine("ouvert", 0.0)
	func eveille() -> bool: return Jeu.fait("outremer")
	func nez() -> Vector3: return global_position + Vector3.UP * (TETE + 0.5)
	func centre() -> Vector3: return global_position + Vector3.UP * 11.0
	func coeur() -> Vector3: return nez()
	func invite_en() -> Vector3: return nez() + Vector3.UP * 0.4
	func _but() -> float:
		var eau: float = monde.eaux[0][4] if eveille() else DORT_Y
		return eau + FRANC - TETE
	func a_bord() -> bool:
		var h: Heros = monde.heros
		var d := h.global_position - nez()
		return Vector2(d.x, d.z).length() < 3.2 and d.y > -1.9 and d.y < 0.5 and h.is_on_floor()
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		var bord := a_bord()
		if not scene_:
			var but := _but() + 0.10 * sin(age * 0.9) - (0.16 if bord else 0.0)
			_vy += ((but - position.y) * 9.0 - _vy * 4.5) * dt
			_vy = clampf(_vy, -7.0, 7.0)
			position.y += _vy * dt
			var d := h.global_position - global_position
			if eveille() and not bord and Vector2(d.x, d.z).length() < 16.0: rotation.y = rotate_toward(rotation.y, atan2(d.x, d.z), 0.35 * dt)
			tient(h, bord)
		_anime(dt, h, bord)
		if scene_ or not eveille() or monde.occupe or monde.histoire.scene: return
		var e := h.global_position - nez()
		if bord and Vector2(e.x, e.z).length() < 1.0 and h.v < 0.4 and h.t_sol > 0.25 and _atchoum < 0.0: monde.ui.invite_mur(nez() + Vector3.UP * 1.6, "%s, puis %s : taper sur son nez" % [Jeu.touche("saut"), Jeu.touche("bas")])
		for q in monde.get_tree().get_nodes_in_group("conques"): if q.global_position.distance_to(h.global_position) < 3.2: return
		if bord or absf(e.y + 2.5) > 4.6 or Vector2(e.x, e.z).length() > 10.5 or h.etat not in [Heros.E.SOL, Heros.E.NAGE]: return
		if (nez() - h.global_position).normalized().dot(h.avant()) < 0.2: return        # (il faut le regarder)
		monde.ui.invite(self)
		if h.controle and Input.is_action_just_pressed("parler"): Puits.parle(monde, self)
	# un bon coup sur le nez
	func frappe(genre: String, h) -> void:
		if genre != "pilon" or scene_ or _atchoum >= 0.0 or not eveille(): return
		var e: Vector3 = h.global_position - nez()
		if Vector2(e.x, e.z).length() > 1.5 or e.y < -1.6: return
		eternue(h)
	func eternue(h: Heros) -> void:
		_atchoum = 0.0
		_nez = 1.0
		h.figer()
		Jeu.son("outremer_a")
		monde.cam.secoue(0.15)
		await get_tree().create_timer(0.05 if Jeu.vite else 0.85).timeout
		if not is_instance_valid(h) or not is_inside_tree(): return
		Jeu.son("atchoum")
		monde.cam.secoue(0.6)
		_atchoum = 1.0
		_vy = -6.0
		for q in [["dff6ff", 40], ["ffb0c0", 14]]: Formes.particules(monde.lieu, nez() + Vector3.UP * 0.6, Color(q[0]), q[1], 11.0, 0.18)
		h.global_position.y = maxf(h.global_position.y, nez().y - 0.2)
		h.vh = Vector3.ZERO
		h.rang = 0
		h._saute(26.0, Vector3.ZERO, "haut", false)
		if not Jeu.fait("atchoum"): Jeu.faire("atchoum")
		await get_tree().create_timer(0.05 if Jeu.vite else 1.2).timeout
		_atchoum = -1.0
	func _anime(dt: float, h: Heros, bord: bool) -> void:
		corps.vit(dt)
		var oe := corps.os
		var k := 1.0 - exp(-5.0 * dt)
		var e := h.global_position - nez()
		var pres := bord and Vector2(e.x, e.z).length() < 1.0
		_nez = lerpf(_nez, 0.85 if pres or _atchoum == 0.0 else 0.0, 1.0 - exp(-14.0 * dt))
		var bat := 0.30 * sin(age * (1.6 if absf(_vy) < 1.0 else 5.0))
		var gonfle := 0.0
		if _atchoum == 0.0: gonfle = 0.07; bat = 1.0
		elif _atchoum > 0.0: gonfle = -0.05 * sin(age * 30.0); bat = -0.9
		oe["aileG"].vers(Vector3(0, 0, -0.10 + bat), k); oe["aileD"].vers(Vector3(0, 0, 0.10 - bat), k)
		oe["queue"].vers(Vector3(0.16 * sin(age * 1.3), 0.25 * sin(age * 0.9), 0), k)
		oe["bout"].vers(Vector3(0.30 * sin(age * 1.3 - 0.8), 0.35 * sin(age * 0.9 - 0.8), 0), k)
		oe["dos"].vers(Vector3(0.05 * sin(age * 1.9), 0, 0), k)
		var s: Corps.Os = corps.os["nez"]
		s.taille(Vector3(1.0 + 0.45 * _nez, 1.0 - 0.72 * _nez, 1.0 + 0.45 * _nez))
		var q := 1.0 + 0.012 * sin(age * 1.4) + gonfle
		corps.scale = Vector3(q, 2.0 - q, q) * E
		if not eveille():
			corps.clin = -0.07
			corps.mine("ouvert", 0.0); corps.mine("sourire", 0.5)
			return
		corps.mine("ouvert", 0.0 if _atchoum >= 0.0 else 1.0) if _atchoum >= 0.0 else null
		corps.mine("sourire", 0.9 if bord else 0.6)
		corps.mine("bouche", 1.0 if _atchoum >= 0.0 else 0.0) if corps.parle <= 0.0 else null
		var v := to_local(h.global_position) - Vector3(0, 11.0, 3.0)
		corps.mine("regard", Vector2(clampf(v.x * 0.14, -1, 1), clampf(v.y * 0.14, -1, 1)))

# au lac de la Vallée, il a enfin la place de se coucher : il fait la planche, le ventre au soleil. On y monte, et ça rebondit
class Planche extends Outremer:
	const SORT := 2.3                        # ce qui dépasse de l'eau
	const MILIEU := 7.4                      # du bout de la queue au milieu du corps
	var _cap := 0.0
	var _rire := 0.0
	var _poids := 0.0
	func bati() -> void:
		add_to_group("outremer")
		add_to_group("frappable")
		_cap = rotation.y
		porteur = Formes.noeud(self)
		porteur.rotation.x = -PI / 2
		porteur.position = Vector3(0, 0, MILIEU)
		corps = Corps.new("outremer", true)
		corps.scale = Vector3.ONE * E
		porteur.add_child(corps)
		corps.regle("doux", 0.35)
		for x in corps.find_children("*", "MeshInstance3D", true, false): x.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.3), Vector3(3.2, 3.6, 2.6))
		var t := SphereShape3D.new()
		t.radius = 3.10
		forme(t, Vector3(0, 0, MILIEU - TETE + 3.10))
		var c := CapsuleShape3D.new()
		c.radius = 3.65; c.height = 9.6
		forme(c, Vector3(0, 0, MILIEU - 7.9))
		get_child(get_child_count() - 1).rotation.x = PI / 2
		position.y = _but()
	func eveille() -> bool: return true
	func nez() -> Vector3: return to_global(Vector3(0, 0.6, MILIEU - TETE - 0.2))
	func centre() -> Vector3: return to_global(Vector3(0, 2.6, MILIEU - 11.0))
	func coeur() -> Vector3: return to_global(Vector3(0, 3.6, 0))
	func invite_en() -> Vector3: return to_global(Vector3(0, 4.6, MILIEU - 11.0))
	func _but() -> float: return monde.eaux[0][4] + SORT - 3.65
	func a_bord() -> bool:
		var d := to_local(monde.heros.global_position)
		return absf(d.x) < 3.2 and absf(d.z) < 6.4 and d.y > 1.6 and d.y < 4.6 and monde.heros.is_on_floor()
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		var bord := a_bord()
		_poids = lerpf(_poids, 0.22 if bord else 0.0, 1.0 - exp(-3.0 * dt))
		_vy += ((_but() + 0.12 * sin(age * 0.8) - _poids - position.y) * 9.0 - _vy * 4.0) * dt
		position.y += _vy * dt
		rotation.y = _cap + 0.10 * sin(age * 0.17)
		tient(h, bord)
		_anime(dt, h, bord)
		if monde.occupe or monde.histoire.scene or h.etat not in [Heros.E.SOL, Heros.E.NAGE]: return
		if not bord and h.global_position.distance_to(centre()) > 7.5: return
		if not bord and (centre() - h.global_position).normalized().dot(h.avant()) < 0.0: return
		monde.ui.invite(self)
		if h.controle and Input.is_action_just_pressed("parler"): Puits.parle(monde, self)
	func frappe(genre: String, h) -> void:                     # sur le ventre : ça chatouille
		if genre != "pilon" or _rire > 0.0: return
		var d := to_local(h.global_position)
		if absf(d.x) > 3.4 or absf(d.z) > 6.8 or d.y < 1.6: return
		_rire = 1.4
		_vy = -4.5
		Jeu.son("outremer_a", 1.25, 0.8); Jeu.son("boing", 0.7, 0.7)
		for q in 2: ObjetsU.bulles(monde, h.global_position + Vector3((q * 2 - 1) * 3.4, -1.6, 0), 14, 5.0, 0.12)
		h.vh = Vector3.ZERO
		h.rang = 0
		h._saute(19.0, Vector3.ZERO, "haut", false)
	func _anime(dt: float, h: Heros, bord: bool) -> void:
		_rire = maxf(0.0, _rire - dt)
		corps.vit(dt)
		var oe := corps.os
		var k := 1.0 - exp(-5.0 * dt)
		var bat := 0.22 * sin(age * 0.9) + (0.5 * sin(age * 22.0) if _rire > 0.0 else 0.0)
		oe["aileG"].vers(Vector3(0, 0, 0.25 + bat), k); oe["aileD"].vers(Vector3(0, 0, -0.25 - bat), k)
		oe["queue"].vers(Vector3(0.10 * sin(age * 0.8), 0.22 * sin(age * 0.6), 0), k)
		oe["bout"].vers(Vector3(0.22 * sin(age * 0.8 - 0.8), 0.30 * sin(age * 0.6 - 0.8), 0), k)
		var g := 1.0 + 0.014 * sin(age * 1.1) + (0.03 * sin(age * 26.0) if _rire > 0.0 else 0.0)
		corps.scale = Vector3(g, 2.0 - g, g) * E
		corps.mine("ouvert", 0.0 if _rire > 0.0 or fmod(age, 19.0) > 14.0 else 1.0)              # (de temps en temps, il somnole)
		corps.mine("sourire", 1.2 if _rire > 0.0 or bord else 0.8)
		if corps.parle <= 0.0: corps.mine("bouche", 0.9 if _rire > 0.0 else 0.0)
		var v := corps.to_local(h.global_position) * E - Vector3(0, 11.0, 0)
		corps.mine("regard", Vector2(clampf(v.x * 0.12, -1, 1), clampf(v.y * 0.10, -1, 1)))
