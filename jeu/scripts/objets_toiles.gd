class_name ObjetsT
# Les mécanismes des tableaux cachés : la Cuisine géante (plaques, grille-pain, vapeur), la trappe de la boulangerie, la Bibliothèque géante (livres qui sortent, page-tremplin).

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"plaque": x = Plaque.new()
		"grillepain": x = GrillePain.new()
		"vapeur": x = Vapeur.new()
		"trappe": x = Trappe.new()
		"livre": x = Livre.new()
		"gardelivres": x = GardeLivres.new()
		"page": x = Page.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

# ---------------------------------------------------------------- une plaque de cuisson : froide, puis elle tremblote, puis elle brûle
class Plaque extends Node3D:
	const PRES := 0.9                          # le temps où elle prévient
	var monde
	var o: Dictionary
	var r := 2.0
	var duree := 5.4
	var age := 0.0
	var mats: Array[ShaderMaterial] = []
	var fonte: ShaderMaterial
	var fumee: CPUParticles3D
	var _avant := 0
	func _ready() -> void:
		add_to_group("plaques")
		r = float(o["r"]); duree = float(o["duree"])
		age = float(o.get("phase", 0.0)) * duree
		fonte = Formes.matiere(Color("4b4754"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.05), Vector2(r - 0.08, 0.09), Vector2(0.0, 0.09)], 40), fonte)
		for i in 4:
			var q := r * (0.24 + 0.2 * i)
			var m := Formes.matiere(Color("6a6472"), 0.0, false)
			mats.append(m)
			Formes.pose(self, Formes.tour([Vector2(q - 0.11, 0.09), Vector2(q - 0.07, 0.13), Vector2(q + 0.07, 0.13), Vector2(q + 0.11, 0.09)], 40), m)
		fumee = CPUParticles3D.new()
		var b := SphereMesh.new()
		b.radius = 0.09; b.height = 0.18; b.radial_segments = 8; b.rings = 4
		b.material = Formes.matiere(Color("ffd9b0"), 0.6, false)
		fumee.mesh = b
		fumee.amount = 14; fumee.lifetime = 1.0
		fumee.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fumee.emission_sphere_radius = r * 0.7
		fumee.direction = Vector3.UP; fumee.spread = 8.0; fumee.gravity = Vector3.ZERO
		fumee.initial_velocity_min = 0.8; fumee.initial_velocity_max = 1.8
		fumee.scale_amount_min = 0.4; fumee.scale_amount_max = 1.0
		fumee.position.y = 0.1
		fumee.emitting = false
		add_child(fumee)
	func phase() -> int:                        # 0 : froide, 1 : elle va chauffer, 2 : brûlante
		var t := fmod(age, duree)
		return 0 if t < duree * 0.5 else (1 if t < duree * 0.5 + PRES else 2)
	func _physics_process(dt: float) -> void:
		age += dt
		var p := phase()
		var k := 0.0
		match p:
			1: k = 0.28 + 0.22 * sin(age * 26.0)
			2: k = 1.0
		for i in mats.size():
			mats[i].set_shader_parameter("teinte", Color("6a6472").lerp(Color("ff6a2c"), k))
			mats[i].set_shader_parameter("lueur", 0.75 * k)
		fonte.set_shader_parameter("teinte", Color("4b4754").lerp(Color("b2452c"), k * 0.7))
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var pres := d.length() < 13.0
		if p != _avant:
			_avant = p
			fumee.emitting = p == 2
			if p == 1 and pres: Jeu.son("chauffe", 1.0, 0.8)
		if p == 2 and d.y > -0.3 and d.y < 0.55 and Vector2(d.x, d.z).length() < r and h.controle and not monde.occupe:
			if h.blesser(global_position + Vector3(d.x, 0, d.z) * 0.98 - h.avant() * 0.4): Jeu.son("gresille")

