class_name ObjetsE
# Les buvards (chapitre 5) : ils ont soif. Les petits boivent dans les pots d'Ocre ; le Grand Buvard, sur la place haute de Sépia, boit tout ce qu'on peint.
# Dans son ventre, les couleurs se mélangent : il faut lui servir ce que montre sa bulle, puis, quand il est tout brun, le séparer au couteau.

const PAPIER := Color("fbf7f2")
const BRUN := Color("8a6242")
const TEINTES := {"jaune": Color("ffd23c"), "bleu": Color("4aa6ee"), "rouge": Color("f0553f"), "vert": Color("6cc655"), "violet": Color("a478e6"), "orange": Color("f9963c")}

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"buvard": return Buvard.new(monde)
		"tampon": return Tampon.new(monde, o)
	return null

# ce que donnent ces primaires-là, dans le même ventre
static func melange(l: Array) -> Color:
	if l.is_empty(): return PAPIER
	if l.size() == 1: return TEINTES[l[0]]
	if l.size() == 2: for m in Jeu.RECETTES: if Jeu.RECETTES[m].all(func(p): return l.has(p)): return TEINTES[m]
	return BRUN

# les gouttes d'une bulle : une forme de goutte, à plat, toujours tournée vers la caméra
static func forme_goutte(r: float) -> Mesh:
	var p := []
	for i in 13:
		var a := PI * i / 12.0
		p.append(Vector2(r * sin(a) * (1.0 - 0.5 * i / 12.0), -r * cos(a) + r * 0.85 * pow(i / 12.0, 3)))
	return Formes.tour(p, 16)

