class_name Betes
# Les cinq derniers venus (docs/lot4.md, § 4.4). Aucun ne se règle en tapant plus fort : chacun a son idée fixe, et c'est elle qui le calme.
#   le Pot de colle (la Fête)        il nous adore. On ne le bat pas : on lui trouve quelqu'un d'autre
#   le Faufil (les Coulisses)        une ombre énorme, qu'on ne peut pas toucher. En pleine lumière, c'est une toute petite bête
#   l'Agrafeuse (le Livre animé)     cinq agrafes, puis plus rien. Celles qui se plantent dans un mur font une échelle
#   le Rouleau adhésif (Sépia)       on le fait tourner autour d'un poteau jusqu'à ce qu'il soit tout déroulé
#   le Caméléon de carton (le Rêve)  il prend la couleur du sol. Deux couleurs contraires sous lui : il les garde toutes

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"colle": return Colle.new(monde, o)
		"faufil": return Faufil.new(monde, o)
		"agrafeuse": return Agrafeuse.new(monde, o)
		"adhesif": return Adhesif.new(monde, o)
		"cameleon": return Cameleon.new(monde, o)
	return null

static func premiere(cle: String, texte: String, duree := 5.5) -> void:      # une phrase, une seule fois
	if Jeu.fait(cle): return
	Jeu.faire(cle)
	if texte != "": Jeu.message.emit(texte, duree)

# ---------------------------------------------------------------- ce qu'ils ont en commun
class Bete extends CharacterBody3D:
	var monde
	var o: Dictionary
	var rayon := 0.55
	var corps: Node3D
	var peau: Corps
	var etoiles: Node3D
	var sol: Sol
	var detour: Detour                     # (pas pour le Rouleau : lui, il s'accroche aux poteaux)
	var mode := "attend"
	var t := 0.0
	var age := randf() * 5.0
	var cap := 0.0
	var vy := 0.0
	var vit := 0.0
	var depart := Vector3.ZERO
	var _recul := Vector3.ZERO
	var _tasse := 1.0
	var _tasse_but := 1.0
	var d := Vector3.ZERO                  # d'elle à Ocre
	var plat := Vector3.ZERO
	var libre := false                     # on peut s'occuper d'Ocre
	func _init(w, x: Dictionary) -> void: monde = w; o = x
	func habille(nom: String, r: float, groupes: Array, insensible: Array = []) -> void:
		for g in ["frappable", "ennemis"] + groupes: add_to_group(g)
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.35
		var c := CollisionShape3D.new()
		c.name = "bute"
		c.shape = SphereShape3D.new(); c.shape.radius = r; c.position.y = r + 0.01
		add_child(c)
		corps = Formes.noeud(self)
		peau = Corps.new(nom, true)
		corps.add_child(peau)
		etoiles = Objets.etourdi(self, 1.35)
		sol = Sol.new(self, monde, insensible)
		if not self is Adhesif: detour = Detour.new(self, monde, r + 0.05)
		cap = rotation.y if o.has("angle") else randf() * TAU
	func _va(m: String) -> void: mode = m; t = 0.0
	func expulse(e: Vector3) -> void: _recul = e * 0.6; vit = 0.0
	func recule(e: Vector3) -> void: _recul = e; vit = 0.0
	func bondit() -> void: pass
	func revenu() -> void: _va("rode"); vy = 4.0
	func _vide(av: Vector3) -> bool: return monde.heros._rayon(global_position + av + Vector3.UP * 0.6, global_position + av + Vector3.DOWN * 1.7).is_empty() or monde.eau_a(global_position + av) > global_position.y - 0.2
	# au début de chaque image : où est Ocre ? Faux : il n'y a rien à faire (trop loin, ou pas encore posée)
	func sent(dt: float) -> bool:
		var h: Heros = monde.heros
		t += dt; age += dt
		if mode == "attend":
			var r: Dictionary = h._rayon(global_position + Vector3.UP * 1.2, global_position + Vector3.DOWN * 12.0)
			if r.is_empty() and t < 1.0: return false
			if not r.is_empty(): global_position = r.position + Vector3.UP * 0.02
			depart = global_position
			_va("rode")
		d = h.global_position - global_position
		plat = Vector3(d.x, 0, d.z)
		libre = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		return plat.length() < 60.0
	func flane(dt: float, allure_: float, loin := 6.0) -> void:                # elle se promène autour de chez elle
		vit = allure_ if fmod(age, 6.0) < 4.2 else 0.0
		if t > 2.8:
			t = randf()
			var r := depart - global_position
			cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > loin else randf() * TAU
		if _vide(Vector3(sin(cap), 0, cos(cap))): vit = 0.0; cap += 2.6 * dt
	func avance(dt: float, retient := false) -> void:       # le pas, le sol, la chute
		var av := Vector3(sin(cap), 0, cos(cap))
		if retient and vit > 0.0 and is_on_floor() and _vide(av * 0.9): vit = 0.0
		vy = maxf(vy - 28.0 * dt, -25.0)
		_recul = _recul.move_toward(Vector3.ZERO, 16.0 * dt)
		velocity = av * vit * Jeu.allure() + _recul + Vector3(0, vy, 0)
		velocity = sol.pas(dt, velocity)
		if sol.glisse > 0.0: cap = atan2(sol.dir.x, sol.dir.z)
		elif detour and vit > 0.0 and _recul == Vector3.ZERO: velocity = detour.pas(dt, velocity)
		if process_mode == PROCESS_MODE_DISABLED: return
		move_and_slide()
		if is_on_floor() and vy < 0.0: vy = maxf(vy, -1.0)
		rotation.y = cap
		_ressort(dt)
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.4: tombe()
	func _ressort(dt: float) -> void:
		_tasse = lerpf(_tasse, _tasse_but, 1.0 - exp(-14.0 * dt))
		corps.scale = Vector3(1.0 / sqrt(_tasse), _tasse, 1.0 / sqrt(_tasse))
		etoiles.rotation.y += 5.0 * dt
		peau.vit(dt)
	func pattes(noms: Array, w: float, e := 0.9) -> void:     # les pattes, l'une après l'autre
		for i in noms.size(): peau.os[noms[i]].rotation = Vector3(e * sin(age * w + PI * float(i % 2)) * float(w > 0.0), 0, 0)
	func tombe() -> void: queue_free()
	func sur_la_tete() -> bool:                               # Ocre lui atterrit dessus
		var h: Heros = monde.heros
		return plat.length() < rayon + 0.45 and d.y > 0.45 and d.y < 1.5 and h.vy < -0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON]
	func touche(r := 0.0) -> bool:
		var h: Heros = monde.heros
		return plat.length() < rayon + 0.4 + r and d.y < 1.35 and d.y > -1.3 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE]
	func frappe(_genre: String, _h) -> void: pass

static func coeurs(monde, p: Vector3, n := 6) -> void: Formes.particules(monde.lieu, p, Jeu.connue(Color("ff8fa8")), n, 2.4, 0.11, 0.8)

