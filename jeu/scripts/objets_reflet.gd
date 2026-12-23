class_name ObjetsR
# Le Reflet (scripts/reflet.gd) : les ronds à traverser de ricochet en ricochet, les deux cloches de midi, et les deux sœurs, Aube et Brune.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"ronds_eau": x = Ronds.new()
		"cloche_midi": x = Cloche.new()
		"jumelle": return Jumelle.new(monde, o)
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

# ---------------------------------------------------------------- huit ronds, un sur deux de chaque côté : on les passe sans jamais se poser
class Ronds extends Node3D:
	const R := 1.7
	var monde
	var o: Dictionary
	var n: Array[Node3D] = []
	var mats: Array[ShaderMaterial] = []
	var ou: Array[Vector3] = []
	var cote: Array[int] = []
	var k := 0                                # le prochain à passer
	var age := 0.0
	var _dit := 0.0
	func fini() -> bool: return Jeu.fait("ronds_eau")
	func _ready() -> void:
		var t := TorusMesh.new()
		t.inner_radius = R - 0.13; t.outer_radius = R + 0.05
		t.rings = 40; t.ring_segments = 12
		var pts: Array = o["pts"]
		for i in pts.size():
			ou.append(Vector3(pts[i][0], pts[i][1], pts[i][2]))
			cote.append(Reflet.num(o["cotes"][i]))
			var x := Formes.noeud(self, ou[i])
			var a: Vector3 = Vector3(pts[mini(i + 1, pts.size() - 1)][0], 0, pts[mini(i + 1, pts.size() - 1)][2]) - Vector3(pts[maxi(i - 1, 0)][0], 0, pts[maxi(i - 1, 0)][2])
			x.rotation.y = atan2(a.x, a.z)
			var m := Formes.matiere(Color("ffd9a0") if cote[i] == 0 else Color("b9a8ff"), 0.35).duplicate()
			m.set_shader_parameter("vivant", 1.0)
			Formes.pose(x, t, m, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
			for j in 8:
				var b := TAU * j / 8.0
				Formes.pose(x, Formes.boule(0.13, 10), m, Vector3(cos(b), sin(b), 0) * (R - 0.02))
			mats.append(m); n.append(x)
			Reflet.calque(x, 2 << cote[i])
		monde.reflet.passe.connect(_repart)
		if fini(): for i in n.size(): _allume(i)
	func calque_fait() -> bool: return true   # (chaque rond a déjà son côté)
	func _allume(i: int) -> void:
		mats[i].set_shader_parameter("teinte", Color("ffe27a"))
		mats[i].set_shader_parameter("lueur", 1.0)
	func _eteins() -> void:
		k = 0
		for i in n.size():
			mats[i].set_shader_parameter("teinte", Color("ffd9a0") if cote[i] == 0 else Color("b9a8ff"))
			mats[i].set_shader_parameter("lueur", 0.35)
	func _repart(_c: int) -> void:            # il ressort de l'eau : le rond suivant l'attire
		if fini() or k == 0 or k >= n.size(): return
		var h: Heros = monde.heros
		if cote[k] != monde.reflet.ici: return
		var d := ou[k] - h.global_position
		d.y = 0
		if d.length() > 7.0: return
		h.vh = d.normalized() * clampf(d.length() / 0.39, 4.0, 10.0)
		h.cap = atan2(d.x, d.z)
	func _physics_process(dt: float) -> void:
		age += dt
		_dit = maxf(0.0, _dit - dt)
		for i in n.size():
			n[i].scale = Vector3.ONE * (1.0 + (0.06 * sin(age * 6.0) if i == k and not fini() else 0.0))
		if fini(): return
		var h: Heros = monde.heros
		if k > 0 and h.etat not in Reflet.EN_AIR:
			if k > 1 and _dit <= 0.0: Jeu.message.emit("%d ronds sur %d. Appuie sur « %s » juste avant de toucher l'eau !" % [k, n.size(), Jeu.touche("saut")], 3.0); _dit = 4.0
			Jeu.son("menu", 0.6, 0.6)
			_eteins()
			return
		if k >= n.size() or cote[k] != monde.reflet.ici or h.etat not in Reflet.EN_AIR: return
		var d := h.global_position + Vector3.UP * 0.75 - ou[k]
		var de_face := absf(d.dot(n[k].global_basis.z))
		if d.length() < R + 0.35 and de_face < 0.75:
			_allume(k)
			Jeu.son("rond", pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12][k] / 12.0))
			Formes.particules(monde.lieu, ou[k], Color("ffe27a"), 16, 5.0, 0.09)
			monde.reflet.haut = maxf(monde.reflet.haut, 2.4)
			k += 1
			if k == n.size():
				Jeu.faire("ronds_eau")
				Jeu.son("carillon", 1.1)