# ---------------------------------------------------------------- un petit buvard : il ne fait pas mal, il vide les pots
class Buvard extends CharacterBody3D:
	const GORGEE := 0.4                       # (une part du bocal)
	var monde
	var rayon := 0.6
	var corps: Node3D
	var peau: Corps
	var mode := "rode"                       # rode, va (vers de la peinture), plein, digere
	var t := randf() * 2.0
	var age := randf() * 5.0
	var cap := 0.0
	var vy := 0.0
	var depart := Vector3.ZERO
	var but := Vector3.ZERO
	var pris := {}                           # ce qu'il a bu dans les pots d'Ocre
	var bu := 0.0                            # ce qu'il a bu par terre
	var couleur := ""
	var _c := PAPIER
	var _large := 1.0
	var _tasse := 1.0
	var _regarde := 0.0
	var _gorge := 0.0
	var detour: Detour
	func _init(w) -> void: monde = w; detour = Detour.new(self, w, 0.45)
	func _ready() -> void:
		for g in ["frappable", "ennemis", "buvards"]: add_to_group(g)
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.35
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.40
		c.shape = s
		c.position.y = 0.41
		add_child(c)
		depart = global_position
		cap = randf() * TAU
		corps = Formes.noeud(self)
		peau = Corps.new("buvard", true)
		corps.add_child(peau)
		peau.teint(PAPIER)
	func _va(m: String) -> void:
		mode = m
		t = 0.0
	func _vide(av: Vector3) -> bool: return monde.heros._rayon(global_position + av + Vector3.UP * 0.5, global_position + av + Vector3.DOWN * 1.2).is_empty() or monde.eau_a(global_position + av) > global_position.y + 0.1
	func _flaire() -> bool:                    # de la peinture par terre, pas loin : c'est encore mieux qu'un pot
		for r in [0.0, 1.3, 2.6, 3.9]:
			var n := 1 if r == 0.0 else 10
			for i in n:
				var p: Vector3 = global_position + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * r
				if monde.trace.ici(p) in TEINTES: but = p; return true
		return false
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt
		age += dt
		_regarde -= dt
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		var av := Vector3(sin(cap), 0, cos(cap))
		var vit := 0.0
		var hum := 0.0
		match mode:
			"rode":
				var vu := libre and plat.length() < 8.0 and absf(d.y) < 1.4 and h.is_on_floor() and Vector2(depart.x - global_position.x, depart.z - global_position.z).length() < 7.0
				if _regarde <= 0.0:
					_regarde = 0.4
					if _flaire(): _va("va")
				vit = 2.7 if vu else 1.0
				hum = -0.5 if vu else 0.0
				if vu: cap = rotate_toward(cap, atan2(plat.x, plat.z), 3.4 * dt)
				elif t > 2.4:
					t = 0.0
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 4.0 else randf() * TAU
			"va":                                    # il a senti de la peinture : il y court
				var q := but - global_position
				cap = rotate_toward(cap, atan2(q.x, q.z), 7.0 * dt)
				vit = 2.9 if Vector2(q.x, q.z).length() > 0.3 else 0.0
				hum = -0.4
				var ici_: String = monde.trace.ici(global_position)
				if ici_ in TEINTES:
					_gorge -= dt
					if _gorge <= 0.0:
						_gorge = 0.24
						couleur = ici_
						bu += 0.26
						monde.trace.effacer(global_position, 0.6)
						Jeu.son("goutte", 0.6 + bu * 0.5, 0.35)
				if bu >= 1.0: _plein()
				elif _regarde <= 0.0:
					_regarde = 0.3
					if not _flaire() or t > 9.0: _va("rode")
			"plein":                                 # lourd, content, et il a compris qu'on lui en voulait
				hum = -0.7
				vit = 2.0 if libre and plat.length() < 7.0 else 0.5
				if plat.length() < 7.0: cap = rotate_toward(cap, atan2(-plat.x, -plat.z), 3.0 * dt)
				elif t > 14.0: _va("digere")
			"digere":
				if t > 1.6: _sec()
		if vit > 0.0 and _vide(av * 0.75): vit = 0.0; cap += 3.2 * dt
		vy = maxf(vy - 26.0 * dt, -25.0)
		velocity = detour.pas(dt, av * vit * (Jeu.allure() if mode != "plein" else 1.0) + Vector3(0, vy, 0))
		move_and_slide()
		if is_on_floor(): vy = maxf(vy, -1.0) if vy < 0 else vy
		if is_on_wall() and mode != "va": cap += 2.6 * dt
		# il trottine en se dandinant ; plein, il est tout rond
		var gros := 1.0 if mode == "plein" else 0.45 * minf(1.0, bu)
		if mode == "digere": gros = 1.0 - t / 1.6
		_large = lerpf(_large, 1.0 + 0.34 * gros, 1.0 - exp(-7.0 * dt))
		_tasse = lerpf(_tasse, 1.0, 1.0 - exp(-9.0 * dt))
		var pas := sin(age * (7.0 + 2.2 * vit)) * float(vit > 0.1)
		rotation.y = cap
		corps.position.y = 0.05 * absf(pas)
		corps.rotation.z = 0.10 * pas
		corps.scale = Vector3(_large / sqrt(_tasse), (1.0 + 0.10 * gros) * _tasse, (1.0 + 0.9 * (_large - 1.0) * 3.0) / sqrt(_tasse))
		_c = _c.lerp(TEINTES[couleur] if gros > 0.3 and couleur != "" else PAPIER, 1.0 - exp(-6.0 * dt))
		peau.teint(_c)
		peau.vit(dt)
		peau.mine("humeur", hum)
		peau.mine("sourire", 1.0 if mode == "plein" else 0.4)
		peau.os["piedG"].rotation = Vector3(-0.7 * pas, 0, 0)
		peau.os["piedD"].rotation = Vector3(0.7 * pas, 0, 0)
		var bras := 0.9 if mode == "va" or mode == "rode" and vit > 2.0 else 0.0          # (les bras tendus vers la couleur)
		peau.os["brasG"].vers(Vector3(-bras, 0.5 * bras, 0.25 * pas), 1.0 - exp(-8.0 * dt))
		peau.os["brasD"].vers(Vector3(-bras, -0.5 * bras, 0.25 * pas), 1.0 - exp(-8.0 * dt))
		peau.os["coin"].rotation = Vector3(0.10 * sin(age * 6.0), 0, 0)
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.4: eclate(false); return
		# la rencontre
		if libre and plat.length() < 0.95 and d.y < 1.5 and d.y > -1.2 and h.etat not in [Heros.E.CORNICHE]:
			if h.vy < -0.5 and d.y > 0.45 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
				h._va(Heros.E.AIR)
				h.rebond()
				eclate(true)
			elif mode in ["rode", "va"] and h.invincible <= 0.0: _boit(h)
	func _boit(h: Heros) -> void:                # une gorgée, dans le pot le plus plein
		var p := ""
		for k in Jeu.POTS: if float(Jeu.partie["pots"][k]) >= 1.5 and (p == "" or float(Jeu.partie["pots"][k]) > float(Jeu.partie["pots"][p])): p = k
		h.invincible = 1.2
		if p == "":
			Jeu.son("souffle", 1.5, 0.4)
			cap += PI
			return
		var n := minf(float(Jeu.partie["pots"][p]), (GORGEE + (0.2 if Jeu.niveau() == 2 else 0.0)) * Jeu.pot_plein())
		if not (Jeu.triche["peinture"] or GrandPortrait.sans_fin()): Jeu.partie["pots"][p] = float(Jeu.partie["pots"][p]) - n
		pris[p] = n
		couleur = p
		Jeu.compte_change.emit()
		Formes.particules(monde.lieu, h.global_position + Vector3.UP * 0.8, TEINTES[p], 14, 4.0, 0.12)
		_plein()
		if not Jeu.fait("vu_buvard"):
			Jeu.faire("vu_buvard")
			Jeu.message.emit("Un buvard ! Il boit dans tes bocaux. Éclate-le, et tu récupères tout.", 4.5)
	func _plein() -> void:
		Jeu.son("gorgee", randf_range(1.15, 1.3))
		_tasse = 0.7
		_va("plein")
	func _sec() -> void:
		pris = {}; bu = 0.0; couleur = ""
		_va("rode")
	func frappe(_genre: String, _h) -> void: eclate(true)
	func eclate(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", randf_range(1.0, 1.15))
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, PAPIER, 14, 5.0, 0.14)
		if couleur != "" and (mode == "plein" or bu > 0.3):      # tout ressort : dans les pots, et par terre
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, TEINTES[couleur], 24, 7.0, 0.16)
			monde.trace.poser(global_position, couleur, 1.3)
		if gagne:
			for p in pris: Jeu.verser(p, pris[p] * 1.25)
			Jeu.compte_change.emit()
			Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 3, couleur if couleur != "" else "primaire")
		queue_free()