# ---------------------------------------------------------------- le Pot de colle : il nous adore, et il ne lâche plus
class Colle extends Bete:
	const SUIT := 5.6
	const TIENT := 22.0                    # (au bout de ce temps, il s'endort et il lâche)
	const DEBOUT := [Heros.E.SOL, Heros.E.BAS, Heros.E.AIR, Heros.E.GLISSE, Heros.E.BLESSE, Heros.E.PILON, Heros.E.PILON_SOL, Heros.E.ASSIS, Heros.E.FIGE, Heros.E.CORNICHE]
	const DIT := {"vermeil": "« Oh, il tient mieux que mes ficelles ! Je le garde. »", "carmin": "« Il colle les affiches ? Engagé ! »"}
	var id := 0
	var ami: Node3D                        # celui à qui il s'est collé pour de bon
	var _repu := 0.0                       # il nous a assez vus, pour un moment
	var _angle := 0.0
	var _dit_ := false
	var _bleu := 0.0
	func _ready() -> void:
		id = int(o.get("id", 0))
		habille("colle", 0.42, ["colles"])
		rayon = 0.5
		_retrouve.call_deferred()
	func _retrouve() -> void:                              # la dernière fois, on l'avait confié à quelqu'un
		if not is_inside_tree(): return
		for p in get_tree().get_nodes_in_group("pantins"):
			if Jeu.fait("colle_%d_%s" % [id, p.qui]): _adopte(p, false); return
	func _adopte(p: Node3D, fete: bool) -> void:
		ami = p
		remove_from_group("frappable"); remove_from_group("ennemis")
		add_to_group("colles_contents")
		get_node("bute").set_deferred("disabled", true)
		_va("saute" if fete else "content")
		if fete:
			_recul = global_position
			Jeu.son("boing", 1.3, 0.8)
	func _au_jeu(h: Heros) -> bool:                        # à un stand, ou devant la roue des couleurs : il attend son tour. Pareil si l'autre pot est déjà collé : jamais deux à la fois
		if mode != "colle" and h.colle > 0.3: return true
		for x in get_tree().get_nodes_in_group("defi"): if x.reste > 0.0: return true      # (les dix ballons de Vermeil)
		for g in ["stands", "roue_couleurs"]:
			for n in get_tree().get_nodes_in_group(g): if n.global_position.distance_to(h.global_position) < 7.0: return true
		return false
	func _place(q: Node3D, r: float, a: float) -> Vector3: return q.global_position + Vector3(sin(a), 0, cos(a)) * r
	func _lache(pourquoi: String) -> void:
		monde.heros.colle = 0.0
		get_node("bute").disabled = false
		_repu = 7.0
		_va("rode")
		match pourquoi:
			"bleu":
				vy = 6.0; _recul = -monde.heros.avant() * 6.0
				Betes.premiere("colle_bleu", "Le bleu tout frais, ça glisse trop : la colle ne tient pas !")
			"eau": Betes.premiere("colle_eau", "Dans l'eau, la colle ne tient pas. Il t'attend au bord, un peu vexé.")
			"ombre": Betes.premiere("colle_ombre", "On ne colle pas une ombre. Il se demande où tu es passé.")
			"dort": _va("dort"); Jeu.son("menu", 0.5, 0.4)
			"jeu": Betes.premiere("colle_jeu", "« Un jeu ! » Le pot de colle te lâche. Il attend son tour, bien sage.")
	func _physics_process(dt: float) -> void:
		if not sent(dt) and mode != "sur": return
		var h: Heros = monde.heros
		_repu = maxf(0.0, _repu - dt)
		var hum := 0.4; var pas := 0.0; var bras := 0.25; var sourire := 0.6
		_tasse_but = 1.0
		match mode:
			"rode":
				flane(dt, 1.2)
				pas = vit * 7.0
				if libre and _repu <= 0.0 and plat.length() < 11.0 and absf(d.y) < 2.5 and h.is_on_floor() and not _au_jeu(h):
					_va("vu"); vy = 5.5; vit = 0.0
					Jeu.son("cadeau", 1.5, 0.45); Betes.coeurs(monde, global_position + Vector3.UP * 1.1)
					Betes.premiere("vu_colle", "Un pot de colle ! Il t'adore déjà. S'il t'attrape, il ne te lâchera plus...")
			"vu":
				vit = 0.0; bras = 1.5; sourire = 1.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 9.0 * dt)
				if t > 0.6: _va("court")
			"court":
				vit = move_toward(vit, SUIT, 16.0 * dt); pas = 16.0; bras = 1.35 + 0.2 * sin(age * 12.0); sourire = 1.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 3.6 * dt)
				if fmod(t, 0.7) < dt: Betes.coeurs(monde, global_position + Vector3.UP * 1.2, 1)
				if not libre or _au_jeu(h) or plat.length() > 17.0 or global_position.distance_to(depart) > 34.0: _va("rode")
				elif plat.length() < 0.95 and absf(d.y) < 0.9 and h.etat in DEBOUT: _attrape(h)
			"colle":
				if not is_instance_valid(h) or h.etat not in DEBOUT: _lache("ombre" if h.etat == Heros.E.OMBRE else "eau"); return
				_bleu = _bleu + dt if h.is_on_floor() and monde.trace.fraiche(h.global_position) == "bleu" else 0.0
				if _bleu > 0.3: _lache("bleu"); return
				if t > TIENT: _lache("dort"); return
				if _au_jeu(h): _lache("jeu"); return
				if not monde.parle(): h.colle = 1.0
				global_position = _place(h, 0.34, h.cap + _angle)
				cap = h.cap + _angle + PI
				rotation.y = cap
				_ressort(dt)
				_corps(0.0, 1.45, 0.7, 1.0)
				peau.scale = Vector3.ONE * 0.86
				if fmod(age, 0.9) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Color("fff3d0"), 2, 1.0, 0.07, 0.6)
				if t > 0.8 and not monde.parle(): _cherche(h)
				return
			"sur":                                        # collé à une tache : elle non plus n'avance plus
				if not is_instance_valid(ami) or ami.is_queued_for_deletion() or t > 7.0:
					ami = null; get_node("bute").disabled = false; _repu = 6.0; _va("rode"); vy = 5.0
					return
				ami.mode = "sonnee"; ami.t = 0.0
				global_position = _place(ami, 0.46, _angle); cap = _angle + PI; rotation.y = cap
				_ressort(dt); _corps(0.0, 1.45, 0.7, 1.0)
				return
			"saute":                                      # il change de jambes
				if not is_instance_valid(ami): return
				var k := minf(1.0, t / 0.55)
				var but := _place(ami, 0.50, ami.global_rotation.y + 0.9)
				global_position = _recul.lerp(but, k) + Vector3.UP * 1.3 * sin(PI * k)
				cap = atan2(ami.global_position.x - global_position.x, ami.global_position.z - global_position.z); rotation.y = cap
				_ressort(dt); _corps(0.0, 1.5, 0.8, 1.0)
				if k >= 1.0:
					_va("content")
					_tasse = 0.6
					Jeu.son("splotch", 1.4, 0.5); Jeu.son("cadeau")
					Betes.coeurs(monde, global_position + Vector3.UP * 0.9, 16)
					Objets.jeter_gouttes(monde, global_position + Vector3.UP * 1.0, 5)
				return
			"content":
				if not is_instance_valid(ami): return
				global_position = _place(ami, 0.50, ami.global_rotation.y + 0.9)
				cap = ami.global_rotation.y + 0.9 + PI; rotation.y = cap
				_ressort(dt); _corps(0.0, 1.45, 0.6, 1.0)
				peau.os["corps"].rotation = Vector3(0, 0, 0.07 * sin(age * 1.6))
				if fmod(age, 4.0) < dt and plat.length() < 14.0: Betes.coeurs(monde, global_position + Vector3.UP * 1.0, 1)
				return
			"dort":
				vit = 0.0; bras = 0.0; sourire = 0.4; hum = 0.5
				_tasse_but = 0.94 + 0.04 * sin(age * 1.8)
				peau.dort = true
				if t > 9.0: peau.dort = false; _repu = 5.0; _va("rode")
			"aplati":
				vit = 0.0; _tasse_but = 0.45; sourire = 0.2; hum = -0.4
				if t > 2.6: _va("rode"); vy = 6.0; _repu = 2.0
		if mode in ["rode", "court"] and sur_la_tete():       # lui sauter dessus : on a les pieds dedans
			if h.etat == Heros.E.PILON: h.rebond(); _va("aplati"); Jeu.son("splotch", 1.0, 0.6)
			elif _repu <= 0.0: _attrape(h); return
			else: h.rebond(); _tasse = 0.6
		_corps(pas, bras, hum, sourire)
		peau.scale = Vector3.ONE
		avance(dt, mode == "rode")
	func _corps(pas: float, bras: float, hum: float, sourire: float) -> void:
		pattes(["piedG", "piedD"], pas)
		peau.os["brasG"].rotation = Vector3(-bras, 0, 0.15); peau.os["brasD"].rotation = Vector3(-bras, 0, -0.15)
		peau.os["corps"].rotation = Vector3(0.05 * float(pas > 0.0), 0, 0.06 * sin(age * pas) if pas > 0.0 else 0.0)
		peau.os["couvercle"].rotation = Vector3(0, 0, 0.10 * sin(age * maxf(pas, 2.0)))
		peau.mine("humeur", hum); peau.mine("sourire", sourire)
	func _attrape(h: Heros) -> void:
		_va("colle")
		_bleu = 0.0
		var a := global_position - h.global_position
		_angle = clampf(wrapf(atan2(a.x, a.z) - h.cap, -PI, PI), -2.6, 2.6)
		if absf(_angle) < 1.2: _angle = 1.2 * signf(_angle if _angle != 0.0 else 1.0)      # (jamais entre les jambes : à côté, ou derrière)
		get_node("bute").disabled = true
		vit = 0.0; vy = 0.0; _recul = Vector3.ZERO
		Jeu.son("splotch", 1.3, 0.8)
		Betes.coeurs(monde, global_position + Vector3.UP * 1.0, 10)
		h.modele.montre("surpris", 0.8)
		if not Jeu.fait("colle_ami"):
			if not _dit_: _dit_ = true; Jeu.message.emit("Il s'est collé à tes jambes ! On court moins vite, on ne saute plus. Et si quelqu'un d'autre avait besoin de compagnie ?", 6.0)
	func _cherche(h: Heros) -> void:                       # quelqu'un d'autre, tout près ?
		for p in get_tree().get_nodes_in_group("pantins"):
			if p.fige or not p.is_visible_in_tree() or p.global_position.distance_to(h.global_position) > 2.3: continue
			if get_tree().get_nodes_in_group("colles_contents").any(func(x): return x.ami == p): continue      # (il en a déjà un)
			h.colle = 0.0
			Jeu.faire("colle_%d_%s" % [id, p.qui]); Jeu.faire("colle_ami")
			if "_joie" in p: p._joie = 1.4
			peau.scale = Vector3.ONE
			_adopte(p, true)
			var nom: String = Habitants.FICHES.get(p.qui, {}).get("nom", "")
			Jeu.message.emit("%s : %s" % [nom, DIT.get(p.qui, "« Tiens. Il est tout tiède. Bon, il peut rester. »")], 5.0)
			return
		for x in get_tree().get_nodes_in_group("taches"):
			if x.is_queued_for_deletion() or x.mode == "touchee" or x.process_mode == PROCESS_MODE_DISABLED or x.global_position.distance_to(h.global_position) > 1.9: continue
			h.colle = 0.0
			ami = x
			var a: Vector3 = global_position - x.global_position
			_angle = atan2(a.x, a.z)
			_va("sur")
			Jeu.son("splotch", 1.2, 0.8)
			Betes.premiere("colle_tache", "Il a trouvé mieux que toi ! La tache est collée sur place.")
			return
	func frappe(genre: String, h) -> void:                 # le pinceau reste collé
		_tasse = 0.75
		if genre == "coup":
			h.pinceau_colle = 2.6
			Jeu.son("splotch", 1.5, 0.6)
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.7, Color("fff3d0"), 10, 3.0, 0.09)
			Betes.premiere("colle_pinceau", "Ton pinceau est tout collé ! Taper ne sert à rien : il croit que tu joues avec lui.")
		elif mode != "colle": _va("aplati"); Jeu.son("splotch", 1.0, 0.6)
	func bondit() -> void: if mode == "court": vit = SUIT
	func tombe() -> void:                                   # il flotte jusqu'à chez lui
		global_position = depart + Vector3.UP * 0.5; vy = 0.0; _recul = Vector3.ZERO; _repu = 4.0; _va("rode"); reset_physics_interpolation()
	func _exit_tree() -> void:
		if mode == "colle" and is_instance_valid(monde.heros): monde.heros.colle = 0.0