# ---------------------------------------------------------------- le grille-pain : les tartines descendent, il chauffe... et ping ! tout ce qui est dessus s'envole
class GrillePain extends ObjetsC.Porteur:
	const CYCLE := 4.2
	const PRET := 3.1                          # (le moment où ça saute)
	var monde
	var o: Dictionary
	var age := 0.0
	var pains: Array[Node3D] = []
	var levier: Node3D
	var lueur: ShaderMaterial
	var haut := 2.9
	var _saute := false
	func bati() -> void:
		add_to_group("grillepains")
		set_meta("matiere", "pierre")
		var email := Formes.matiere(Color("e2564a")); var acier := Formes.matiere(Color("dcd8e2")); var noir := Formes.matiere(Color("3a3440"))
		var corps := Formes.noeud(self)
		var g := CapsuleMesh.new()                                      # un pain de métal, tout rond, posé sur le flanc
		g.radius = 1.5; g.height = 5.2; g.radial_segments = 28; g.rings = 8
		Formes.pose(corps, g, email, Vector3(0, 1.45, 0), Vector3(0.98, 1.0, 1.0), Vector3(0, 0, PI / 2))
		Formes.pose(corps, Formes.boite(Vector3(4.0, 0.5, 2.5)), noir, Vector3(0, 0.25, 0))
		Formes.pose(corps, Formes.boite(Vector3(4.2, 0.32, 2.3)), acier, Vector3(0, haut - 0.15, 0))
		lueur = Formes.matiere(Color("3a3440"), 0.0, false)
		for s in [-1, 1]:
			Formes.pose(corps, Formes.boite(Vector3(3.3, 0.05, 0.62)), lueur, Vector3(0, haut + 0.005, s * 0.55))
			var n := Formes.noeud(self, Vector3(0, haut, s * 0.55))
			Formes.pose(n, Formes.boite(Vector3(2.7, 1.5, 0.34)), Formes.matiere(Color("e8b468")), Vector3(0, -0.72, 0))
			Formes.pose(n, Formes.gelule(0.24, 2.9), Formes.matiere(Color("a8672e")), Vector3(0, 0.02, 0), Vector3(1, 1, 0.85), Vector3(0, 0, PI / 2))
			pains.append(n)
		levier = Formes.noeud(self, Vector3(2.62, 1.9, 0))
		Formes.pose(levier, Formes.boite(Vector3(0.55, 0.24, 0.7)), noir)
		for s in [-1, 1]: Formes.pose(corps, Formes.cylindre(0.2, 0.2, 0.1, 14), acier, Vector3(s * 0.7, 0.9, 1.5), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var b := BoxShape3D.new()
		b.size = Vector3(4.2, haut, 2.3)
		forme(b, Vector3(0, haut / 2, 0))
		var c := CapsuleShape3D.new()
		c.radius = 1.42; c.height = 5.0
		var cs := CollisionShape3D.new()
		cs.shape = c; cs.position.y = 1.42; cs.rotation.z = PI / 2
		add_child(cs)
	func _physics_process(dt: float) -> void:
		age += dt
		var t := fmod(age, CYCLE)
		var bas := smoothstep(0.55, 1.0, t) * (1.0 - smoothstep(PRET - 0.02, PRET + 0.06, t))
		var y := haut + 0.42 - 0.40 * bas
		if t > PRET and t < PRET + 0.5: y += 0.9 * sin((t - PRET) / 0.5 * PI)
		for n in pains: n.position.y = y
		levier.position.y = 2.0 - 1.1 * bas
		var k := bas * clampf((t - 1.0) / (PRET - 1.0), 0.0, 1.0)
		lueur.set_shader_parameter("teinte", Color("3a3440").lerp(Color("ff7a34"), k))
		lueur.set_shader_parameter("lueur", 0.8 * k)
		var h: Heros = monde.heros
		var d: Vector3 = h.global_position - global_position
		var pres := d.length() < 14.0
		if t < PRET: _saute = false
		if pres and t > PRET - 0.85 and fmod(t, 0.28) < dt: Jeu.son("tic", 1.5, 0.6)                # (il tictaque avant de sauter)
		if t >= PRET and not _saute:
			_saute = true
			if pres: Jeu.son("ping")
			for n in pains: Formes.particules(monde.lieu, n.global_position + Vector3.UP * 0.4, Color("c98a4c"), 5, 3.0, 0.08)
			if absf(d.x) < 2.2 and absf(d.z) < 1.35 and d.y > haut - 0.4 and d.y < haut + 1.2 and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.AIR, Heros.E.PILON, Heros.E.GLISSE]:
				h.etat = Heros.E.AIR
				h.vh = Vector3.ZERO
				h.rebondir(float(o.get("force", 23.0)), "ping")