# ---------------------------------------------------------------- la bulle : ce qu'il veut boire
class Bulle extends Node3D:
	var gouttes := {}                        # primaire -> {n, mat}
	var _k := 0.0
	var ouverte := false
	func _ready() -> void:
		var blanc := StandardMaterial3D.new()
		blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blanc.albedo_color = Color("fffdf8")
		var bord := blanc.duplicate()
		bord.albedo_color = Color("5a4a5e")
		for x in [[bord, 0.055, -0.10], [blanc, 0.0, 0.0]]:             # le trait, puis le nuage devant
			for q in [Vector3(0, 0, 0.62), Vector3(-0.62, -0.05, 0.46), Vector3(0.62, -0.05, 0.46), Vector3(-0.32, 0.26, 0.42), Vector3(0.32, 0.26, 0.42), Vector3(0, -0.24, 0.44), Vector3(-0.10, -0.92, 0.13), Vector3(-0.02, -1.22, 0.08)]:
				var m := Formes.pose(self, Formes.boule(1.0, 20), x[0], Vector3(q.x, q.y, x[2]), Vector3(q.z + x[1], q.z * 0.86 + x[1], 0.04))
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scale = Vector3.ONE * 0.01
	func montre(l: Array) -> void:
		for p in gouttes: gouttes[p]["n"].queue_free()
		gouttes = {}
		for i in l.size():
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = TEINTES[l[i]]
			var trait_ := StandardMaterial3D.new()
			trait_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			trait_.albedo_color = Color("5a4a5e")
			var n := Formes.noeud(self, Vector3((i - (l.size() - 1) * 0.5) * 0.52, -0.02, 0.10))
			for c in [[trait_, 0.235, 0.0], [mat, 0.195, 0.05]]:
				var m := Formes.pose(n, ObjetsE.forme_goutte(1.0), c[0], Vector3(0, 0, c[2]), Vector3(c[1], c[1], 0.02))
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var coche := Formes.noeud(n, Vector3(0.02, -0.03, 0.12))      # bue : elle est cochée
			for q in [[Vector3(-0.075, -0.02, 0), 0.14, 0.8], [Vector3(0.045, 0.02, 0), 0.26, -0.75]]:
				Formes.pose(coche, Formes.boite(Vector3(0.05, q[1], 0.02)), trait_, q[0], Vector3.ONE, Vector3(0, 0, q[2])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			coche.visible = false
			gouttes[l[i]] = {"n": n, "coche": coche, "fait": false}
	func coche(p: String, oui: bool) -> void:
		if not gouttes.has(p) or gouttes[p]["fait"] == oui: return
		gouttes[p]["fait"] = oui
		gouttes[p]["coche"].visible = oui
		if oui and not Jeu.vite:
			var n: Node3D = gouttes[p]["n"]
			create_tween().tween_property(n, "scale", Vector3.ONE, 0.4).from(Vector3.ONE * 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _process(dt: float) -> void:
		_k = lerpf(_k, 1.0 if ouverte else 0.0, 1.0 - exp(-10.0 * dt))
		visible = _k > 0.03
		var cam := get_viewport().get_camera_3d()
		if cam: global_basis = cam.global_basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(0.01, _k))

# ---------------------------------------------------------------- le Grand Buvard
class Tampon extends CharacterBody3D:
	const E := 1.8                           # sa taille
	const R := 1.09                          # le rayon de sa bascule (dans son modèle)
	const ARENE := 8.4                       # il ne quitte pas la place
	const BESOIN := 8                        # combien de gorgées pour chaque couleur
	const CHEZ_LUI := Vector3(3.7, 0, 4.6)   # où il s'installe ensuite, vu du milieu de la place
	var monde
	var o: Dictionary
	var rayon := 1.6
	var corps: Node3D
	var roul: Node3D
	var peau: Corps
	var bulle: Bulle
	var siege: StaticBody3D
	var mode := "dort"                       # dort, parle, cherche, vise, roule, souffle, beurk, plein, brun, touche, ami
	var t := 0.0
	var age := 0.0
	var coups := 0
	var veut: Array = []                     # les primaires de sa bulle
	var bu := {}                             # ce qu'il a déjà bu
	var faux := 0
	var depart := Vector3.ZERO
	var cap := 0.0
	var vy := 0.0
	var dir := Vector3.ZERO                  # la charge
	var sens := 1.0
	var loin := 0.0
	var chaine := 0
	var _fait := 0.0
	var _gorge := 0.0
	var _touche_ := false
	var _angle := 0.0
	var _c := PAPIER
	var _enfle := 0.0
	var _tasse := 1.0
	var _parti := 0.0
	var _sert := 0.0
	var _anneau: MeshInstance3D
	var _rappel := 0.0
	var montre := false                      # dans la scène : Plume parle de sa bulle
	var ventre := 0.0                        # dans la scène : il se penche, on voit l'écriture
	var _vu_haut := false
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _exit_tree() -> void:
		_camera(false)
		if is_instance_valid(monde) and is_instance_valid(monde.trace): monde.trace.sans_juste = false
	func _camera(haut: bool) -> void:            # pendant le combat, la caméra monte : on voit toute la place, et ce qu'on y a peint
		if haut == _vu_haut or monde == null or monde.cam == null: return
		_vu_haut = haut
		var c = monde.cam
		c.dessus = depart if haut else null
		c.recul_dessus = 16.5 if haut else 14.6
		c.suivi_dessus = 0.45 if haut else 0.24
		c.pente_dessus = -0.72 if haut else -0.88
	func _ready() -> void:
		add_to_group("tampon")
		add_to_group("frappable")
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.4
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 1.3
		c.shape = s
		c.position.y = 1.35
		add_child(c)
		depart = global_position
		cap = rotation.y
		rotation = Vector3.ZERO
		corps = Formes.noeud(self)
		roul = Formes.noeud(corps, Vector3(0, R, 0))
		peau = Corps.new("tampon", true)
		roul.add_child(peau)
		peau.position.y = -1.0
		peau.teint(PAPIER)
		bulle = Bulle.new()
		bulle.top_level = true
		add_child(bulle)
		var blanc := StandardMaterial3D.new()
		blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		blanc.albedo_color = Color(0.62, 0.42, 0.28, 0.75)
		var an := TorusMesh.new()
		an.inner_radius = 0.93; an.outer_radius = 1.0; an.rings = 48; an.ring_segments = 6
		_anneau = Formes.pose(self, an, blanc, Vector3(0, 0.12, 0))
		_anneau.top_level = true
		_anneau.visible = false
		coups = clampi(int(Jeu.partie["etapes"].get("tampon_coups", 0)), 0, 2)
		if Jeu.fait("tampon"): _ami(true)
	func coeur() -> Vector3: return global_position + Vector3.UP * 1.3
	func sommet() -> float: return (1.62 * E if mode != "ami" else 1.62 * 1.12)
	func en_cours() -> bool: return mode not in ["dort", "parle", "ami"]
	func attend_le_couteau() -> bool: return mode == "brun"
	func _va(m: String) -> void:
		mode = m
		t = 0.0
	func commence() -> void:
		montre = false
		bu = {}; faux = 0
		_commande()
		chaine = 0
		_va("cherche")
		Jeu.message.emit(["Peins ce qu'il demande, et fais-le rouler dessus !", "Deux couleurs, cette fois. Dans son ventre, tout se mélange.", "Il veut tout. Les trois !"][coups], 4.5)
	func _commande() -> void:                    # une primaire, puis deux, puis les trois
		var l: Array = Jeu.POTS.duplicate()
		l.shuffle()
		veut = l.slice(0, coups + 1)
		veut.sort_custom(func(a, b): return Jeu.POTS.find(a) < Jeu.POTS.find(b))
		bulle.montre(veut)
	func _ami(vite := false) -> void:
		_va("ami")
		remove_from_group("frappable")
		bulle.ouverte = false
		bu = {}
		if vite:
			global_position = _chez_lui()
			cap = -0.75
			_siege()
	func _chez_lui() -> Vector3:
		var p := depart + CHEZ_LUI
		var r: Dictionary = monde.heros._rayon(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0) if monde.heros and monde.heros.is_inside_tree() else {}
		return r["position"] if not r.is_empty() else p
	func _siege() -> void:                       # un banc à bascule : on s'assoit dessus
		if siege: return
		siege = StaticBody3D.new()
		for q in [[Vector3(2.0, 0.16, 0.80), 1.13], [Vector3(1.5, 0.95, 0.66), 0.55]]:
			var c := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = q[0] * 1.12
			c.shape = b
			c.position.y = q[1] * 1.12
			siege.add_child(c)
		siege.set_meta("matiere", "bois")
		siege.rotation.y = cap
		add_child(siege)
		for i in 2:
			var b := Petit.new()
			b.monde = monde; b.i = i; b.maitre = self
			add_child(b)
	func s_installe() -> void:                   # (la fin du combat : il va s'asseoir dans son coin)
		global_position = _chez_lui()
		cap = -0.75
		reset_physics_interpolation()
		_siege()

	# --- ce qu'il boit
	func _boit() -> void:
		var vu := {}
		var cote := Vector3(sin(cap), 0, cos(cap)) * 0.55
		for q in [Vector3.ZERO, cote, -cote]:
			var k: String = monde.trace.ici(global_position + q)
			if k in TEINTES: for p in (Jeu.RECETTES[k] if Jeu.RECETTES.has(k) else [k]): vu[p] = true
		if monde.trace.ici(global_position) != "" or not vu.is_empty(): monde.trace.effacer(global_position, 1.25, true)
		if vu.is_empty(): return
		Jeu.son("goutte", 0.5 + 0.06 * _total(), 0.6)
		for p in vu:
			if not veut.has(p): faux += 1; continue
			var avant := int(bu.get(p, 0))
			bu[p] = avant + 1
			if avant + 1 == BESOIN: bulle.coche(p, true); Jeu.son("vermillon", 0.9 + 0.12 * bu.size())
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, ObjetsE.melange(vu.keys()), 6, 3.0, 0.12)
	func _total() -> int: return bu.values().reduce(func(a, b): return a + mini(b, BESOIN), 0)
	func _rassasie() -> bool: return veut.all(func(p): return int(bu.get(p, 0)) >= BESOIN)
	func _vide() -> void:
		bu = {}; faux = 0
		for p in veut: bulle.coche(p, false)

	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 90.0: return
		t += dt
		age += dt
		peau.vit(dt)
		var scene: bool = monde.parle()
		var vh := Vector3.ZERO
		var angle := 0.05 * sin(age * 1.7)
		var hum := 0.0
		var sourire := 0.3
		var enfle := 0.0
		var a := Jeu.allure()
		if en_cours() and not scene:                       # Ocre s'est sauvé, ou il est tombé : il se rendort, et il se souvient de ce qu'il a déjà reçu
			_parti = _parti + dt if (h.global_position - depart).length() > 15.5 or h.global_position.y < depart.y - 5.0 else 0.0
			if _parti > 1.5:
				_parti = 0.0
				_vide(); bulle.ouverte = false
				global_position = depart
				_va("dort")
				Jeu.message.emit("Le Grand Buvard se rendort. Il a encore soif...", 3.0)
				Jeu.musique(monde.air())
			_sert -= dt
			if _sert <= 0.0 and mode in ["cherche", "vise", "roule"]: _ressert()
		match mode:
			"dort":
				angle = 0.16 * sin(age * 1.1)
				hum = -0.2
				if not scene and h.etat == Heros.E.SOL and absf(d.y) < 2.0:
					if Jeu.fait("horloge") and not Jeu.fait("tampon_vu"):       # (une ancienne partie : on ne le réveille que si on veut)
						if plat.length() < 3.6:
							monde.ui.invite(self, "réveiller")
							if h.controle and Input.is_action_just_pressed("parler"): _reveille()
					elif plat.length() < 7.2 or (h.global_position - depart).length() < 7.6: _reveille()
			"parle":
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.5 * dt)
			"cherche":                                   # il se tourne vers Ocre, et il se balance
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
				angle = 0.24 * sin(age * 5.0)
				hum = -0.4
				vh = plat.limit_length(1.0) * 1.1 if plat.length() > 3.0 else Vector3.ZERO
				if t > (1.7 - 0.25 * coups) / a: _vise()
			"vise":                                      # il se penche en arrière : c'est le signal
				var pret := (0.75 if chaine == 0 else 0.45) / a
				angle = sens * 0.62 * smoothstep(0.0, pret * 0.7, t)
				hum = 0.7
				cap = rotate_toward(cap, _cap_de_charge(), 9.0 * dt)
				if t > pret:
					_touche_ = false
					_fait = 0.0
					_va("roule")
					Jeu.son("saut", 0.45)
			"roule":
				var v: float = [8.2, 9.4, 10.4][coups] * a
				vh = dir * v
				_fait += v * dt
				angle = -sens * 0.62 * sin(_fait * 1.35 - 0.9)
				hum = 0.7
				if int(_fait / 1.6) != int((_fait - v * dt) / 1.6): Jeu.son("pilon", 1.25, 0.5); monde.cam.secoue(0.10); Formes.particules(monde.lieu, global_position, Color("fffdf6"), 5, 3.0, 0.13)
				if not _touche_ and absf(plat.dot(dir)) < 1.7 and absf(plat.cross(dir).y) < 1.25 and d.y < 1.9 and d.y > -1.0: _touche_ = h.blesser(global_position - dir * 0.5, 2)
				var apres := global_position + dir * 0.6 - depart
				apres.y = 0
				var mur := is_on_wall() and get_wall_normal().dot(dir) < -0.5 and _fait > 0.6
				if mur: Jeu.son("coince", 0.8); monde.cam.secoue(0.25)
				if _fait >= loin or mur or apres.length() > ARENE and apres.dot(dir) > 0.0: _va("souffle")
			"souffle":
				angle = 0.4 * exp(-3.0 * t) * sin(t * 9.0)
				if _rassasie(): _plein()
				elif faux >= BESOIN: _va("beurk"); Jeu.son("beurk")
				elif chaine < coups and t > 0.35 / a:
					chaine += 1
					_vise()
				elif t > 0.9 / a:
					chaine = 0
					_va("cherche")
			"beurk":                                     # ce n'est pas ce qu'il voulait : il recrache, en rond
				hum = 1.0
				sourire = -1.0
				enfle = 0.5 * float(t < 0.7)
				angle = 0.10 * sin(t * 40.0) * float(t < 0.7)
				if t > 0.7 and t - dt <= 0.7:
					Jeu.son("splotch", 0.55)
					monde.cam.secoue(0.3)
					_tasse = 0.6
					_vide()
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, BRUN, 40, 11.0, 0.2)
					Jeu.message.emit("Beurk ! Ce n'est pas la couleur de sa bulle.", 2.6)
				if t > 0.7 and t < 1.5:
					var r := 1.5 + (t - 0.7) * 9.0
					_anneau.visible = true
					_anneau.global_transform = Transform3D(Basis.from_scale(Vector3(r, 0.9, r)), global_position + Vector3.UP * 0.12)
					if absf(plat.length() - r) < 0.45 and h.is_on_floor() and absf(d.y) < 0.7: h.blesser(global_position)
				else: _anneau.visible = false
				if t > 2.0: chaine = 0; _va("cherche")
			"plein":                                     # il hoquette : c'est le moment
				enfle = 1.0
				sourire = 1.0
				angle = 0.13 * sin(age * 3.0)
				if fmod(t, 1.15) < dt: _tasse = 0.82; Jeu.son("hoquet", randf_range(0.95, 1.1))
				if t > 6.5 * Jeu.large(): _digere("Il a tout digéré. Il a encore soif !")
			"brun":                                      # les trois couleurs, dans le même ventre : il n'y a que le couteau
				enfle = 1.25
				sourire = -0.6
				hum = -0.8
				angle = 0.16 * sin(age * 2.3)
				if fmod(t, 0.95) < dt: _tasse = 0.80; Jeu.son("hoquet", randf_range(0.7, 0.8))
				_rappel -= dt
				if _rappel <= 0.0: _rappel = 5.0; Jeu.message.emit("Il est tout brun ! %s, tout près de lui : le couteau sépare les couleurs." % Jeu.touche("gratter"), 4.5)
				if t > 11.0 * Jeu.large(): _digere("Il a digéré une couleur. Sers-la-lui encore !", 1)
			"touche":
				enfle = 0.0
				hum = -1.0
				angle = 0.9 * exp(-2.0 * t) * sin(t * 8.0)
				if t > 1.7 and coups < 3: _commande(); chaine = 0; _va("cherche"); Jeu.message.emit(["", "Deux couleurs, cette fois. Dans son ventre, tout se mélange.", "Il veut tout. Les trois !"][coups], 4.0)
			"ami":
				sourire = 1.0
				angle = 0.05 * sin(age * 1.2)
				if siege:
					var assis := h.is_on_floor() and plat.length() < 1.4 and d.y > 0.9
					angle = (0.05 + 0.05 * float(assis)) * sin(age * 1.6) + ventre
					if plat.length() < 3.0 and absf(d.y) < 2.0 and not scene:
						monde.ui.invite(self)
						if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.parler("tampon")
		if mode == "roule" and not scene:                  # il ne boit qu'en roulant
			_gorge += vh.length() * dt
			if _gorge > 0.45: _gorge = 0.0; _boit()
		bulle.ouverte = montre or (mode in ["cherche", "vise", "roule", "souffle", "beurk"] and not scene)
		_camera(en_cours() and mode != "touche" and not scene)
		monde.trace.sans_juste = en_cours()                      # (ici, on lui sert des couleurs : elles ne s'effacent pas l'une l'autre)
		vy = maxf(vy - 26.0 * dt, -25.0)
		if is_on_floor() and vy < 0.0: vy = -1.0
		if mode != "ami" or siege == null:
			velocity = vh + Vector3(0, vy, 0)
			move_and_slide()
		if global_position.y < monde.fond or global_position.y < depart.y - 6.0: global_position = depart
		# le corps
		_angle = lerpf(_angle, angle, 1.0 - exp(-14.0 * dt))
		_enfle = lerpf(_enfle, enfle, 1.0 - exp(-5.0 * dt))
		_tasse = lerpf(_tasse, 1.0, 1.0 - exp(-7.0 * dt))
		var e := E if mode != "ami" else 1.12
		corps.rotation.y = cap
		corps.scale = corps.scale.lerp(Vector3(e * (1.0 + 0.10 * _enfle) / sqrt(_tasse), e * (1.0 + 0.06 * _enfle) * _tasse, e * (1.0 + 0.42 * _enfle) / sqrt(_tasse)), 1.0 - exp(-14.0 * dt))
		roul.rotation.z = _angle
		_c = _c.lerp(_couleur(), 1.0 - exp(-4.0 * dt))
		peau.teint(_c)
		peau.mine("humeur", hum)
		peau.mine("sourire", sourire)
		peau.mine("bouche", 0.8 if mode in ["plein", "brun"] and fmod(t, 1.05) < 0.25 else 0.0)
		if mode == "dort": peau.mine("ouvert", 0.0)
		var q := clampf(plat.dot(Vector3(cos(cap), 0, -sin(cap))) / 6.0, -1.0, 1.0)
		peau.mine("regard", Vector2(q, clampf(d.y / 5.0 - 0.1, -0.6, 0.6)))
		for c in [["G", 1.0], ["D", -1.0]]:
			var s: float = c[1]
			var leve := {"vise": 1.2, "roule": 1.5, "beurk": -0.4, "plein": 0.4, "brun": -0.5, "touche": 1.4}.get(mode, 0.15 * sin(age * 1.7 + s)) as float
			peau.os["bras" + c[0]].vers(Vector3(-0.3 * absf(leve), 0, s * leve), 1.0 - exp(-10.0 * dt))
			peau.os["coin" + c[0]].vers(Vector3(0, 0, s * (0.12 * sin(age * 3.1 + s) - 0.35 * _angle * s)), 1.0 - exp(-9.0 * dt))
		peau.os["bouton"].vers(Vector3(0, 0, -0.35 * _angle + (0.10 * sin(age * 12.0) if mode == "plein" else 0.0)), 1.0 - exp(-9.0 * dt))
		bulle.global_position = global_position + Vector3.UP * (sommet() + 1.25)
		# lui sauter dessus : rien, sauf quand il est plein
		if en_cours() and mode != "roule" and mode != "touche" and not scene and plat.length() < 1.9 and d.y > 1.5 and d.y < sommet() + 0.7 and h.vy < -0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
			h._va(Heros.E.AIR)
			h.rebond()
			h.vh = plat.normalized() * 6.0 if plat.length() > 0.2 else h.avant() * 6.0
			frappe("tete", h)

	func _couleur() -> Color:                    # son papier prend la couleur de ce qu'il a dans le ventre
		if mode == "ami" or mode == "touche": return PAPIER
		var l: Array = bu.keys().filter(func(p): return bu[p] > 0)
		if l.is_empty(): return PAPIER if faux == 0 else PAPIER.lerp(BRUN, 0.25)
		return PAPIER.lerp(ObjetsE.melange(l), clampf(0.25 + 0.75 * _total() / float(BESOIN * l.size()), 0.0, 1.0))
	func _reveille() -> void:
		_va("parle")
		monde.histoire.tampon_defi(self)
	func _vise() -> void:
		var h: Heros = monde.heros
		var but := h.global_position + h.vh * 0.18
		dir = but - global_position
		dir.y = 0
		loin = clampf(dir.length() + 2.6, 6.0, 12.0)
		dir = dir.normalized() if dir.length() > 0.3 else Vector3(sin(cap), 0, cos(cap))
		# il charge de côté : on choisit le flanc qui le fait le moins tourner
		var c1 := atan2(-dir.z, dir.x)
		sens = 1.0 if absf(angle_difference(cap, c1)) < PI / 2 else -1.0
		_va("vise")
		Jeu.son("grince", 0.9 if chaine == 0 else 1.15, 0.8)
	func _cap_de_charge() -> float: return atan2(-dir.z, dir.x) if sens > 0.0 else atan2(dir.z, -dir.x)
	func _ressert() -> void:                     # on ne manque jamais de la couleur qu'il demande
		_sert = 3.0
		for p in veut:
			if int(bu.get(p, 0)) >= BESOIN or float(Jeu.partie["pots"][p]) > 0.4 * Jeu.pot_plein() or Jeu.triche["peinture"]: continue
			if get_tree().get_nodes_in_group("gouttes_servies").size() > 9: return
			var n: int = monde.lieu.get_child_count()
			var b := randf() * TAU
			Objets.jeter_gouttes(monde, depart + Vector3(cos(b) * 5.0, 1.0, sin(b) * 5.0), 3, p)
			for i in range(n, monde.lieu.get_child_count()): monde.lieu.get_child(i).add_to_group("gouttes_servies")
	func _plein() -> void:
		_tasse = 0.75
		Jeu.son("gorgee", 0.8)
		if veut.size() == 3: _rappel = 0.0; _va("brun")
		else:
			_va("plein")
			Jeu.message.emit("Il est plein ! Tape, ou saute-lui dessus !", 2.6)
	func _digere(mot: String, combien := 9) -> void:
		var l: Array = bu.keys()
		l.shuffle()
		for p in l.slice(0, combien): bu.erase(p); bulle.coche(p, false)
		faux = 0; chaine = 0
		Jeu.son("hoquet", 0.6)
		Jeu.message.emit(mot, 2.8)
		_va("cherche")
	func frappe(_genre: String, h) -> void:
		if t < 0.15 or monde.histoire.scene: return
		match mode:
			"plein": _touche(h)
			"brun":
				_tasse = 0.85
				Jeu.son("boing", 0.7, 0.6)
				_rappel = minf(_rappel, 0.3)
				t = maxf(0.2, t - 0.5)
			"cherche", "souffle":
				if _rappel < age:
					_rappel = age + 3.0
					Jeu.son("toc", 0.8)
					Jeu.message.emit("Il ne sent rien : il a trop soif. Regarde sa bulle.", 2.4)
	func _touche(h) -> void:
		coups += 1
		Jeu.partie["etapes"]["tampon_coups"] = coups
		Jeu.sauver()
		h.vh = Vector3.ZERO
		_crache(bu.keys())
		_va("touche")
	func _crache(l: Array) -> void:              # tout ressort d'un coup, et la place redevient blanche
		Jeu.son("splotch", 0.6)
		monde.cam.secoue(0.4)
		_tasse = 0.5
		monde.trace.effacer(Vector3(depart.x, global_position.y, depart.z), ARENE + 1.5, true)
		for p in l:
			Formes.particules(monde.lieu, global_position + Vector3.UP * 1.6, TEINTES[p], 26, 9.0, 0.22)
			Objets.jeter_gouttes(monde, global_position + Vector3.UP * 2.4, 3, p)
		_vide()
	func separe() -> bool:                       # un coup de couteau : trois jets, jaune, bleu, rouge
		if mode != "brun" or monde.histoire.scene: return false
		var h: Heros = monde.heros
		if Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length() > 4.2:
			Jeu.message.emit("Plus près ! Le couteau doit le toucher.", 2.0)
			return true
		h.modele.gratte()
		Jeu.son("gratte", 1.0, 0.9)
		_crache(Jeu.POTS)
		for i in 3:
			var a := cap + TAU * i / 3.0
			for k in range(1, 6): monde.trace.poser(global_position + Vector3(sin(a), 0, cos(a)) * (0.8 + 0.95 * k), Jeu.POTS[i], 0.95 - 0.08 * k)
		coups = 3
		_va("touche")
		Jeu.faire("tampon")
		Jeu.partie["etapes"].erase("tampon_coups")
		remove_from_group("frappable")
		monde.histoire.tampon_battu(self)
		return true

