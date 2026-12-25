class_name ObjetsM
# Là où l'on mélange pour la première fois : le bassin aux deux sources (vert), la roue des couleurs (orange), les deux voiles (violet).
# Une fois la recette connue, le pinceau d'Ocre refait le mélange tout seul.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"fontaine_verte": return Fontaine.new(monde, o)
		"roue_couleurs": return Roue.new(monde, o)
		"meche": return Meche.new(monde, o)
		"voiles": return Voiles.new(monde, o)
	return null

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func _vive(c: Color, lueur := 0.0, contour := true) -> ShaderMaterial: return ObjetsV._vive(c, lueur, contour)
static func _shader(chemin: String, p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(chemin)
	for k in p: m.set_shader_parameter(k, p[k])
	return m
static func _teinte(k: String) -> Color: return Objets.Goutte.TEINTES[k]

# un ruban posé sur le sol, le long de quelques points
static func ruban(pts: Array, larg: float, haut: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var a: Vector3 = pts[maxi(0, i - 1)]; var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var n := Vector3(-d.z, 0, d.x) * larg / 2
		for s in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5 + s / 2, float(i) / (pts.size() - 1)))
			st.add_vertex(pts[i] + n * s + Vector3.UP * haut)
	for i in pts.size() - 1:
		for x in [0, 1, 2, 1, 3, 2]: st.add_index(i * 2 + x)
	return st.commit()