# ---------------------------------------------------------------- une cloche en haut de la tour ; quand les deux sonnent ensemble, il est midi
class Cloche extends StaticBody3D:
	const DUREE := 15.0
	var monde
	var o: Dictionary
	var dort := false:
		set(v): dort = v; collision_layer = 0 if v else 1
	var rayon := 1.1
	var cote := 0
	var m: Node3D
	var mat: ShaderMaterial
	var age := 0.0
	var _coup := 9.0
	var _tinte := 0.0
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("cloches_midi")
		cote = Reflet.num(o["cote"])
		var bronze := Formes.matiere(Color("e8b13c") if cote == 0 else Color("b9b6e8")); var bois := Formes.matiere(Color("84512f")); mat = Formes.matiere(Color("fff2c0"), 0.2).duplicate()
		for x in [bronze, bois, mat]: x.set_shader_parameter("vivant", 1.0)
		Formes.pose(self, Formes.cylindre(0.10, 0.10, 4.3, 14), bois, Vector3(0, 3.75, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		m = Formes.noeud(self, Vector3(0, 3.7, 0))
		Formes.pose(m, Formes.tour([Vector2(0.0, -0.26), Vector2(0.44, -0.5), Vector2(0.60, -1.30), Vector2(0.86, -1.92), Vector2(0.98, -1.92), Vector2(0.96, -1.80), Vector2(0.80, -1.55), Vector2(0.62, -1.10), Vector2(0.56, -0.52), Vector2(0.46, -0.18), Vector2(0.22, -0.02), Vector2(0.0, 0.0)], 32), bronze)
		Formes.pose(m, Formes.tour([Vector2(0.845, -1.62), Vector2(0.86, -1.56), Vector2(0.79, -1.48)], 32), mat)
		Formes.pose(m, Formes.boule(0.20, 16), mat, Vector3(0, -1.92, 0))
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.85; s.height = 1.7
		c.shape = s; c.position.y = 2.75
		add_child(c)
		collision_layer = 1; collision_mask = 0
	func frappe(_genre: String, _h) -> void:
		if dort or _coup < 0.5: return
		sonne()
	func sonne() -> void:
		_coup = 0.0
		_tinte = 0.0
		Jeu.son("cloche", 1.0 if cote == 0 else 0.8)
		Formes.particules(monde.lieu, m.global_position + Vector3.DOWN * 1.9, Color("ffe27a") if cote == 0 else Color("c9b8ff"), 22, 6.0)
		monde.reflet.cloche_sonne(cote)
	func reste() -> float: return monde.reflet.sonnent[cote]
	func _physics_process(dt: float) -> void:
		age += dt
		_coup += dt
		var r := reste()
		var a := 0.42 * exp(-_coup * 0.22) if r > 0.0 else 0.3 * exp(-_coup * 1.4)
		m.rotation.z = a * sin(_coup * 5.2)
		mat.set_shader_parameter("lueur", 1.0 if r > 3.0 or r > 0.0 and fmod(r, 0.4) > 0.2 else 0.15)
		var h: Heros = monde.heros                           # un plongeon, ou la tête : ça sonne aussi
		if not dort and _coup > 0.8 and not Jeu.fait("midi"):
			var d := h.global_position + Vector3.UP * 0.8 - (global_position + Vector3.UP * 2.7)
			if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < 1.3 and h.etat in [Heros.E.AIR, Heros.E.PLONGEON]: sonne()

# ---------------------------------------------------------------- Aube et Brune. Celle de l'autre monde suit Ocre sous ses pieds, comme un reflet
class Jumelle extends Objets.Pantin:
	var o: Dictionary
	var cote := 0
	var dort := false
	var maison := Vector3.ZERO
	var _v := Vector3.ZERO
	var _saute_ := 0.0
	func _init(w, d: Dictionary) -> void:
		super(w, d)
		o = d
		cote = 0 if qui == "aube" else 1
	func _ready() -> void:
		super()
		maison = Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		if Jeu.fait("midi"):                                 # après midi, elles habitent ensemble, d'un côté comme de l'autre
			maison += Vector3(0.75 if cote == 0 else -0.75, 0, 0.0)
			position = maison
		else: Reflet.calque(self, 2 << cote)
		add_to_group("jumelles")
		_vivant()
		corps.mine("sourire", 0.6)
	func chez_elle() -> bool: return Jeu.fait("midi") or monde.reflet.ici == cote
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		var la := chez_elle()
		var but := maison if la else h.global_position
		var e := but - global_position
		var y := e.y
		e.y = 0
		var loin := e.length()
		collision_layer = 1 if la and loin < 0.4 else 0
		if loin > 0.12:
			var vit := minf(loin / dt, 10.5 if la else (13.0 if loin > 1.2 else 60.0))
			global_position += e.normalized() * vit * dt
			if loin > 0.6 or not la: rotation.y = rotate_toward(rotation.y, atan2(e.x, e.z) if loin > 0.6 else h.cap, 12.0 * dt)
		if not la and loin <= 1.2: rotation.y = rotate_toward(rotation.y, h.cap, 14.0 * dt)
		global_position.y = move_toward(global_position.y, (_sol() if la or loin > 2.0 else maxf(0.0, global_position.y + y)), (30.0 if not la else 9.0) * dt)
		var plat := Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length()
		var pres: bool = la and loin < 0.4 and plat < 2.4 and absf(h.global_position.y - global_position.y) < 1.5
		_anime(dt, h, la, loin, pres)
		if pres and not monde.occupe and not monde.histoire.scene:
			monde.ui.invite(self)
			if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.reflet.parle(qui)
	func _sol() -> float:                                    # le terrain est le même des deux côtés ; l'eau porte
		var p := global_position
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.6, p.z), Vector3(p.x, -0.1, p.z), 1, [get_rid()]))
		return 0.0 if r.is_empty() else maxf(0.0, r.position.y)
	func _anime(dt: float, h: Heros, la: bool, loin: float, pres: bool) -> void:
		var court := la and loin > 0.6 or not la and (loin > 1.2 or h.is_on_floor() and h.v > 0.5)
		var vole := not la and loin < 2.0 and not h.is_on_floor()
		_marche = move_toward(_marche, 1.0 if court and not vole else 0.0, dt * 6.0)
		_saute_ = move_toward(_saute_, 1.0 if vole or _joie > 0.0 else 0.0, dt * 8.0)
		_joie = maxf(0.0, _joie - dt)
		_pas += dt * (13.0 if court else 8.0)
		var bras := corps.os
		var k := 1.0 - exp(-11.0 * dt)
		var w := sin(_pas) * 0.75 * _marche
		var bg := Vector3(-0.05 - w, 0, 0.18 + 0.04 * sin(age * 1.7)); var bd := Vector3(-0.05 + w, 0, -0.18 - 0.04 * sin(age * 1.7))
		var ag := Vector3(-0.35 - 0.6 * _marche, 0, 0); var ad := ag
		var te := Vector3(0.02 * sin(age * 1.3), 0.12 * sin(age * 0.8), 0.06 * sin(age * 1.5) * (1.0 if cote == 0 else -1.0))
		if _saute_ > 0.02:
			bg = bg.lerp(Vector3(-0.3, 0, 2.3), _saute_); bd = bd.lerp(Vector3(-0.3, 0, -2.3), _saute_)
		elif corps.parle > 0.0:
			te.x = 0.08 * sin(age * 7.0)
			bg = Vector3(-0.75 + 0.35 * sin(age * 5.0), 0, 0.25); ag.x = -1.1 + 0.3 * sin(age * 4.1)
		elif not la and loin < 1.2 and h.t_sol > 2.0 and fmod(age, 6.0) < 2.2:      # il ne bouge plus : elle lui fait signe, de l'autre côté
			bd = Vector3(0, 0, -2.6 + sin(age * 9.0) * 0.35); ad = Vector3.ZERO
		bras["brasG"].vers(bg, k); bras["brasD"].vers(bd, k); bras["avbrasG"].vers(ag, k); bras["avbrasD"].vers(ad, k); bras["tete"].vers(te, k)
		bras["torse"].vers(Vector3(0.12 * _marche, 0.05 * sin(age * 0.9), 0), k)
		for j in [["G", 1.0], ["D", -1.0]]:
			bras["cuisse" + j[0]].vers(Vector3(j[1] * w * 1.1, 0, 0), k)
			bras["tibia" + j[0]].vers(Vector3(maxf(0.0, -j[1] * w) * 1.3 + 0.7 * _saute_, 0, 0), k)
		corps.position.y = absf(sin(_pas)) * 0.05 * _marche + (0.30 * absf(sin(_joie * 6.4)) if la else 0.0)
		if la and loin < 0.4:
			var d := h.global_position - global_position
			var vise: float = atan2(d.x, d.z) if pres or tourne == null and corps.parle > 0.0 else (tourne if tourne != null else angle0)
			rotation.y = rotate_toward(rotation.y, vise, 4.0 * dt)
		corps.vit(dt)