# ---------------------------------------------------------------- deux petits buvards qui ont retrouvé leur tampon : ils trottent autour de lui, et se cachent derrière quand Ocre court
class Petit extends Node3D:
	var monde
	var maitre: Node3D
	var i := 0
	var peau: Corps
	var age := 0.0
	var a := 0.0
	func _ready() -> void:
		peau = Corps.new("buvard", true)
		peau.scale = Vector3.ONE * (0.62 - 0.10 * i)
		add_child(peau)
		peau.teint(PAPIER.lerp(TEINTES[["jaune", "bleu"][i]], 0.45))
		a = -0.6 + 1.5 * i
		top_level = true
	func _physics_process(dt: float) -> void:
		var d: Vector3 = monde.heros.global_position - maitre.global_position
		if d.length() > 45.0: return
		age += dt
		var but := sin(age * (0.23 + 0.06 * i) + 2.2 * i) * 0.9 + 0.35 + 1.2 * i      # (du côté de la place)
		var v := clampf(angle_difference(a, but) * 1.4, -0.9, 0.9)
		a += v * dt
		var r := 2.5 + 0.35 * i
		var pas := sin(age * 13.0) * float(absf(v) > 0.12)
		global_position = maitre.global_position + Vector3(sin(-a) * r, 0.06 * absf(pas), cos(a) * r)
		var regarde := d.length() < 5.0 and absf(v) < 0.4
		var cap := atan2(d.x - sin(-a) * r, d.z - cos(a) * r) if regarde else (-a - signf(v) * PI / 2)
		rotation.y = rotate_toward(rotation.y, cap, 5.0 * dt)
		peau.rotation.z = 0.12 * pas
		peau.vit(dt)
		peau.mine("sourire", 1.0)
		peau.os["piedG"].rotation = Vector3(-0.7 * pas, 0, 0)
		peau.os["piedD"].rotation = Vector3(0.7 * pas, 0, 0)
		peau.os["brasG"].vers(Vector3(0, 0, 1.6 * float(regarde) * absf(sin(age * 7.0))), 0.2)