# un signe gravé : le soleil, la goutte d'eau, la flamme
static func signe(n: Node3D, k: String, mat: Material, r := 0.30) -> void:
	match k:
		"jaune":
			Formes.pose(n, Formes.cylindre(r * 0.55, r * 0.5, 0.08, 20), mat, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
			for i in 8:
				var a := TAU * i / 8.0
				Formes.pose(n, Formes.gelule(r * 0.11, r * 0.52), mat, Vector3(cos(a), sin(a), 0) * r * 0.98, Vector3(1, 1, 0.6), Vector3(0, 0, a - PI / 2))
		"bleu":
			var p := []
			for i in 13:
				var a := PI * i / 12.0
				p.append(Vector2(r * 0.85 * sin(a) * (1.0 - 0.5 * i / 12.0), -r * 0.85 * cos(a) + r * 0.75 * pow(i / 12.0, 3)))
			Formes.pose(n, Formes.tour(p, 20), mat, Vector3.ZERO, Vector3(1, 1, 0.3))

# ---------------------------------------------------------------- le vert : une source jaune, une source bleue, et un bassin où elles se rencontrent
class Source extends ObjetsC.Peignable:
	var bassin
	var corps: Node3D
	var signe_: ShaderMaterial
	var eau: ShaderMaterial
	var goulot: Node3D
	func construit() -> void:
		couleur = "jaune" if int(o["id"]) == 0 else "bleu"
		portee = 2.6
		corps = Formes.noeud(self)
		var pierre := Formes.matiere(Color("b9a992")); var claire := Formes.matiere(Color("d3c5ac"))
		Formes.pose(corps, Formes.tour([Vector2(0, -0.6), Vector2(0.98, -0.6), Vector2(0.96, 0.10), Vector2(0.80, 0.26), Vector2(0.74, 1.15), Vector2(0.62, 1.62), Vector2(0.34, 1.86), Vector2(0, 1.92)], 9), pierre)
		Formes.pose(corps, Formes.tour([Vector2(0, 0.02), Vector2(1.06, 0.0), Vector2(1.04, 0.20), Vector2(0.80, 0.26)], 9), claire)
		var d: Vector3 = bassin.global_position - global_position
		corps.rotation.y = atan2(d.x, d.z) - rotation.y              # la pierre regarde le bassin
		signe_ = ObjetsM._vive(Color("8f836f"))
		var pivot := Formes.noeud(corps)                            # le signe, lui, regarde la clairière
		pivot.rotation.y = (0.62 if int(o["id"]) == 0 else -0.62) - corps.rotation.y
		ObjetsM.signe(Formes.noeud(pivot, Vector3(0, 1.14, 0.74)), couleur, signe_, 0.42)
		goulot = Formes.noeud(corps, Vector3(0, 0.46, 0.78))
		Formes.pose(goulot, Formes.tour([Vector2(0.10, 0), Vector2(0.19, 0.0), Vector2(0.15, 0.30), Vector2(0.10, 0.30)], 14), claire, Vector3(0, 0, -0.12), Vector3.ONE, Vector3(PI / 2, 0, 0))
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := CylinderShape3D.new()
		b.radius = 0.85; b.height = 2.4
		c.shape = b
		c.position.y = 0.65
		add_child(c)
	func consigne() -> String: return "réveiller la source"
	func refus() -> String: return "Il y a %s gravé dessus : c'est du %s qu'il lui faut" % [["un soleil", "une goutte d'eau"][int(o["id"])], couleur]
	func eveil(vite: bool) -> void:
		signe_.set_shader_parameter("teinte", ObjetsM._teinte(couleur))
		signe_.set_shader_parameter("lueur", 0.7)
		if not vite:
			Jeu.son("source")
			Formes.particules(monde.lieu, global_position + corps.global_basis.z * 0.8 + Vector3.UP * 0.6, ObjetsM._teinte(couleur), 26, 5.0, 0.12)
		bassin.coule(int(o["id"]), vite)

class Fontaine extends Node3D:
	const RAYON := 1.95
	var monde
	var o: Dictionary
	var corps: Node3D
	var eau: ShaderMaterial
	var filets := []
	var sources := []
	var arrive := [false, false]
	var solide: StaticBody3D
	var dehors := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("fontaine_verte")
		corps = Formes.noeud(self)
		var pierre := Formes.matiere(Color("b9a992")); var claire := Formes.matiere(Color("d9ccb4"))
		Formes.pose(corps, Formes.tour([Vector2(0, -1.0), Vector2(2.35, -1.0), Vector2(2.38, 0.12), Vector2(2.22, 0.24), Vector2(2.20, 0.50), Vector2(2.30, 0.58), Vector2(2.30, 0.76), Vector2(2.18, 0.82), Vector2(2.02, 0.78), Vector2(1.96, 0.40), Vector2(0, 0.40)], 30), pierre)
		var t := TorusMesh.new()
		t.inner_radius = 2.02; t.outer_radius = 2.30; t.rings = 40; t.ring_segments = 10
		Formes.pose(corps, t, claire, Vector3(0, 0.76, 0), Vector3(1, 0.7, 1))
		for i in 10:                                       # des pierres dressées tout autour
			var a := TAU * i / 10.0 + 0.3
			Formes.pose(corps, Formes.tour([Vector2(0.24, -0.2), Vector2(0.26, 0.1), Vector2(0.20, 0.42), Vector2(0, 0.5)], 7), claire, Vector3(cos(a) * 2.34, 0, sin(a) * 2.34), Vector3.ONE, Vector3(0, a, 0))
		eau = ObjetsM._shader("res://shaders/melange.gdshader", {"ca": ObjetsM._teinte("jaune"), "cb": ObjetsM._teinte("bleu"), "cm": Color("5fc84a")})
		var dq := Formes.cylindre(1.0, 1.0, 0.02, 40)
		Formes.pose(corps, dq, eau, Vector3(0, 0.64, 0), Vector3(RAYON, 1, RAYON)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		solide = StaticBody3D.new()
		var c := CollisionShape3D.new()
		var b := CylinderShape3D.new()
		b.radius = 2.28; b.height = 1.6
		c.shape = b
		c.position.y = -0.18
		solide.add_child(c)
		corps.add_child(solide)
		var fait: bool = Jeu.partie["pigments"].has("vert")
		if fait: for i in 2: Jeu.faire("source_verte_collines_%d" % i)
		if fait: arrive = [true, true]; _regle({"qa": 1.0, "qb": 1.0, "tour": 1.0, "mele": 1.0})
		if Jeu.fait("roi") or fait: _place()
		else:
			corps.visible = false
			corps.position.y = -4.0
	func _regle(p: Dictionary) -> void: for k in p: eau.set_shader_parameter(k, p[k])
	func _place() -> void:                                   # les rigoles et les deux sources
		dehors = true
		for i in 2:
			var pts: Array = o["rigoles"][i].map(func(q): return ObjetsM._v(q) - global_position)
			var lg := 0.0
			for k in pts.size() - 1: lg += pts[k].distance_to(pts[k + 1])
			var creux := Formes.pose(self, ObjetsM.ruban(pts, 1.05, 0.05), Formes.matiere(Color("9c8f7c"), 0.0, false))
			creux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in range(1, pts.size() - 1, 2):                # des galets au bord
				var d: Vector3 = (pts[k + 1] - pts[k - 1]).normalized()
				for s in [-1, 1]: Formes.pose(self, Formes.boule(0.17, 10), Formes.matiere(Color("c9bca4")), pts[k] + Vector3(-d.z, 0, d.x) * 0.55 * s + Vector3.UP * 0.06, Vector3(1.0 + 0.3 * ((k * 7) % 3), 0.7, 1.0), Vector3(0, k * 1.3, 0))
			var m := ObjetsM._shader("res://shaders/filet.gdshader", {"c": ObjetsM._teinte("jaune" if i == 0 else "bleu"), "longueur": lg})
			Formes.pose(self, ObjetsM.ruban(pts, 0.82, 0.085), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			filets.append(m)
			var s := Source.new(monde, {"genre": "source_verte", "id": i, "lieu": "collines"})
			s.bassin = self
			s.position = ObjetsM._v(o["sources"][i])
			sources.append(s)
			monde.lieu.add_child.call_deferred(s)
		if arrive[0] and arrive[1]: return
	func sort() -> void:                                      # le bassin sort de terre
		if dehors: return
		corps.visible = true
		Jeu.son("engrenage", 0.6)
		monde.cam.secoue(0.45)
		for i in 5: Formes.particules(monde.lieu, global_position + Vector3(cos(i * 1.3) * 2.2, 0.2, sin(i * 1.3) * 2.2), Color("cbb997"), 16, 4.5, 0.2)
		var tw := create_tween()
		tw.tween_property(corps, "position:y", 0.0, 0.05 if Jeu.vite else 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		Jeu.son("pilon", 0.8, 0.6)
		_place()
	func coule(i: int, vite: bool) -> void:                   # la couleur descend jusqu'au bassin
		var d := 0.02 if vite or Jeu.vite else 2.2
		var q := "qa" if i == 0 else "qb"
		var tw := create_tween()
		tw.tween_method(func(x): filets[i].set_shader_parameter("avance", x), 0.0, 1.0, d)
		if Jeu.partie["pigments"].has("vert") and vite: return
		tw.tween_callback(func(): if not vite: Jeu.son("plouf", 1.4, 0.4))
		tw.tween_method(func(x): eau.set_shader_parameter(q, x), 0.0, 1.0, d * 0.7)
		await tw.finished
		arrive[i] = true
		if arrive[0] and arrive[1] and not Jeu.partie["pigments"].has("vert"): _melange()
		elif not vite and not sources[1 - i].vif: Jeu.message.emit("Du %s dans le bassin. Il manque l'autre couleur..." % ["jaune", "bleu"][i], 2.5)
	func _melange() -> void:
		while monde.occupe or monde.histoire.scene: await get_tree().process_frame
		var h: Heros = monde.heros
		monde.histoire._debut()
		var c := global_position
		var ou := Vector3(h.global_position.x - c.x, 0, h.global_position.z - c.z).normalized() if h.global_position.distance_to(c) > 0.5 else Vector3.BACK
		monde.histoire.vol(monde.histoire.vue(c + ou * 8.0 + Vector3.UP * 5.5, c + Vector3.UP * 0.5), monde.histoire.vue(c + ou * 4.6 + Vector3.UP * 5.2, c + Vector3.UP * 0.4), 4.2)
		Jeu.son("remous")
		var tw := create_tween()
		tw.tween_method(func(x): eau.set_shader_parameter("tour", x), 0.0, 3.2, 0.05 if Jeu.vite else 3.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(x): eau.set_shader_parameter("mele", x), 0.0, 1.0, 0.05 if Jeu.vite else 1.9).set_delay(0.0 if Jeu.vite else 1.9)
		await tw.finished
		Formes.particules(monde.lieu, c + Vector3.UP * 0.9, ObjetsM._teinte("vert"), 40, 9.0, 0.16, 1.0)
		if h.global_position.distance_to(c) > 7.0 or absf(h.global_position.y - c.y) > 2.0: h.placer(c + ou * 3.6 + Vector3.UP * 0.6, atan2(-ou.x, -ou.z))
		else: h.placer(h.global_position, atan2(-ou.x, -ou.z))
		await monde.histoire.melange("vert", c + Vector3.UP)

# ---------------------------------------------------------------- l'orange : une roue, des quartiers rouges, des quartiers jaunes ; lancée très vite, l'œil mélange tout seul
class Roue extends ObjetsC.Peignable:
	const HAUT := 2.25
	const VITE := 17.0
	const TIENT := 8.0                     # (en secondes) il faut tenir la vitesse, tant qu'on ne connaît pas l'orange
	var roue: Node3D
	var mats := {}
	var quarts := []                       # quatre quartiers ; trois sont des lots, dans les stands
	var boules := []                       # les huit boules dorées du bord : elles s'allument une à une
	var vitesse := 0.0
	var rayon := 2.1
	var jauge := 0.0                       # combien d'orange est déjà fait
	var assaut := false                    # les freineuses sont là
	var _k := 0.0
	var _son := 0.0
	var _renfort := 0.0
	var _loin := 0.0
	var _fini := false
	func cle() -> String: return "roue_couleurs"
	func a(k: String) -> bool: return Jeu.fait("roue_" + k)
	func entiere() -> bool: return Stands.gagnes() == 3
	func construit() -> void:
		add_to_group("roue_couleurs")
		portee = 3.0
		if Jeu.partie["pigments"].has("orange"): for k in ["rouge", "jaune"]: Jeu.faire("roue_" + k)
		var bois := Formes.matiere(Color("9a6238")); var fonce := Formes.matiere(Color("6f4428")); var or_ := Formes.matiere(Color("e8b23a"), 0.1)
		for s in [-1, 1]:
			for q in [-1, 1]: Formes.pose(self, Formes.cylindre(0.13, 0.09, 2.7, 10), bois, Vector3(0.62 * s, 1.18, 0.42 * q), Vector3.ONE, Vector3(-0.30 * q, 0, 0.17 * s))
			Formes.pose(self, Formes.boite(Vector3(0.24, 0.20, 1.7)), fonce, Vector3(0.80 * s, 0.10, 0))
		Formes.pose(self, Formes.boite(Vector3(1.7, 0.14, 0.20)), fonce, Vector3(0, 0.20, -0.62))
		roue = Formes.noeud(self, Vector3(0, HAUT, 0.16))
		Formes.pose(self, Formes.cylindre(0.10, 0.10, 0.9, 12), fonce, Vector3(0, HAUT, -0.05), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for k in ["rouge", "jaune"]: mats[k] = ObjetsM._vive(_pale(k), 0.08, false)
		for i in 4:
			var q := Stands.quart(mats, i)
			roue.add_child(q[0]); quarts.append(q[0]); boules.append_array(q[1])
			q[0].visible = i == 3 or Stands.gagne(i)
		Formes.pose(roue, Formes.boule(0.20, 14), or_, Vector3(0, 0, 0.14), Vector3(1, 1, 0.7))
		roue.rotation.z = _repos()
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.9, 3.6, 0.9)
		c.shape = b
		c.position.y = 1.8
		add_child(c)
	func _repos() -> float:                    # il lui manque des morceaux : le plus lourd pend en bas
		var s := Vector2.ZERO
		for i in 4: if quarts[i].visible: s += Vector2.from_angle(PI / 2 * i + PI / 4)
		return 0.0 if s.length() < 0.1 else -PI / 2 - s.angle()
	func _ready() -> void:
		collision_mask = 0
		construit()
		vif = a("rouge") and a("jaune")
		add_to_group("frappable")
		if not vif: add_to_group("peignables")
	func _pale(k: String) -> Color: return ObjetsM._teinte(k) if a(k) else Color("efe6d6").lerp(ObjetsM._teinte(k), 0.24)
	func devant(h) -> bool:
		if vif or not entiere(): return false
		var manque: Array = ["rouge", "jaune"].filter(func(k): return not a(k))
		couleur = h.couleur if manque.has(h.couleur) else manque[0]
		return super.devant(h)
	func consigne() -> String: return "peindre les quartiers %s" % ("rouges" if couleur == "rouge" else "jaunes")
	func refus() -> String: return "Il reste les quartiers %s" % ("rouges et jaunes" if not a("rouge") and not a("jaune") else ("rouges" if not a("rouge") else "jaunes"))
	func touche(_p: Vector3) -> bool: return false
	func peint_en(k: String, _p: Vector3) -> void:
		Jeu.faire("roue_" + k)
		create_tween().tween_method(func(c): mats[k].set_shader_parameter("teinte", c), mats[k].get_shader_parameter("teinte"), ObjetsM._teinte(k), 0.5)
		vitesse += 2.0
		vif = a("rouge") and a("jaune")
		if vif:
			remove_from_group("peignables")
			Jeu.message.emit("Elle est belle ! Maintenant, tape dessus pour la lancer !", 3.0)
	func remet(i: int) -> void:                # un quartier revient à sa place
		var r0: float = roue.rotation.z
		quarts[i].visible = true
		vitesse = 0.0
		Formes.particules(monde.lieu, roue.global_position + global_basis.z * 0.3, Color("ffe08a"), 22, 5.0, 0.11, 0.7, true)
		Jeu.son("engrenage", 0.7); Jeu.son("coince", 0.8, 0.6)
		create_tween().tween_method(func(x): roue.rotation.z = lerp_angle(r0, _repos(), x), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func frappe(g: String, _h) -> void:
		if g != "coup": return
		if not entiere():
			Jeu.son("engrenage", 0.8)
			create_tween().tween_method(func(x): roue.rotation.z = _repos() + 0.5 * exp(-3.0 * x) * sin(x * 11.0), 0.0, 1.6, 1.6)
			var n := 3 - Stands.gagnes()
			Jeu.message.emit("Il lui manque %s." % ("encore un quartier" if n == 1 else ("deux quartiers" if n == 2 else "trois quartiers")), 2.2)
			return
		if not vif: return
		vitesse = minf(vitesse + 4.6, 27.0)
		Jeu.son("roue", 0.8 + vitesse * 0.025, 0.8)
		Formes.particules(monde.lieu, roue.global_position + global_basis.z * 0.3, ObjetsM._teinte("orange" if vitesse > VITE else ["rouge", "jaune"][randi() % 2]), 8, 4.0, 0.09, 0.5)
	# --- elles arrivent de partout pour l'arrêter
	func freineuses() -> Array: return get_tree().get_nodes_in_group("freineuses").filter(func(x): return not x.is_queued_for_deletion())
	func collees() -> int: return freineuses().filter(func(x): return x.collee()).size()
	func _arrive(n: int) -> void:
		var pris: Array = freineuses().map(func(x): return x.place)
		for i in n:
			var place := 0
			while pris.has(place): place += 1
			if place > 5: return
			pris.append(place)
			var x := Stands.Freineuse.new(monde, self, place)
			var an: float = [1.9, -1.9, 2.6, -2.6, 1.3, PI][place]     # (par les côtés et par-derrière : de face, un seul coup les prendrait avec la roue)
			var p := global_position + global_basis * (Vector3(sin(an), 0, cos(an)) * 11.0)
			x.position = ObjetsQ.au_sol(monde, p + Vector3.UP * 1.5) + Vector3.UP * 0.6
			monde.lieu.add_child(x)
			x.vy = 7.0
			Formes.particules(monde.lieu, x.position, Color("8f8a86"), 14, 4.0, 0.12)
			Jeu.son("splotch", randf_range(0.9, 1.2), 0.5)
	func _combat(dt: float) -> void:
		var h: Heros = monde.heros
		if not assaut:
			if vitesse < 8.0: return
			assaut = true; _loin = 0.0; _renfort = 0.0
			Jeu.message.emit("Des taches ! Elles veulent arrêter la roue ! Tape-les, ou barre-leur la route avec du rouge !", 4.5)
			Jeu.musique("combat")
			_arrive(3)
			return
		_loin = _loin + dt if h.global_position.distance_to(global_position) > 22.0 else 0.0
		if _loin > 2.0: _abandonne(); return
		_renfort += dt
		var veut: int = 3 + int(jauge > 0.45) + int(jauge > 0.75 and Jeu.niveau() == 2)
		if _renfort > 2.0 and freineuses().size() < veut: _renfort = 0.0; _arrive(1)
		if vitesse >= VITE: jauge += dt / TIENT * Jeu.large()
		else: jauge = maxf(0.0, jauge - 0.04 * dt)
		if jauge >= 1.0: _melange()
	func _abandonne() -> void:
		assaut = false; jauge = 0.0
		for x in freineuses(): x.s_en_va()
		Jeu.musique(monde.air())
	func _process(dt: float) -> void:
		if not entiere(): return
		vitesse = maxf(0.0, vitesse - (0.5 + (0.16 + [0.24, 0.30, 0.36][Jeu.niveau()] * (collees() if assaut else 0)) * vitesse) * dt)
		roue.rotation.z -= vitesse * dt
		if vif and not _fini and not Jeu.a_couleur("orange") and not monde.histoire.scene and not monde.occupe: _combat(dt)
		var k := smoothstep(7.0, VITE, vitesse) * (1.0 if Jeu.a_couleur("orange") else 0.35 + 0.65 * jauge) if vif else 0.0
		if absf(k - _k) > 0.004:
			_k = k
			for q in mats: mats[q].set_shader_parameter("teinte", ObjetsM._teinte(q).lerp(ObjetsM._teinte("orange"), k))
			for q in mats: mats[q].set_shader_parameter("lueur", 0.08 + 0.5 * k)
		for i in 8: boules[i].set_shader_parameter("lueur", 1.5 * clampf(jauge * 8.0 - i, 0.0, 1.0) + 0.1)
	func _melange() -> void:
		var h: Heros = monde.heros
		_fini = true
		monde.histoire._debut()
		for x in freineuses(): x.set_physics_process(false)
		var c := roue.global_position
		monde.histoire.vol(monde.histoire.vue(c + global_basis * Vector3(1.8, 0.6, 6.5), c), monde.histoire.vue(c + global_basis * Vector3(0.4, 0.3, 4.4), c), 2.6)
		var tw := create_tween()
		tw.tween_method(func(x): vitesse = x, vitesse, 30.0, 0.05 if Jeu.vite else 1.8)
		await tw.finished
		vitesse = 26.0
		Formes.particules(monde.lieu, c + global_basis.z * 0.4, ObjetsM._teinte("orange"), 44, 10.0, 0.16, 1.0)
		h.placer(global_position + global_basis * Vector3(0, 0.4, 2.6), rotation.y + PI)
		await monde.histoire.melange("orange", c)

# ---------------------------------------------------------------- la mèche du feu d'artifice : trop haute pour le pinceau, il faut une étincelle
class Meche extends ObjetsC.Peignable:
	const BOUT := 3.1
	var feu: Node3D
	func cle() -> String: return "chapitre3"
	func construit() -> void:
		couleur = "orange"
		var bois := Formes.matiere(Color("9a6238")); var rouge := Formes.matiere(Color("e04a32")); var creme := Formes.matiere(Color("f7ecd6")); var or_ := Formes.matiere(Color("e8b23a"), 0.1)
		Formes.pose(self, Formes.tour([Vector2(0, -0.1), Vector2(0.62, -0.1), Vector2(0.58, 0.16), Vector2(0.24, 0.30), Vector2(0, 0.32)], 16), bois)
		Formes.pose(self, Formes.cylindre(0.13, 0.10, 5.4, 12), bois, Vector3(0, 2.8, 0))
		for i in 3: Formes.pose(self, Formes.cylindre(0.135 - 0.006 * i, 0.13 - 0.006 * i, 0.34, 12), creme, Vector3(0, 1.0 + 1.5 * i, 0))
		Formes.pose(self, Formes.cylindre(0.72, 0.72, 0.14, 20), bois, Vector3(0, 5.5, 0))
		for i in 5:                                          # les fusées, tout en haut
			var a := TAU * i / 5.0
			var n := Formes.noeud(self, Vector3(cos(a) * 0.42, 5.6, sin(a) * 0.42))
			Formes.pose(n, Formes.cylindre(0.16, 0.16, 0.72, 12), [rouge, creme, or_][i % 3], Vector3(0, 0.36, 0))
			Formes.pose(n, Formes.cylindre(0.21, 0.0, 0.34, 12), [or_, rouge, rouge][i % 3], Vector3(0, 0.88, 0))
		var m := Formes.matiere(Color("6d5a4a"))                # la mèche descend le long du mât, et pend
		var av := Vector3(0.18, 5.5, 0.18)
		for i in 9:
			var b := Vector3(0.18 + 0.16 * sin(i * 1.2), 5.5 - (5.5 - BOUT) * (i + 1) / 9.0, 0.18 + 0.05 * i)
			var d := b - av
			var x := Formes.pose(self, Formes.gelule(0.045, d.length() + 0.08), m, (av + b) / 2)
			x.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
			av = b
		feu = Formes.noeud(self, av)
		Formes.pose(feu, Formes.boule(0.13, 10), ObjetsM._vive(Color("f2a63a"), 0.5))
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := CylinderShape3D.new()
		b.radius = 0.2; b.height = 5.6
		c.shape = b
		c.position.y = 2.8
		add_child(c)
	func devant(_h) -> bool: return false
	func touche(p: Vector3) -> bool: return p.distance_to(feu.global_position) < 1.35
	func _process(_dt: float) -> void: if not vif and feu: feu.scale = Vector3.ONE * (1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
	func peint_en(_c: String, _p: Vector3) -> void:
		if monde.histoire.lampions() < 3: Jeu.message.emit("La mèche est humide : il faut d'abord les trois lampions", 2.5); return
		vif = true
		remove_from_group("peignables")
		Jeu.son("gresille")
		var e := Formes.noeud(self, feu.position)
		Formes.pose(e, Formes.boule(0.2, 10), ObjetsM._vive(Color("ffb24a"), 1.0, false))
		var tw := create_tween()
		tw.tween_method(func(k): e.position = feu.position.lerp(Vector3(0.18, 5.5, 0.18), k); Formes.particules(monde.lieu, e.global_position, Color("ffd24a"), 2, 2.0, 0.07, 0.4), 0.0, 1.0, 0.05 if Jeu.vite else 1.3)
		await tw.finished
		e.queue_free()
		await monde.histoire.meche_allumee()
	func eveil(_vite: bool) -> void: feu.visible = false

# ---------------------------------------------------------------- le violet : deux voiles de gaze devant la lumière ; un bleu, un rouge, glissés l'un sur l'autre
class Voile extends ObjetsC.Peignable:
	const L := 3.7
	const H := 4.5
	var groupe
	var rayon := 1.9
	var m: ShaderMaterial
	var lueur: MeshInstance3D
	var ml: StandardMaterial3D
	func cle() -> String: return "voile_%d" % int(o["id"])
	func peinte() -> String: return str(Jeu.partie["choix"].get(cle(), ""))
	func _ready() -> void:
		collision_layer = 0; collision_mask = 0
		portee = 2.2
		m = ObjetsM._shader("res://shaders/voile.gdshader", {})
		var p := PlaneMesh.new()
		p.size = Vector2(L, H)
		p.orientation = PlaneMesh.FACE_Z
		p.subdivide_width = 24; p.subdivide_depth = 8
		var n := Formes.pose(self, p, m, Vector3(0, H / 2 + 0.25, 0))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var or_ := Formes.matiere(Color("d9a23a"))
		Formes.pose(self, Formes.gelule(0.07, L + 0.4), or_, Vector3(0, H + 0.27, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		for s in [-1, 1]:
			var t := TorusMesh.new()
			t.inner_radius = 0.10; t.outer_radius = 0.16
			Formes.pose(self, t, or_, Vector3(s * L * 0.42, H + 0.42, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		var q := PlaneMesh.new()                                # la lumière colorée, sur le plancher
		q.size = Vector2(L * 1.25, 3.6)
		ml = StandardMaterial3D.new()
		ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ml.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5)
		g.gradient = Gradient.new()
		g.gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
		g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
		ml.albedo_texture = g
		lueur = Formes.pose(self, q, ml, Vector3(0, 0.04 + 0.01 * int(o["id"]), 2.1))
		lueur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lueur.visible = false
		if peinte() != "": _teint(peinte(), true)
	func _teint(k: String, vite := false) -> void:
		m.set_shader_parameter("c", ObjetsM._teinte(k))
		lueur.visible = true
		ml.albedo_color = Color(ObjetsM._teinte(k), 0.0)
		var tw := create_tween().set_parallel()
		tw.tween_method(func(x): m.set_shader_parameter("peint", x), 0.0, 1.0, 0.02 if vite else 1.1)
		tw.tween_property(ml, "albedo_color:a", 0.75, 0.02 if vite else 1.4)
	func reste() -> Array: return ["bleu", "rouge"].filter(func(k): return groupe.voiles.all(func(v): return v.peinte() != k))
	func devant(h) -> bool:
		if h.couleur == "" or peinte() != "": return false
		var l := reste()
		couleur = h.couleur if l.has(h.couleur) else l[0]
		var d := to_local(h.global_position)
		return absf(d.x) < L * 0.55 and absf(d.z) < portee and absf(d.y) < 2.0
	func touche(_p: Vector3) -> bool: return false
	func consigne() -> String: return "peindre le voile en %s" % couleur
	func refus() -> String:
		var l := reste()
		return "Il y a un « ? » entre le bleu et le rouge..." if l.size() == 2 else "L'autre est déjà %s : celui-là, plutôt en %s" % ["rouge" if l[0] == "bleu" else "bleu", l[0]]
	func peint_en(k: String, _p: Vector3) -> void:
		Jeu.partie["choix"][cle()] = k
		Jeu.sauver()
		remove_from_group("peignables")
		_teint(k)
		groupe.peint()
	func frappe(genre: String, h) -> void: groupe.pousse(self, genre, h)

class Voiles extends Node3D:
	const ECART := 5.2
	var monde
	var o: Dictionary
	var voiles := []
	var fini := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("voiles")
		fini = Jeu.partie["pigments"].has("violet")
		if fini: for i in 2: Jeu.partie["choix"]["voile_%d" % i] = ["bleu", "rouge"][i]
		var bois := Formes.matiere(Color("7a5236"))
		var rail := Formes.noeud(self, Vector3(0, 5.05, 0))
		Formes.pose(rail, Formes.cylindre(0.08, 0.08, 2 * ECART + 4.6, 10), bois, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2))
		for s in [-1, 1]:
			Formes.pose(rail, Formes.boule(0.18, 12), Formes.matiere(Color("d9a23a")), Vector3(s * (ECART + 2.3), 0, 0))
			Formes.pose(rail, Formes.cylindre(0.03, 0.03, 8.0, 6), bois, Vector3(s * (ECART + 1.6), 4.0, 0))
		for i in 2:
			var v := Voile.new(monde, {"genre": "voile", "id": i})
			v.groupe = self
			voiles.append(v)
		for i in 2:
			voiles[i].position = Vector3(0.0 if fini else (ECART if i else -ECART), 0, 0.18 if i else -0.18)
			add_child(voiles[i])
		if fini: _violet(true)
		if not Jeu.fait("fusain3") and not fini: visible = false; position.y += 11.0
		else: _pret()
	func _pret() -> void:
		visible = true
		if fini: return
		for v in voiles: if v.peinte() == "": v.add_to_group("peignables")
		if voiles.all(func(v): return v.peinte() != ""): _glissent()
	func sort() -> void:                                      # ils descendent des cintres
		if visible: return
		visible = true
		Jeu.son("voile", 0.8)
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 11.0, 0.05 if Jeu.vite else 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		_pret()
	func peint() -> void:
		if voiles.all(func(v): return v.peinte() != ""):
			_glissent()
			Jeu.message.emit("Un bleu, un rouge ! Tape dessus pour les faire glisser l'un sur l'autre", 3.5)
	func _glissent() -> void: for v in voiles: v.add_to_group("frappable")
	var _attend := 0.0                                         # un coup de pinceau ne pousse qu'une fois
	func _process(dt: float) -> void: _attend -= dt
	func pousse(v, _genre: String, _h) -> void:
		if fini or _attend > 0.0: return
		_attend = 0.0 if Jeu.vite else 0.38
		Jeu.son("voile", randf_range(0.95, 1.1))
		var x: float = move_toward(v.position.x, 0.0, 1.8)
		create_tween().tween_property(v, "position:x", x, 0.05 if Jeu.vite else 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if absf(x) < 0.05:
			v.remove_from_group("frappable")
			if voiles.all(func(q): return q == v or absf(q.position.x) < 0.3): _melange()
			else: Jeu.message.emit("Juste au milieu ! À l'autre, maintenant", 2.0)
	func _violet(vite := false) -> void:
		for v in voiles:
			var c: Color = ObjetsM._teinte(v.peinte())
			create_tween().tween_method(func(k): v.m.set_shader_parameter("c", c.lerp(ObjetsM._teinte("violet"), k)); v.ml.albedo_color = Color(c.lerp(ObjetsM._teinte("violet"), k), 0.8), 0.0, 1.0, 0.02 if vite or Jeu.vite else 1.6)
		var l := OmniLight3D.new()
		l.light_color = Color("b48aff"); l.omni_range = 9.0; l.light_energy = 0.0
		l.position = Vector3(0, 2.4, 1.6)
		add_child(l)
		create_tween().tween_property(l, "light_energy", 2.0, 0.02 if vite else 1.6)
	func _melange() -> void:
		fini = true
		while monde.occupe or monde.histoire.scene: await get_tree().process_frame
		monde.histoire._debut()
		var c := global_position + Vector3.UP * 2.3
		monde.histoire.vol(monde.histoire.vue(c + Vector3(3.0, 1.6, 9.5), c), monde.histoire.vue(c + Vector3(0.6, 0.6, 7.0), c), 3.2)
		await get_tree().create_timer(0.05 if Jeu.vite else 0.6).timeout
		Jeu.son("miroir", 0.8)
		_violet()
		await get_tree().create_timer(0.05 if Jeu.vite else 2.0).timeout
		Formes.particules(monde.lieu, c, ObjetsM._teinte("violet"), 44, 9.0, 0.16, 1.0)
		monde.heros.placer(global_position + Vector3(0, 0.3, 3.0), PI)
		await monde.histoire.melange("violet", c)