# ---------------------------------------------------------------- le Faufil : une ombre énorme, et une toute petite peur
class Faufil extends Node3D:
	const VITE := 5.6
	const GRAND := 4.5                     # la moitié de l'image, en mètres
	const LUMIERE := 0.32                  # combien de temps il faut rester dans la lumière (un trait se passe d'un bond, pas un rond)
	const LANTERNE := 2.3
	var monde
	var o: Dictionary
	var mode := "attend"
	var t := 0.0
	var age := randf() * 5.0
	var cap := 0.0
	var vit := 0.0
	var depart := Vector3.ZERO
	var rayon := 0.4
	var ombre: MeshInstance3D
	var mat := ShaderMaterial.new()
	var petit: Node3D
	var peau: Corps
	var _pas := 0.0
	var _clair := 0.0
	var _gueule := 0.0
	var _lampes: Array[Vector3] = []
	var _confiance := 0.0
	var _sol := Vector3.UP
	func _init(w, x: Dictionary) -> void: monde = w; o = x
	func _ready() -> void:
		add_to_group("ennemis"); add_to_group("faufils")
		mat.shader = preload("res://shaders/faufil.gdshader")
		mat.render_priority = 100
		ombre = MeshInstance3D.new()
		ombre.mesh = PlaneMesh.new(); ombre.mesh.size = Vector2.ONE * GRAND * 2.0
		ombre.mesh.subdivide_width = 1
		ombre.material_override = mat
		ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ombre.position.y = 0.07
		add_child(ombre)
		petit = Formes.noeud(self)
		peau = Corps.new("faufil", true)
		petit.add_child(peau)
		petit.visible = false
		for x in monde.infos["objets"]: if x["genre"] == "decor" and x.get("nom", "") == "lanterne": _lampes.append(Vector3(x["pos"][0], x["pos"][1], x["pos"][2]))
	func _va(m: String) -> void: mode = m; t = 0.0
	func _bas(p: Vector3) -> Vector3:                        # le sol sous ce point (une ombre monte une marche sans effort)
		var r: Dictionary = monde.heros._rayon(p + Vector3.UP * 1.5, p + Vector3.DOWN * 1.8)
		if r.is_empty() or r.normal.y < 0.6: return Vector3.INF
		_sol = r.normal
		return r.position
	func _rond_jaune() -> bool:                              # du jaune frais sous lui ET autour : un simple trait ne l'arrête pas
		if monde.trace.fraiche(global_position) != "jaune": return false
		var n := 0
		for k in 4: if monde.trace.fraiche(global_position + Vector3(sin(PI * k / 2.0), 0, cos(PI * k / 2.0)) * 0.62) == "jaune": n += 1
		return n >= 3
	func _projecteur() -> bool:                              # dans le rond d'un projecteur allumé
		for x in get_tree().get_nodes_in_group("projecteurs"):
			if x.allume() and Vector2(global_position.x - x.o["vise"][0], global_position.z - x.o["vise"][2]).length() < 3.4: return true
		return false
	func _lanterne(p: Vector3) -> Vector3:                   # une lanterne trop proche : par où s'en écarter
		for l in _lampes:
			var e := Vector3(p.x - l.x, 0, p.z - l.z)
			if e.length() < LANTERNE and absf(p.y - l.y) < 2.5: return e.normalized() if e.length() > 0.05 else Vector3.RIGHT
		return Vector3.ZERO
	func _glisse(dt: float, v: float) -> bool:               # avancer, à plat par terre ; faux : quelque chose l'arrête
		if v <= 0.01: return true
		var av := Vector3(sin(cap), 0, cos(cap))
		var h: Heros = monde.heros
		if not h._rayon(global_position + Vector3.UP * 1.3, global_position + Vector3.UP * 1.3 + av * 0.9).is_empty(): return false
		var q := _bas(global_position + av * v * dt)
		if q == Vector3.INF or _bas(global_position + av * 0.7) == Vector3.INF or monde.eau_a(q) > q.y + 0.1: return false
		if not petit.visible:
			var e := _lanterne(q)
			if e != Vector3.ZERO: q = _bas(global_position + (av - e * minf(0.0, av.dot(e)) + e * 0.25).normalized() * v * dt)
			if q == Vector3.INF: return false
		global_position = Vector3(q.x, lerpf(global_position.y, q.y, 1.0 - exp(-14.0 * dt)), q.z)
		return true
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		t += dt; age += dt
		if mode == "attend":
			var q := _bas(global_position)
			if q == Vector3.INF:
				if t > 2.0: queue_free()
				return
			global_position = q; depart = q
			_va("rode" if not Jeu.fait("faufil_ami") else "ami")
			if mode == "ami": _montre(false); remove_from_group("ennemis")
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue() and Poursuite.en_cours == null      # (pendant la poursuite de Fusain, ils se tiennent tranquilles)
		if petit.visible: _petite_bete(dt, h, d, plat); return
		# --- l'ombre
		var but := 0.0; var gu := 0.15
		match mode:
			"rode":
				but = 2.0
				if t > 3.0:
					t = randf()
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 7.0 else randf() * TAU
				if libre and plat.length() < 12.0 and absf(d.y) < 2.5:
					_va("vu")
					Jeu.son("ombre", 0.45, 1.0)
					Betes.premiere("vu_faufil", "Une ombre énorme ! Elle passe sur tes traits, et on ne peut pas la toucher. Il faudrait une vraie lumière : un rond de jaune, un projecteur...", 6.5)
			"vu":
				gu = smoothstep(0.1, 0.5, t)
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
				if t > 0.75: _va("court")
			"court":
				but = VITE * (0.8 + 0.2 * sin(age * 6.0)); gu = 0.45 + 0.4 * sin(age * 6.0)
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.8 * dt)
				if not libre or plat.length() > 17.0 or absf(d.y) > 4.0 or global_position.distance_to(depart) > 30.0: _va("rode")
				elif plat.length() < 2.1 and d.y < 0.5 and d.y > -1.0 and h.etat not in [Heros.E.CORNICHE] and h.blesser(global_position):
					_va("mordu"); Jeu.son("ombre", 0.7, 0.8)
			"mordu":
				gu = 1.0 - smoothstep(0.0, 0.3, t)
				if t > 1.5: _va("rode"); t = 1.5
		vit = move_toward(vit, but, 12.0 * dt)
		if not _glisse(dt, vit * Jeu.allure()):
			vit = 0.0
			if mode == "rode": cap += 2.2 * dt
			elif mode == "court" and fmod(t, 0.5) < dt: cap += (0.9 if randf() < 0.5 else -0.9)
		_pas += vit * 1.9 * dt
		_gueule = lerpf(_gueule, gu, 1.0 - exp(-12.0 * dt))
		rotation.y = cap
		# en pleine lumière, assez longtemps : elle se troue, et il ne reste que lui
		var clair := _rond_jaune() or _projecteur()
		_clair = move_toward(_clair, LUMIERE if clair else 0.0, dt * (1.0 if clair else 0.7))
		if clair and _clair > 0.05 and fmod(age, 0.12) < dt: Formes.particules(monde.lieu, global_position + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-1.5, 1.5)), Color("ffe08a"), 2, 2.0, 0.09, 0.5)
		if _clair >= LUMIERE: _montre(true); return
		mat.set_shader_parameter("pas", _pas); mat.set_shader_parameter("gueule", _gueule); mat.set_shader_parameter("peur", _clair / LUMIERE)
		ombre.global_basis = Basis(Quaternion(Vector3.UP, _sol)) * Basis(Vector3.UP, cap)
		ombre.scale = Vector3.ONE * (1.0 + 0.03 * sin(age * 2.0))
	func _montre(vite: bool) -> void:                        # la voilà, la grosse bête
		petit.visible = true
		peau.regle("vivant", 2.0)
		if not vite: ombre.visible = false; petit.scale = Vector3.ONE; return
		_va("tremble")
		add_to_group("frappable")
		Objets.Lueur.sur(monde, global_position, Color("ffd24a"), 2.8)
		Jeu.son("miroir", 1.4, 0.7)
		petit.scale = Vector3.ONE * 0.2
		create_tween().tween_property(petit, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tw := create_tween()
		tw.tween_property(ombre, "scale", Vector3.ONE * 0.12, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(x): mat.set_shader_parameter("alpha", x), 1.0, 0.0, 0.45)
		tw.tween_callback(func(): ombre.visible = false)
		if not Jeu.fait("faufil_vu"):
			Jeu.faire("faufil_vu")
			Jeu.message.emit("C'était... ça ? Il a bien plus peur que toi. (Accroupis-toi : tu lui feras moins peur.)", 5.5)
	func _petite_bete(dt: float, h: Heros, d: Vector3, plat: Vector3) -> void:
		var but := 0.0; var hum := -0.7; var yeux := 1.0; var assis := 0.0; var tremble := 0.0
		var pres: bool = plat.length() < 5.5 and absf(d.y) < 1.5
		var doux: bool = h.etat in [Heros.E.BAS, Heros.E.OMBRE, Heros.E.ASSIS] and h.v < 1.0
		match mode:
			"tremble":
				tremble = 1.0
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 9.0 * dt)
				if doux and pres: _confiance += dt
				if _confiance > 0.5: _va("curieux")
				elif t > 2.2 or plat.length() < 1.3 and not doux: _va("fuit"); Jeu.son("saut", 2.2, 0.5)
			"curieux":                                     # on s'est fait tout petit : il vient renifler
				hum = -0.1; cap = rotate_toward(cap, atan2(plat.x, plat.z), 6.0 * dt)
				if not doux: _va("fuit"); _confiance = 0.0; Jeu.son("saut", 2.2, 0.5)
				elif plat.length() > 0.95: but = 1.1 if fmod(t, 0.9) < 0.6 else 0.0
				elif t > 0.6: _ami(h)
			"fuit":
				but = 7.0
				cap = rotate_toward(cap, atan2(-plat.x, -plat.z) + 0.5 * sin(age * 3.0), 7.0 * dt)
				if doux and pres and plat.length() > 1.5: _confiance += dt
				if _confiance > 0.6: _va("curieux")
				elif t > 3.4 or plat.length() > 15.0: _file(); return
			"ami":                                         # il trotte derrière nous, et il joue avec nos pieds
				hum = 0.6; yeux = 1.0
				if plat.length() < 22.0 and absf(d.y) < 2.5 and global_position.distance_to(depart) < 40.0:
					cap = rotate_toward(cap, atan2(plat.x, plat.z) + 0.35 * sin(age * 2.2), 8.0 * dt)
					but = clampf((plat.length() - 1.9) * 2.6, 0.0, 7.2)
				else:
					var r := depart - global_position
					if Vector2(r.x, r.z).length() > 1.0: cap = rotate_toward(cap, atan2(r.x, r.z), 6.0 * dt); but = 3.0
				if but < 0.2: assis = 1.0
		vit = move_toward(vit, but, 26.0 * dt)
		if not _glisse(dt, vit):
			vit = 0.0
			if mode == "fuit": cap += 7.0 * dt
		_pas += vit * dt
		rotation.y = cap
		var w := sin(_pas * 9.0)
		petit.position = Vector3(sin(age * 47.0) * 0.012 * tremble, absf(w) * 0.09 * float(vit > 0.4), 0)
		peau.vit(dt)
		peau.mine("humeur", hum); peau.mine("sourire", 0.8 if mode == "ami" else 0.0); peau.mine("grand", Vector2(0.052, 0.064) * (1.15 if mode != "ami" else 1.0) * yeux)
		peau.os["piedG"].rotation.x = 1.0 * w * float(vit > 0.4); peau.os["piedD"].rotation.x = -1.0 * w * float(vit > 0.4)
		var b := (-0.9 if hum < -0.3 else 0.15) + 0.10 * sin(age * 5.0)
		peau.os["oreilleG"].rotation = Vector3(b, 0, 0.0); peau.os["oreilleD"].rotation = Vector3(b, 0, 0.0)
		for i in 4: peau.os["fil%d" % i].rotation = Vector3(-0.2 * minf(1.0, vit), 0.35 * sin(age * 4.0 - i * 0.9), 0)
		peau.os["corps"].rotation = Vector3(-0.15 * assis, 0, 0.10 * sin(age * 3.0) * assis)
	func _ami(h: Heros) -> void:
		_va("ami")
		remove_from_group("frappable"); remove_from_group("ennemis")
		Jeu.faire("faufil_ami")
		for x in get_tree().get_nodes_in_group("faufils"):      # les autres aussi : ça se raconte vite, chez les ombres
			if x != self and not x.petit.visible: x._montre(false); x._va("ami"); x.remove_from_group("ennemis")
		Betes.coeurs(monde, global_position + Vector3.UP * 0.6, 10)
		Jeu.son("cadeau")
		h.modele.montre("content", 1.4)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.6, 6)
		Jeu.message.emit("Il a posé son nez sur ton genou. Les ombres énormes des Coulisses ne te feront plus peur.", 5.5)
		Jeu.sauver()
	func frappe(_genre: String, _h) -> void:                 # (il est si petit)
		if mode in ["ami"]: return
		_file()
	func _file() -> void:                                    # pouf : par un trou de souris
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("pouf", 1.8, 0.7)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.25, Color("5a3a9a"), 16, 3.4, 0.10)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.5, 4)
		queue_free()