# ---------------------------------------------------------------- la vapeur de la bouilloire : quand on l'a mise à chauffer, elle porte, un moment
class Vapeur extends Reveils.Geyser:
	var reste := 0.0
	var attend := 0.0
	var fini := false                          # (pour toujours)
	func construit() -> void:
		super()
		add_to_group("nuages")                  # (le même bouton que les nuages)
		add_to_group("poussees")
		air.lifetime = haut / 9.0
	func cle() -> String: return o.get("toujours", "")
	func eveil(vite: bool) -> void:
		super(vite)
		fini = true
	func viens(d: float, _retard: float) -> void:
		if fini: return
		attend = 1.3
		reste = d * Jeu.large()
		Jeu.son("bouilloire")
	func _physics_process(dt: float) -> void:
		if not fini and reste > 0.0:
			reste -= dt
			attend -= dt
			var va := attend <= 0.0 and reste > 0.0
			if va != on:
				on = va
				air.visible = true
				air.emitting = va
				Jeu.son("vent" if va else "nuage", 1.0, 0.7)
		super(dt)
	func pousse(p: Vector3) -> float: return super(p) if on else 0.0

# ---------------------------------------------------------------- une trappe dans le plancher : on la soulève, et on descend
class Trappe extends Node3D:
	var monde
	var o: Dictionary
	var volet: Node3D
	var va := false
	func _ready() -> void:
		var bois := Formes.matiere(Color("a8703c")); var clair := Formes.matiere(Color("c98a4c")); var fer := Formes.matiere(Color("5a5a68"))
		Formes.pose(self, Formes.boite(Vector3(1.9, 0.05, 1.6)), Formes.matiere(Color("8a5233")), Vector3(0, 0.02, 0))
		Formes.pose(self, Formes.boite(Vector3(1.62, 0.012, 1.32)), Formes.matiere(Color("2c2430"), 0.0, false), Vector3(0, 0.05, 0))
		for k in 3: Formes.pose(self, Formes.boite(Vector3(1.2, 0.01, 0.2)), Formes.matiere(Color("8a5233").darkened(0.25 * k), 0.0, false), Vector3(0, 0.058, 0.44 - 0.36 * k))      # (les premières marches)
		volet = Formes.noeud(self, Vector3(0, 0.07, -0.68))
		for k in 4: Formes.pose(volet, Formes.boite(Vector3(0.39, 0.07, 1.34)), clair if k % 2 else bois, Vector3(-0.6 + 0.4 * k, 0.03, 0.68))
		for z in [0.24, 1.1]: Formes.pose(volet, Formes.boite(Vector3(1.56, 0.04, 0.13)), fer, Vector3(0, 0.08, z))
		Formes.pose(volet, _anneau(), fer, Vector3(0, 0.13, 0.95))
	func _anneau() -> TorusMesh:
		var t := TorusMesh.new()
		t.inner_radius = 0.09; t.outer_radius = 0.14; t.rings = 18; t.ring_segments = 8
		return t
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if va or absf(d.y) > 0.8 or Vector2(d.x, d.z).length() > 1.5 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, o.get("invite", "descendre"))
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			va = true
			Jeu.son("trappe")
			create_tween().tween_property(volet, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			monde.aller(o["vers"])

# ---------------------------------------------------------------- les livres qui sortent des rayons
# (l'origine d'un livre est au pied de son dos, au ras des autres ; +z va vers le milieu de la pièce)
class GardeLivres extends Node3D:              # il compte le temps de chaque escalier de livres
	var monde
	var o: Dictionary
	var restes := {}
	var depuis := {}
	func _ready() -> void: add_to_group("gardelivres")
	func appelle(c: String) -> void:
		restes[c] = float(o["durees"][c])
		if not depuis.has(c): depuis[c] = 0.0
	func reste(c: String) -> float: return restes.get(c, 0.0)
	func _physics_process(dt: float) -> void:
		for c in restes.keys():
			var a: float = restes[c]
			restes[c] = a - dt
			depuis[c] += dt
			if a > 0.0 and fmod(a, 1.0 if a > 2.5 else 0.5) < dt: Jeu.son("tic", 1.0 if a > 2.5 else 1.35, 0.7)
			if restes[c] <= 0.0: restes.erase(c); depuis.erase(c); Jeu.son("livre", 0.8)

class Livre extends ObjetsC.Porteur:
	var monde
	var o: Dictionary
	var l := 1.0
	var h := 2.0
	var p := 2.1
	var k := 0.0                               # 0 : rangé, 1 : sorti
	var rayon := 1.1                           # (ce qu'un coup de pinceau peut toucher)
	var corps: Node3D
	var _p0 := Vector3.ZERO
	var _age := 0.0
	var _garde: Node3D
	var _allait := 0.0
	func bati() -> void:
		l = float(o["l"]); h = float(o["h"]); p = float(o["p"])
		_p0 = position
		_age = randf() * 5.0 if not o.has("cycle") else float(o["phase"]) * float(o["cycle"])
		set_meta("matiere", "bois")
		add_to_group("livres")
		if o.get("etoile", 0) or o.get("envers", 0): add_to_group("frappable"); rayon = 0.9
		corps = Formes.noeud(self)
		var cuir := Formes.matiere(Color(o["couleur"])); var or_ := Formes.matiere(Color("f0c650") if not o.get("etoile", 0) else Color("fff2c0"), 0.15 if o.get("etoile", 0) else 0.0)
		if o.get("etoile", 0): cuir = Formes.matiere(Color("e8b13c"), 0.22)
		var page := Formes.matiere(Color("f6ead0"))
		var b := 0.09
		Formes.pose(corps, Formes.boite(Vector3(l - 2 * b, h - 0.08, p - 0.12)), page, Vector3(0, h / 2, -p / 2 - 0.03))
		for s in [-1, 1]: Formes.pose(corps, Formes.boite(Vector3(b, h, p)), cuir, Vector3(s * (l / 2 - b / 2), h / 2, -p / 2))
		Formes.pose(corps, Formes.cylindre(l / 2, l / 2, h, 20), cuir, Vector3(0, h / 2, -0.02), Vector3(1, 1, 0.22))             # le dos, un peu bombé
		for y in [0.10, 0.90]: Formes.pose(corps, Formes.cylindre(l / 2 + 0.012, l / 2 + 0.012, maxf(0.05, h * 0.035), 20), or_, Vector3(0, h * y, -0.02), Vector3(1, 1, 0.24))
		var face := Formes.noeud(corps, Vector3(0, h * 0.55, 0.22 * l / 2))
		if o.get("envers", 0): face.rotation.z = PI; face.scale = Vector3.ONE * 1.75; face.position.y = h * 0.60
		if o.get("etoile", 0):                                          # une étoile usée par les coups
			for i in 5: Formes.pose(face, Formes.gelule(0.055, 0.34), or_, Vector3(sin(TAU * i / 5) * 0.13, cos(TAU * i / 5) * 0.13, 0.0), Vector3(1, 1, 0.6), Vector3(0, 0, -TAU * i / 5))
		elif o.get("envers", 0):                                        # un petit bonhomme, la tête en bas
			var enc := Formes.matiere(Color("fff2c0"), 0.1)
			Formes.pose(face, Formes.boule(0.17, 14), enc, Vector3(0, 0.42, 0), Vector3(1, 1, 0.3))
			Formes.pose(face, Formes.boule(0.15, 14), Formes.matiere(Color("d8432f")), Vector3(0.03, 0.58, 0.01), Vector3(1.1, 0.45, 0.4))
			Formes.pose(face, Formes.gelule(0.05, 0.5), enc, Vector3(0, 0.08, 0), Vector3(1, 1, 0.6))
			for s in [-1, 1]:
				Formes.pose(face, Formes.gelule(0.04, 0.36), enc, Vector3(s * 0.14, 0.14, 0), Vector3(1, 1, 0.6), Vector3(0, 0, s * 0.9))
				Formes.pose(face, Formes.gelule(0.045, 0.40), enc, Vector3(s * 0.10, -0.26, 0), Vector3(1, 1, 0.6), Vector3(0, 0, s * 0.4))
		else: Formes.pose(face, Formes.boite(Vector3(l * 0.5, minf(0.5, h * 0.22), 0.05)), or_)
		if o.get("etoile", 0) == 0 and h < 4.0:                       # un signet qui dépasse : celui-là bouge
			Formes.pose(corps, Formes.boite(Vector3(0.16, 0.42, 0.02)), Formes.matiere(Color("d8432f")), Vector3(l * 0.22, h * 0.22, 0.13 * l), Vector3.ONE, Vector3(-0.25, 0, 0.1))
		var c := BoxShape3D.new()
		c.size = Vector3(l, h, p)
		forme(c, Vector3(0, h / 2, -p / 2))
		k = _but(0.0)
		_place()
	func garde() -> Node3D:
		if _garde == null or not is_instance_valid(_garde): _garde = get_tree().get_first_node_in_group("gardelivres")
		return _garde
	func pousseur() -> bool: return o.has("cycle") and h > 4.0
	func _but(dt: float) -> float:
		var g := garde()
		if o.get("etoile", 0): return 0.0 if g != null and g.reste(o["cle"]) > 0.0 else 1.0
		if o.has("quand") and (Jeu.fait(o["quand"])): return 1.0
		if o.has("cycle"):
			_age += dt
			var t := fmod(_age / float(o["cycle"]), 1.0)
			return 1.0 if t < (0.34 if pousseur() else 0.62) else 0.0
		if g == null or g.reste(o.get("cle", "")) <= 0.0: return 0.0
		return 1.0 if g.depuis.get(o["cle"], 0.0) > 0.22 * float(o.get("rang", 0)) else 0.0
	func _tremble() -> float:                  # il prévient, avant de rentrer (ou de pousser)
		if o.has("cycle"):
			var t := fmod(_age / float(o["cycle"]), 1.0)
			return 1.0 if (t > 0.82 if pousseur() else t > 0.48 and t < 0.62) else 0.0
		var g := garde()
		if g == null or o.get("etoile", 0) or o.has("quand") and Jeu.fait(o["quand"]): return 0.0
		var r: float = g.reste(o.get("cle", ""))
		return 1.0 if r > 0.0 and r < 1.3 else 0.0
	func _place() -> void:
		var e := k * k * (3.0 - 2.0 * k)
		position = _p0 + basis.z * float(o["sort"]) * e
	func _physics_process(dt: float) -> void:
		var but := _but(dt)
		var t := _tremble()
		corps.position = Vector3(sin(_age * 50.0 + Time.get_ticks_msec() * 0.05) * 0.025 * t, 0, 0.12 * t if pousseur() else 0.0)
		var va := signf(but - k)
		if va != 0.0:
			var hd: Heros = monde.heros
			if va != _allait and hd.global_position.distance_to(global_position) < 15.0: Jeu.son("livre", randf_range(0.92, 1.1) * (1.0 if va > 0.0 else 0.85), 0.9)
			k = move_toward(k, but, dt / (0.22 if pousseur() and va > 0.0 else 0.45 if absf(float(o["sort"])) < 5.0 else 0.8))
			_place()
			if va > 0.0 and pousseur() and k > 0.1: _bouscule(hd)
		_allait = va
	func _bouscule(hd: Heros) -> void:         # le grand livre sort d'un coup : il ne blesse pas, mais il pousse
		var q := to_local(hd.global_position)
		if absf(q.x) > l / 2 + 0.35 or q.y < -0.5 or q.y > h or q.z < -0.6 or q.z > 0.95 or not hd.controle: return
		hd.etat = Heros.E.AIR
		hd.vh = global_basis.z * 8.5
		hd.vy = 6.5
		hd.global_position += global_basis.z * maxf(0.0, 0.5 - q.z)
		Jeu.son("coince", 0.8, 0.8)
		monde.cam.secoue(0.15)
	func frappe(_genre: String, _h) -> void:
		if o.get("envers", 0):
			if Jeu.fait(o["quand"]): return
			remove_from_group("frappable")
			Jeu.son("carillon")
			monde.cam.secoue(0.2)
			for i in 3: Formes.particules(monde.lieu, global_position + Vector3.UP * (1.0 + i) + basis.z * 0.3, Color("fff2c0"), 10, 3.0, 0.07)
			Jeu.faire(o["quand"])
			return
		var g := garde()
		if g == null or g.reste(o["cle"]) > float(o.get("l", 1.0)) and g.reste(o["cle"]) > float(g.o["durees"][o["cle"]]) - 0.5: return
		Jeu.son("coince", 1.3, 0.8)
		Formes.particules(monde.lieu, global_position + Vector3.UP * h * 0.5 + global_basis.z * 0.4, Color("ffe08a"), 14, 4.0, 0.08)
		g.appelle(o["cle"])

# ---------------------------------------------------------------- un gros livre ouvert, posé à plat : ses pages font ressort
class Page extends StaticBody3D:
	var monde
	var o: Dictionary
	var pages: Array[Node3D] = []
	var _d := 0.0
	func _ready() -> void:
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "toile"); set_meta("rebond", float(o["force"]) / 1.06); set_meta("droit", true)
		var cuir := Formes.matiere(Color("b0503f")); var blanc := Formes.matiere(Color("fbf1da")); var encre := Formes.matiere(Color("7a6a8a"), 0.0, false)
		for s in [-1, 1]:
			Formes.pose(self, Formes.boite(Vector3(1.9, 0.12, 2.5)), cuir, Vector3(s * 0.94, -0.05, 0), Vector3.ONE, Vector3(0, 0, s * 0.05))
			for i in 3:
				var n := Formes.noeud(self, Vector3(0, 0.05 + 0.05 * i, 0))
				n.rotation.z = s * (0.06 + 0.02 * i)
				Formes.pose(n, Formes.boite(Vector3(1.74, 0.045, 2.3)), blanc, Vector3(s * 0.88, 0, 0))
				if i == 2: for j in 7: Formes.pose(n, Formes.boite(Vector3(1.2 if j % 3 else 0.8, 0.012, 0.07)), encre, Vector3(s * 0.9 - (0.0 if j % 3 else 0.2), 0.026, -0.85 + 0.28 * j))
				pages.append(n)
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(3.6, 0.34, 2.5)
		c.shape = b; c.position.y = 0.03
		add_child(c)
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var q := to_local(h.global_position)
		if absf(q.x) < 2.0 and absf(q.z) < 1.5 and q.y > 0.0 and q.y < 1.2 and h.vy > 12.0 and _d <= 0.0:
			_d = 1.0
			Jeu.son("pages")
			for i in 2: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Color("fbf1da"), 10, 5.0, 0.12)
			if o.has("etape") and not Jeu.fait(o["etape"]):
				Jeu.faire(o["etape"])
				Jeu.message.emit("En bas, les livres restent sortis : le chemin du quatrième rayon est ouvert.", 4.0)
		_d = maxf(0.0, _d - dt * 1.4)
		for i in pages.size():
			var s := -1.0 if i < 3 else 1.0
			pages[i].rotation.z = s * (0.06 + 0.02 * (i % 3) + _d * absf(sin(_d * 9.0 + i)) * 0.35 * (i % 3))