# ---------------------------------------------------------------- l'Agrafeuse : cinq agrafes, et puis plus rien
class Agrafeuse extends Bete:
	const PLEINE := 5
	const LOIN := 15.0
	var reste := PLEINE
	var _vise := Vector3.ZERO
	var _tire := false
	var _bec := 0.0
	func _ready() -> void:
		habille("agrafeuse", 0.42, ["agrafeuses"], ["jaune"])
		rayon = 0.6
	func expulse(e: Vector3) -> void: super(e); if mode != "vide": _va("rode")
	func recule(e: Vector3) -> void: super(e); if mode != "vide": _va("rode")
	func _voit(h: Heros) -> bool: return h._rayon(global_position + Vector3.UP * 0.75, h.global_position + Vector3.UP * 0.8).is_empty()
	func _physics_process(dt: float) -> void:
		if not sent(dt): return
		var h: Heros = monde.heros
		var hum := -0.5; var pas := 0.0; var bec := 0.0; var penche := 0.0
		_tasse_but = 1.0
		match mode:
			"rode":
				flane(dt, 1.3)
				pas = vit * 6.0
				if libre and plat.length() < LOIN - 1.0 and absf(d.y) < 6.0 and _voit(h):
					_va("vise"); _tire = false; vit = 0.0; Jeu.son("levier", 1.7, 0.6)
					Betes.premiere("vu_agrafeuse", "Une agrafeuse ! Elle compte : cinq agrafes, et puis plus rien. Celles qui se plantent dans un mur tiennent bon...", 6.0)
			"vise":                                      # un petit « clic » : elle a choisi où. C'est là qu'il faut bouger
				vit = 0.0
				var attente := 0.95 / Jeu.allure()
				if t < attente - 0.34:
					cap = rotate_toward(cap, atan2(plat.x, plat.z), 7.0 * dt)
					bec = 0.35 * smoothstep(0.0, 0.4, t)
				elif not _tire:
					_tire = true; _vise = h.global_position + Vector3.UP * 0.75
					Jeu.son("tic", 1.5, 0.9)
				else: bec = 0.75; penche = -0.16
				if t >= attente: _agrafe()
			"tire":
				bec = 0.0; penche = 0.22 * (1.0 - smoothstep(0.0, 0.25, t))
				if t > 0.30:
					if reste <= 0: _va("vide"); Jeu.son("menu", 0.5, 0.6); Betes.premiere("agrafeuse_vide", "Clac, clac... Elle n'a plus d'agrafes. C'est le moment !", 3.6)
					elif libre and plat.length() < LOIN and absf(d.y) < 8.0: _va("vise"); _tire = false
					else: _va("rode")
			"vide":                                      # elle appuie, elle appuie, et rien ne sort
				vit = 0.0; hum = 0.0
				var c := fmod(t, 0.42)
				bec = 0.8 * smoothstep(0.0, 0.2, c) * (1.0 - smoothstep(0.24, 0.30, c))
				if c < dt and plat.length() < 16.0 and t < 6.5: Jeu.son("tic", 0.8, 0.35)
				cap = rotate_toward(cap, atan2(-plat.x, -plat.z), 1.6 * dt)
				if t > 7.5: reste = PLEINE; _va("rode"); vy = 5.0; Jeu.son("levier", 1.4, 0.8)
		_bec = lerpf(_bec, bec, 1.0 - exp(-24.0 * dt))
		peau.os["bec"].rotation = Vector3(-_bec, 0, 0)
		peau.os["corps"].rotation = Vector3(penche, 0, 0)
		peau.os["ressort"].rotation = Vector3(-0.25 * _bec, 0, 0)
		pattes(["piedG", "piedD", "pattD", "pattG"], pas, 0.7)
		peau.mine("humeur", hum)
		etoiles.visible = mode == "vide"
		avance(dt, true)
		if is_queued_for_deletion() or process_mode == PROCESS_MODE_DISABLED: return
		if sur_la_tete():
			h.rebond()
			if mode == "vide" or h.etat == Heros.E.PILON: eclate()
			else: _acier()
		elif mode not in ["vide"] and touche(-0.25): h.blesser(global_position)
	func _agrafe() -> void:
		reste -= 1
		_va("tire")
		_recul = -Vector3(sin(cap), 0, cos(cap)) * 2.6
		Jeu.son("coince", 1.5, 0.8)
		var p := global_position + Vector3.UP * 0.62 + Vector3(sin(cap), 0, cos(cap)) * 0.75
		var a := Agrafe.new(monde, _vise - p)
		monde.lieu.add_child(a)
		a.global_position = p
	func _acier() -> void:
		Jeu.son("coince", 1.7, 0.5); _tasse = 0.75
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.8, Color("e8f0ff"), 8, 4.0, 0.08)
		Betes.premiere("agrafeuse_acier", "De l'acier ! Tant qu'elle a des agrafes, on ne lui fait rien. Compte-les...", 3.8)
	func frappe(genre: String, _h) -> void:
		if mode == "vide" or genre == "pilon" and mode == "rode": eclate()
		else: _acier()
	func eclate() -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("copeaux", 0.8)
		for q in [["e2574c", 16], ["cfd6de", 14], ["ffd34d", 6]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(q[0]), q[1], 6.0, 0.14)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 5)
		queue_free()

static func agrafe(matiere_: Material, k := 1.0) -> Node3D:      # la forme : un dos, deux jambes, qui pointent vers -z
	var n := Node3D.new()
	Formes.pose(n, Formes.boite(Vector3(1.0, 0.12, 0.12) * k), matiere_)
	for s in [-1.0, 1.0]: Formes.pose(n, Formes.boite(Vector3(0.12, 0.12, 0.46) * k), matiere_, Vector3(s * 0.44, 0, -0.23) * k)
	return n

class Agrafe extends Node3D:                                 # celle qui vole
	const VITE := 15.0
	var monde
	var dir: Vector3
	var t := 0.0
	func _init(w, v: Vector3) -> void: monde = w; dir = v.normalized()
	func _ready() -> void:
		var m := Formes.matiere(Color("cfd6de")); m.set_shader_parameter("brillant", 0.9)
		add_child(Betes.agrafe(m, 0.62))
		(func(): if is_inside_tree(): look_at(global_position + dir)).call_deferred()
	func _physics_process(dt: float) -> void:
		t += dt
		var h: Heros = monde.heros
		var a := global_position
		var b := a + dir * VITE * Jeu.allure() * dt
		var c := h.global_position + Vector3.UP * 0.7
		var q := Geometry3D.get_closest_point_to_segment(c, a, b)
		if Vector2(q.x - c.x, q.z - c.z).length() < 0.42 and absf(q.y - c.y) < 0.72 and h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and h.blesser(a): queue_free(); return
		var r: Dictionary = h._rayon(a, b + dir * 0.15)
		if not r.is_empty():
			if absf(r.normal.y) < 0.5: Barreau.plante(monde, r.position, r.normal)
			else: Jeu.son("coince", 2.0, 0.4); Formes.particules(monde.lieu, r.position, Color("cfd6de"), 6, 3.0, 0.07)
			queue_free(); return
		global_position = b
		if t > 2.5: queue_free()

class Barreau extends StaticBody3D:                          # celle qui s'est plantée : une marche, pour un moment
	const DURE := 20.0
	var monde
	var t := 0.0
	var forme: Node3D
	static func plante(w, p: Vector3, n: Vector3) -> void:
		var b := Barreau.new()
		b.monde = w
		w.lieu.add_child(b)
		n.y = 0.0; n = n.normalized()
		b.global_transform = Transform3D(Basis.looking_at(-n), p + n * 0.24)
	func _ready() -> void:
		add_to_group("barreaux")
		collision_layer = 1
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new(); c.shape.size = Vector3(1.3, 0.16, 0.66); c.position.z = 0.08
		add_child(c)
		var m := Formes.matiere(Color("cfd6de")); m.set_shader_parameter("brillant", 0.9)
		forme = Betes.agrafe(m, 1.22)
		forme.position.z = 0.26
		add_child(forme)
		Jeu.son("coince", 1.15, 0.9)
		Formes.particules(monde.lieu, global_position, Color("e8f0ff"), 8, 3.4, 0.08)
		forme.scale = Vector3(1.25, 1.25, 0.6)
		create_tween().tween_property(forme, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Betes.premiere("vu_barreau", "Elle s'est plantée dans le mur, et elle tient ! On dirait une marche...", 4.5)
	func _physics_process(dt: float) -> void:
		t += dt
		var duree := DURE * Jeu.large()
		if t > duree - 3.0: forme.position.y = 0.025 * sin(t * 40.0); forme.visible = fmod(t, 0.3) < 0.22
		if t > duree:
			Jeu.son("tic", 0.7, 0.5)
			Formes.particules(monde.lieu, global_position, Color("cfd6de"), 6, 2.0, 0.07)
			queue_free()

# ---------------------------------------------------------------- le Rouleau adhésif : il colle tout, pour que rien ne se perde
class Adhesif extends Bete:
	const VITE := 6.4
	const LARGE := 0.30
	const SEC := 12.0                      # combien de temps son ruban colle
	const LAISSE := 7.0
	const TOURS := 8.8                     # (un tour et demi autour du poteau, et il n'y a plus rien)
	var ruban: MeshInstance3D
	var _mat: ShaderMaterial
	var bouts := []                        # [où, quand]
	var _dernier := Vector3.INF
	var poteaux: Array[Vector3] = []
	var poteau := Vector3.INF
	var tour := 0.0
	var _angle := 0.0
	var tendu: MeshInstance3D
	var pelote: MeshInstance3D
	var roule := 0.0
	var _cote := 1.0
	var _profil := 0.0
	func _ready() -> void:
		habille("adhesif", 0.44, ["adhesifs"])
		rayon = 0.6
		_mat = Formes.matiere(Color("f0c06a"), 0.0, false)
		ruban = _maille(); ruban.mesh = ArrayMesh.new()
		tendu = _maille(); tendu.mesh = Formes.boite(Vector3(0.03, LARGE, 1.0)); tendu.visible = false
		pelote = _maille(); pelote.mesh = Formes.cylindre(1.0, 1.0, LARGE, 20); pelote.visible = false
		for x in monde.infos["objets"]: if x["genre"] == "decor" and x.get("nom", "") == "lanterne": poteaux.append(Vector3(x["pos"][0], x["pos"][1], x["pos"][2]))
	func _maille() -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.top_level = true; m.global_transform = Transform3D.IDENTITY
		return m
	func expulse(e: Vector3) -> void: super(e); _va("tourne")
	func recule(e: Vector3) -> void: super(e); _va("tourne")
	func _physics_process(dt: float) -> void:
		if not sent(dt): return
		var h: Heros = monde.heros
		var hum := -0.2; var pas := 0.0; var profil := 0.0; var penche := 0.0
		_tasse_but = 1.0
		match mode:
			"rode":
				flane(dt, 1.2, 5.0)
				profil = 1.0
				if libre and plat.length() < 12.0 and absf(d.y) < 2.5 and h.is_on_floor():
					_va("vu"); vit = 0.0; vy = 4.5; Jeu.son("frotte", 1.4, 0.7)
					Betes.premiere("vu_adhesif", "Un rouleau de ruban adhésif ! Il laisse un ruban collant derrière lui. S'il s'accroche à un poteau...", 6.0)
			"vu":
				vit = 0.0; hum = -0.8
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 8.0 * dt)
				penche = 0.12 * sin(t * 30.0)
				if t > 0.8: _va("roule")
			"roule":
				hum = -0.6; profil = 1.0
				vit = move_toward(vit, VITE, 14.0 * dt)
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.3 * dt)
				if poteau == Vector3.INF and is_on_floor(): _accroche()
				if poteau != Vector3.INF: _enroule(dt)
				if mode == "roule":
					if not libre or plat.length() > (20.0 if poteau != Vector3.INF else 16.0) or absf(d.y) > 4.0 or global_position.distance_to(depart) > 28.0: _casse(); _va("rode")
					elif _vide(Vector3(sin(cap), 0, cos(cap)) * 0.9): _va("tourne")
			"tourne":                                    # la tête lui tourne un peu
				vit = move_toward(vit, 0.0, 22.0 * dt); penche = 0.3 * sin(t * 9.0) * (1.0 - smoothstep(0.4, 1.2, t))
				if t > 1.2: _va("rode"); t = 1.5
			"fini":                                      # il ne reste que lui
				hum = 0.7 if t > 3.0 else 0.0
				etoiles.visible = t < 3.0
				if t < 3.0: vit = 0.0; penche = 0.25 * sin(t * 6.0)
				else: flane(dt, 1.5, 4.0); pas = vit * 8.0; if is_on_floor() and vit > 0.0 and fmod(age, 1.4) < dt: vy = 4.5
		if mode == "fini": pattes(["piedG", "piedD"], pas)
		else: peau.os["piedG"].rotation = Vector3(0.3 * sin(age * 5.0), 0, 0); peau.os["piedD"].rotation = Vector3(-0.3 * sin(age * 5.0), 0, 0)
		avance(dt, mode in ["rode", "fini"])
		if is_queued_for_deletion() or process_mode == PROCESS_MODE_DISABLED: ruban.visible = false; tendu.visible = false; return
		# il roule de profil, le visage du côté d'où on le regarde
		var cote := Vector3(sin(cap + PI / 2), 0, cos(cap + PI / 2))
		if profil > 0.0 and monde.cam and _profil < 0.4: _cote = 1.0 if cote.dot(monde.cam.global_position - global_position) > 0.0 else -1.0
		_profil = move_toward(_profil, profil, 5.0 * dt)
		corps.rotation.y = _cote * PI / 2 * smoothstep(0.0, 1.0, _profil)
		corps.rotation.z = penche
		roule += vit * dt / 0.54
		if mode != "fini": peau.os["roue"].rotation = Vector3(0, 0, roule * _cote * _profil)
		peau.os["corps"].rotation = Vector3(0, 0, 0.12 * sin(age * 7.0) * _profil)
		peau.os["brasG"].rotation = Vector3(-0.4 + 0.5 * sin(age * 12.0) * _profil, 0, 0); peau.os["brasD"].rotation = Vector3(-0.4 - 0.5 * sin(age * 12.0) * _profil, 0, 0)
		peau.mine("humeur", hum); peau.mine("sourire", 0.8 if hum > 0.3 else 0.0)
		_colle_par_terre(h)
		if sur_la_tete() and mode != "fini":
			h.rebond(); _tasse = 0.6; Jeu.son("boing", 1.1, 0.6)
		elif mode == "roule" and touche(-0.2) and h.blesser(global_position): _va("tourne")
	# --- le ruban derrière lui
	func _colle_par_terre(h: Heros) -> void:
		if mode == "roule" and is_on_floor() and poteau == Vector3.INF:
			var p := global_position + get_floor_normal() * 0.025
			if _dernier == Vector3.INF or p.distance_to(_dernier) > 0.35:
				if _dernier != Vector3.INF and p.distance_to(_dernier) > 1.4: bouts.append(null)
				bouts.append([p, age, get_floor_normal()]); _dernier = p
				_dessine()
		elif _dernier != Vector3.INF and mode != "roule": _dernier = Vector3.INF; bouts.append(null)
		if not bouts.is_empty() and (bouts[0] == null or age - bouts[0][1] > SEC): bouts.pop_front(); _dessine()
		if bouts.size() < 2 or not h.is_on_floor() or h.etat not in [Heros.E.SOL, Heros.E.BAS]: return
		var q := h.global_position
		for i in range(1, bouts.size()):
			if bouts[i] == null or bouts[i - 1] == null or bouts[i][0].distance_squared_to(q) > 2.0: continue
			if Geometry3D.get_closest_point_to_segment(q, bouts[i - 1][0], bouts[i][0]).distance_to(q) < LARGE * 0.5 + 0.22:
				if h.colle < 0.2: Jeu.son("frotte", 1.9, 0.4)
				h.colle = maxf(h.colle, 0.8)
				return
	func _dessine() -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 0
		for i in range(1, bouts.size()):
			if bouts[i] == null or bouts[i - 1] == null: continue
			var a: Vector3 = bouts[i - 1][0]; var b: Vector3 = bouts[i][0]
			var c := (b - a).cross(Vector3.UP).normalized() * LARGE * 0.5
			var a2 := c if i < 2 or bouts[i - 2] == null else ((b - bouts[i - 2][0]) as Vector3).cross(Vector3.UP).normalized() * LARGE * 0.5
			var b2 := c if i + 1 >= bouts.size() or bouts[i + 1] == null else ((bouts[i + 1][0] - a) as Vector3).cross(Vector3.UP).normalized() * LARGE * 0.5
			for v in [a - a2, b - b2, b + b2, a - a2, b + b2, a + a2]: st.set_normal(bouts[i][2]); st.add_vertex(v)
			n += 1
		ruban.mesh = st.commit() if n > 0 else ArrayMesh.new()
	# --- le poteau
	func _accroche() -> void:
		for p in poteaux:
			var e := Vector2(global_position.x - p.x, global_position.z - p.z)
			if e.length() < 1.5 and absf(p.y - global_position.y) < 1.2:
				poteau = p; tour = 0.0; _angle = atan2(e.x, e.y)
				tendu.visible = true; pelote.visible = true
				Jeu.son("coince", 1.3, 0.7)
				Formes.particules(monde.lieu, p + Vector3.UP * 0.6, Color("f0c06a"), 10, 3.0, 0.10)
				Betes.premiere("adhesif_accroche", "Son ruban s'est pris au poteau ! Tourne autour : il va te suivre, et se dérouler jusqu'au bout.", 5.5)
				t = 0.0
				return
	func _enroule(_dt: float) -> void:
		var e := global_position - poteau; e.y = 0.0
		var a := atan2(e.x, e.z)
		tour += wrapf(a - _angle, -PI, PI); _angle = a
		var l := LAISSE - (LAISSE - 0.9) * minf(1.0, absf(tour) / TOURS)
		if e.length() > l: _recul = -e.normalized() * minf(12.0, (e.length() - l) * 14.0)                    # la laisse se tend
		if absf(tour) >= TOURS: _deroule(); return
		if t > 26.0: _casse(); _va("tourne"); return
		var k := 1.0 - 0.36 * minf(1.0, absf(tour) / TOURS)                                                     # il maigrit
		peau.os["roue"].taille(Vector3(k, k, 1.0))
		var c := poteau + Vector3.UP * 0.55
		var g := global_position + Vector3.UP * 0.55
		var v := g - c
		tendu.global_transform = Transform3D(Basis.looking_at(v.normalized()) * Basis.from_scale(Vector3(1, 1, maxf(0.05, v.length() - 0.4))), c + v * 0.5)
		var r := 0.16 + 0.018 * absf(tour)
		pelote.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), c)
	func _casse() -> void:                                  # trop tendu : il repart avec ce qu'il lui reste
		if poteau == Vector3.INF: return
		poteau = Vector3.INF; tendu.visible = false; pelote.visible = false
		peau.os["roue"].taille(Vector3.ONE)
		Jeu.son("papier", 1.4, 0.7)
	func _deroule() -> void:
		tendu.visible = false; poteau = Vector3.INF
		_va("fini")
		vit = 0.0; _recul = Vector3.ZERO; vy = 7.0
		remove_from_group("frappable"); remove_from_group("ennemis")
		peau.os["roue"].taille(Vector3(0.64, 0.64, 1.0))
		etoiles.position.y = 1.15
		Jeu.son("papier", 1.2); Jeu.son("miroir", 1.3, 0.6)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, Color("f0c06a"), 24, 5.0, 0.12)
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 5)
		Betes.premiere("adhesif_fini", "Plus un centimètre de ruban. Il ne reste qu'un petit cœur de carton, tout étourdi... et tout léger.", 5.0)
	func frappe(genre: String, h) -> void:
		_tasse = 0.75
		if genre == "coup" and mode != "fini":
			h.pinceau_colle = 1.6
			Jeu.son("frotte", 1.7, 0.6)
			Betes.premiere("adhesif_pinceau", "Ton pinceau reste collé dessus ! Ce n'est pas comme ça qu'on l'aura.", 3.6)

# ---------------------------------------------------------------- le Caméléon de carton : il ne sait pas de quelle couleur il est
class Cameleon extends Bete:
	const CACHE := 0.0
	const LANGUE := 3.6
	const TOUTES := ["jaune", "orange", "rouge", "violet", "bleu", "vert"]
	var id := 0
	var couleur := ""                      # celle du sol, quand il est peint ; vide : celle du sol tout court
	var _fond := Color("b9a8d8")
	var _teinte := Color("b9a8d8")
	var _vu := 0.0                         # il se montre, un moment
	var langue: Node3D
	var _tige: MeshInstance3D
	var _bout: MeshInstance3D
	var _tire := 0.0
	var _touche_ := false
	var _tour := 0.0
	var _montre := -1
	func _ready() -> void:
		id = int(o.get("id", 0))
		habille("cameleon", 0.36, ["cameleons"], Trace.COULEURS)        # (la peinture ne le pousse pas : elle le teint)
		rayon = 0.5
		_fond = Color(o.get("teinte", "b9a8d8")); _teinte = _fond
		peau.teint(_teinte)
		langue = Formes.noeud(corps, Vector3(0, 0.42, 0.42))
		var m := Formes.matiere(Color("ff7a8a")); m.set_shader_parameter("vivant", 1.0)
		_tige = Formes.pose(langue, Formes.cylindre(0.045, 0.045, 1.0, 10), m, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		_bout = Formes.pose(langue, Formes.boule(0.12, 12), m)
		langue.visible = false
		_se_cache(false)
		if Jeu.fait("cameleon_%d" % id): _arlequin(false)
	func revenu() -> void: _va("rode")
	func _physics_process(dt: float) -> void:
		if not sent(dt): return
		var h: Heros = monde.heros
		_vu = maxf(0.0, _vu - dt)
		if mode == "arlequin": _fete(dt, h); return
		var hum := 0.0; var pas := 0.0
		_tasse_but = 0.86
		var k: String = monde.trace.ici(global_position) if is_on_floor() else couleur
		if k != couleur and mode != "tremble":
			if couleur != "" and (k == Jeu.CONTRAIRES.get(couleur, "") or k == "ocre" and monde.trace.fraiche(global_position) != ""): _toutes(); return
			if k != "" and k != "ocre":
				couleur = k; _vu = 5.0
				Jeu.son("splotch", 1.7, 0.5)
				Formes.particules(monde.lieu, global_position + Vector3.UP * 0.4, Trace.TEINTES[k], 14, 3.0, 0.10)
				if Jeu.fait("vu_cameleon"): Betes.premiere("cameleon_teint", "Il a pris ta couleur ! Et si tu peignais dessous la couleur contraire ? Il ne saurait plus laquelle garder...", 6.0)
			else: couleur = ""
		match mode:
			"rode":                                      # il ne bouge que si on ne le regarde pas
				var vu_: bool = plat.length() > 0.1 and h.avant().dot(-plat.normalized()) > 0.35
				if libre and plat.length() < 9.0 and absf(d.y) < 1.6:
					cap = rotate_toward(cap, atan2(plat.x, plat.z), 4.0 * dt)
					vit = 0.0 if vu_ or plat.length() < LANGUE - 0.6 else 1.7
				else: flane(dt, 0.9, 4.0)
				pas = vit * 6.0
				if libre and plat.length() < LANGUE and absf(d.y) < 1.2 and t > 0.4 and _vu < 4.0: _va("vise"); vit = 0.0; _vu = 2.5; Jeu.son("tic", 0.9, 0.7)
			"vise":                                      # deux yeux s'ouvrent dans le décor
				vit = 0.0; hum = -0.7; _tasse_but = 1.12
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
				if t > 0.65 / Jeu.allure(): _va("langue"); _touche_ = false; Jeu.son("boing", 1.8, 0.6)
			"langue":
				hum = -0.7; vit = 0.0
				_tire = LANGUE * (smoothstep(0.0, 0.14, t) - smoothstep(0.24, 0.42, t))
				var p := global_position + Vector3.UP * 0.45 + Vector3(sin(cap), 0, cos(cap)) * (_tire + 0.42)
				if not _touche_ and _tire > 0.5:
					var q := Geometry3D.get_closest_point_to_segment(h.global_position + Vector3.UP * 0.55, global_position + Vector3.UP * 0.45, p)
					if q.distance_to(h.global_position + Vector3.UP * 0.55) < 0.55 and h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and h.blesser(global_position): _touche_ = true
				if t > 0.45: _va("rode"); _tire = 0.0; Betes.premiere("vu_cameleon", "Quelque chose a la couleur du sol... et une langue ! Peins par terre, juste là : on verra bien.", 5.5)
			"saute": if t > 0.7: _va("rode")
			"tremble":
				vit = 0.0; _tasse_but = 1.1 + 0.12 * sin(t * 40.0); hum = 0.4
				_teinte = Trace.TEINTES[TOUTES[int(t * 14.0) % 6]]; peau.teint(_teinte)
				corps.position = Vector3(sin(t * 71.0), 0, cos(t * 83.0)) * 0.05
				if t > 1.1: _arlequin(true); return
		if mode != "tremble":
			var but: Color = Trace.TEINTES[couleur] if couleur != "" else _fond
			_teinte = _teinte.lerp(but, 1.0 - exp(-7.0 * dt)); peau.teint(_teinte)
		_se_cache(_vu > 0.0 or mode in ["vise", "langue", "tremble", "saute"])
		peau.dort = false
		peau.mine("humeur", hum)
		_membres(pas)
		avance(dt, true)
		if is_queued_for_deletion() or process_mode == PROCESS_MODE_DISABLED or mode == "tremble": return
		if sur_la_tete(): h.rebond(); _surpris()
	func _se_cache(montre: bool) -> void:                     # sans trait et sans regard, c'est un bout de sol
		if _montre != int(montre):
			_montre = int(montre)
			for m in peau.matieres: if m.next_pass is ShaderMaterial: _trait(m, 0.0 if montre else 1.0)
		if not montre: peau.mine("ouvert", 0.06)
	func _trait(m: ShaderMaterial, p: float) -> void:
		if not m.next_pass.resource_local_to_scene: m.next_pass = m.next_pass.duplicate(); m.next_pass.resource_local_to_scene = true
		m.next_pass.set_shader_parameter("pres", p)
	func _membres(pas: float) -> void:
		pattes(["patteAG", "patteAD", "patteBD", "patteBG"], pas, 0.6)
		peau.os["queue0"].rotation = Vector3(0, 0.18 * sin(age * 1.7), 0); peau.os["queue1"].rotation = Vector3(0.10 * sin(age * 2.1), 0, 0)
		peau.os["tete"].rotation = Vector3(0, 0.12 * sin(age * 0.9), 0)
		langue.visible = _tire > 0.05
		if langue.visible: _tige.scale = Vector3(1, _tire, 1); _tige.position.z = _tire * 0.5; _bout.position.z = _tire
	func _surpris() -> void: _va("saute"); _vu = 3.0; vy = 6.5; vit = 0.0; _tasse = 0.6; Jeu.son("saut", 1.8, 0.6)
	func frappe(genre: String, h) -> void:                    # un coup de pinceau chargé le teint aussi
		if mode in ["tremble", "arlequin"]: return
		_surpris()
		_recul = Vector3(-d.x, 0, -d.z).normalized() * 5.0
		if genre == "coup" and h.couleur != "" and Jeu.fait("vu_cameleon"): Betes.premiere("cameleon_coup", "Il saute, mais il s'en moque : c'est du carton. C'est le sol qu'il regarde.", 4.0)
	func _toutes() -> void:
		_va("tremble"); _vu = 9.0
		remove_from_group("frappable")
		Jeu.son("miroir", 0.8, 0.8)
	func _arlequin(fete: bool) -> void:                       # deux couleurs contraires : il les a toutes, et il les garde
		_va("arlequin")
		if is_in_group("frappable"): remove_from_group("frappable")
		remove_from_group("ennemis")
		corps.position = Vector3.ZERO
		_se_cache(true); peau.mine("ouvert", 1.0)
		if not fete: return
		Jeu.faire("cameleon_%d" % id); Jeu.faire("cameleon_ami")
		Objets.Lueur.sur(monde, global_position, Color("ffffff"), 2.6)
		for k in TOUTES: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Trace.TEINTES[k], 8, 5.0, 0.12)
		Jeu.son("cadeau")
		vy = 8.0
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 6)
		Jeu.message.emit("Deux couleurs contraires, et il les a toutes ! Il les garde. Il n'a plus envie de se cacher.", 5.5)
		Jeu.sauver()
	func _fete(dt: float, _h: Heros) -> void:                 # il se promène, et la couleur court sur lui
		_tasse_but = 1.0
		_tour += dt * 0.55
		var i := int(_tour) % 6
		_teinte = (Trace.TEINTES[TOUTES[i]] as Color).lerp(Trace.TEINTES[TOUTES[(i + 1) % 6]], smoothstep(0.3, 1.0, fmod(_tour, 1.0)))
		peau.teint(_teinte)
		_tire = 0.0
		if plat.length() < 3.5 and absf(d.y) < 1.5: vit = 0.0; cap = rotate_toward(cap, atan2(plat.x, plat.z), 5.0 * dt)
		else: flane(dt, 1.3, 4.0)
		peau.mine("humeur", 0.7); peau.mine("sourire", 0.9)
		_membres(vit * 7.0)
		avance(dt, true)
	func tombe() -> void: global_position = depart + Vector3.UP * 0.4; vy = 0.0; reset_physics_interpolation()
