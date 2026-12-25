class_name Veille
# La veille (docs/debut.md) : les croquis gris de Garance, que la couleur réveille ; sa grande palette dans l'herbe ; ses deux bêtises ;
# une silhouette noire qui regarde, et une petite lumière sur sa toile. Après la nuit, chaque bête attend qu'on retrouve sa couleur.

const SIX := ["grenouille", "canard", "papillon", "escargot", "moulinet", "cerfvolant"]
const SIENS := ["g_papillon", "g_moulinet", "g_grenouille"]        # ceux que Garance réveille elle-même
const ACCORDS := {"jaune": ["jaune", "jaune"], "vert": ["vert", "verte"], "bleu": ["bleu", "bleue"], "violet": ["violet", "violette"], "rouge": ["rouge", "rouge"], "orange": ["orange", "orange"]}
const PHRASES := {"grenouille": "Une grenouille %s ! Quand tu sautes, elle saute.", "canard": "Un canard %s. Il te suit, maintenant. C'est comme ça, les canards.",
	"papillon": "Un papillon %s ! Reste sans bouger : il viendra peut-être se poser.", "escargot": "Un escargot %s. Il laisse sa couleur derrière lui, sans se presser.",
	"moulinet": "Un moulinet %s ! Cours autour, pour voir.", "cerfvolant": "Un cerf-volant %s ! Le voilà parti."}
const FILLES := ["grenouille"]
const MIENS := {"grenouille": "ta grenouille", "canard": "ton canard", "papillon": "ton papillon", "escargot": "ton escargot", "moulinet": "ton moulinet", "cerfvolant": "ton cerf-volant", "mouton": "le mouton", "tomates": "les tomates"}
# les bêtises de Garance : [la mauvaise couleur, ce qu'on remarque, ce qu'elle répond à chaque couleur]
const BETISES := {
	"tomates": ["bleu", "Des tomates bleues ? Elles grelottent ! Garance a dû se tromper de pot.",
		{"jaune": "Des citrons, maintenant ?", "vert": "Pas mûres !", "bleu": "Elles ont toujours froid.", "violet": "Des aubergines, alors.", "orange": "Des mandarines ! Presque.", "rouge": "Ah ! Des TOMATES. Je cherchais ce que c'était."}],
	"mouton": ["vert", "Un mouton vert. Il se prend pour de l'herbe : il essaie de se brouter.",
		{"jaune": "Un mouton de paille !", "vert": "Le pauvre, il a encore faim de lui.", "bleu": "Oh. On dirait un nuage.", "violet": "Très chic. Il le sait, en plus.", "orange": "Un abricot à pattes !", "rouge": "Tout rouge ! Il a couru ?"}]}

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"eveille": return Eveille.new(monde, o)
		"palette_garance": return Palette.new(monde)
		"guet": return Guet.new(monde)
		"veille": return Fil.new(monde)
	return null

static func eveilles(monde) -> Array: return monde.lieu.get_children().filter(func(x): return x is Eveille)
static func reveilles() -> int: return SIX.filter(func(q): return Jeu.partie["eveilles"].has(q)).size()
static func chez_garance() -> int: return SIENS.filter(func(q): return Jeu.partie["eveilles"].has(q)).size()
static func teinte(k: String) -> Color: return Trace.TEINTES[k]

# le pinceau passe : un croquis tout près prend la couleur ; une bête déjà réveillée en change si l'on commence un trait devant elle
static func peint(monde, ou: Vector3, k: String, debut: bool) -> bool:
	for x in monde.get_tree().get_nodes_in_group("eveillables"):
		if monde.lieu.is_ancestor_of(x) and x.couleur_de_pinceau(ou, k, debut): return true
	return false
static func devant(monde, p: Vector3) -> Eveille:                     # un croquis gris, à portée de pinceau
	for x in monde.get_tree().get_nodes_in_group("eveillables"):
		if not x.vif and x.couleur == "" and monde.lieu.is_ancestor_of(x) and x.a_portee(p, 1.9): return x
	return null

# une couleur revient : si l'une de ses bêtes l'attendait, Plume s'en souvient
static func rappel(k: String) -> void:
	for q in SIX + ["mouton", "tomates"]:
		if Jeu.partie["eveilles"].get(q, "") == k and not Jeu.fait("rappel_" + k):
			Jeu.faire("rappel_" + k)
			var pl: bool = q == "tomates"
			Jeu.message.emit("Plume : « Du %s ! Au Jardin, %s n'%s pas %s ? »" % [k, MIENS[q], "étaient" if pl else "était", ACCORDS[k][1 if pl or q in FILLES else 0] + ("s" if pl and k != "orange" else "")], 5.0)
			return

# ------------------------------------------------------------------ une bête : d'abord une feuille de papier, puis quelqu'un
class Eveille extends Node3D:
	const PLAT := 0.10
	const RAYON := {"grenouille": 0.34, "canard": 0.30, "escargot": 0.30, "mouton": 0.42}      # (elles se poussent, plutôt que de se laisser traverser)
	var monde
	var o: Dictionary
	var qui: String                    # le modèle
	var cle: String                    # son nom dans la partie
	var corps: Corps
	var couleur := ""
	var vif := false
	var dort := false                  # (la nuit, avant que tout s'éteigne)
	var maison: Vector3
	var angle0 := 0.0
	var age := randf() * 6.0
	var betise := false
	var mur: StaticBody3D
	var fil: MeshInstance3D            # la ficelle du cerf-volant
	var _t := 0.0                      # ce qu'elle est en train de faire
	var _de := Vector3.ZERO
	var _a := Vector3.ZERO
	var _pose_t := 0.0                 # depuis quand Ocre ne bouge plus
	var _haut := 0.0
	var _angle := 0.0
	var _reste := 0.0
	var _coin := 3.0
	var _marche := 0.0
	var _vu := false
	func _init(w, d: Dictionary) -> void:
		monde = w; o = d; qui = d["qui"]; cle = d.get("cle", d["qui"]); betise = Veille.BETISES.has(qui)
	func _ready() -> void:
		add_to_group("eveillables")
		if Jeu.fait("nuit") and o.has("nuit"): position = Vector3(o["nuit"][0], o["nuit"][1], o["nuit"][2])
		maison = position; angle0 = rotation.y; _angle = angle0; _a = position; _de = position
		couleur = Jeu.partie["eveilles"].get(cle, "")
		if betise and couleur == "": couleur = Veille.BETISES[qui][0]
		vif = couleur != "" and (Jeu.veille() or Jeu.a_couleur(couleur) and Jeu.fait("revu_" + cle))
		if qui == "papillon": scale = Vector3.ONE * 0.70
		corps = Corps.new("v_" + qui, true)
		add_child(corps)
		if vif: _vivant()
		else: _feuille()
		if qui in ["moulinet", "tomates", "cerfvolant"] or not vif: _solide(0.30 if qui != "tomates" else 0.36)
	func _solide(r: float) -> void:
		if mur: return
		mur = StaticBody3D.new()
		var c := CollisionShape3D.new(); var f := CylinderShape3D.new()
		f.radius = r if vif or qui == "tomates" else 0.16; f.height = 1.0
		if qui == "moulinet": f.radius = 0.10
		c.shape = f; c.position.y = 0.5
		mur.add_child(c); add_child(mur)
	func _feuille() -> void:                      # un dessin au crayon, plat comme une feuille
		corps.scale = Vector3(1, 1, PLAT)
		corps.position = Vector3(0, 0.46 if qui == "cerfvolant" else 0.0, 0)
		corps.regle("vivant", -1.0)
		corps.mine("ouvert", 1.0); corps.mine("sourire", 0.3)
	func _vivant() -> void:
		corps.scale = Vector3.ONE
		corps.teint(Veille.teinte(couleur)); corps.regle("vivant", 1.0)
		corps.mine("sourire", 1.0)
		if qui == "cerfvolant": _ficelle()
		if mur and RAYON.has(qui) or mur and qui == "papillon": mur.queue_free(); mur = null
	func _ficelle() -> void:
		if fil: return
		fil = Formes.pose(self, Formes.cylindre(0.012, 0.012, 1.0, 6), Formes.matiere(Color("6b5668"), 0.0, false))
		fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func a_portee(p: Vector3, r: float) -> bool: return Vector2(p.x - global_position.x, p.z - global_position.z).length() < r and absf(p.y - global_position.y) < 1.7
	func couleur_de_pinceau(ou: Vector3, k: String, debut: bool) -> bool:
		if k == couleur and (vif or betise) or dort or k in ["ocre", "eau"]: return false
		if vif: if not debut or not a_portee(ou if qui != "cerfvolant" else Vector3(ou.x, maison.y, ou.z), 1.35): return false
		if not a_portee(ou, 1.75): return false
		prend(k)
		return true
	func prend(k: String, par_garance := false) -> void:
		var nouveau := not vif
		couleur = k
		Jeu.partie["eveilles"][cle] = k
		if Jeu.fait("nuit"): Jeu.faire("revu_" + cle)
		eveille(nouveau)
		if betise: Jeu.message.emit("Garance, de loin : « %s »" % Veille.BETISES[qui][2][k] if Jeu.veille() else "Plume : « %s »" % Veille.BETISES[qui][2][k], 3.0)
		elif par_garance: pass
		elif nouveau: Jeu.message.emit(Veille.PHRASES[qui] % Veille.ACCORDS[k][1 if qui in Veille.FILLES else 0], 3.6)
		Jeu.sauver()
	func eveille(nouveau: bool) -> void:
		vif = true
		_vivant()
		Formes.particules(monde.lieu, corps.global_position + Vector3.UP * 0.5, Veille.teinte(couleur), 26 if nouveau else 14, 5.0, 0.13)
		Jeu.son("splotch", 1.35, 0.7)
		if nouveau: Jeu.son("vermillon", 1.3, 0.6)
		_crie(0.25 if nouveau else 0.1)
		corps.mine("sourire", 1.3)
		if Jeu.vite: return
		if nouveau: corps.scale = Vector3(1, 1, PLAT)
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3(0.8, 1.18, 1.3) if nouveau else Vector3(1.2, 0.78, 1.2), 0.15)
		tw.tween_property(corps, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func _crie(dans := 0.0) -> void:
		var s: String = {"grenouille": "coa", "canard": "coin", "mouton": "bele"}.get(qui, "")
		if s == "": return
		if dans > 0.0: get_tree().create_timer(dans).timeout.connect(func(): if is_instance_valid(self): Jeu.son(s, randf_range(0.94, 1.08)))
		else: Jeu.son(s, randf_range(0.94, 1.08), clampf(1.25 - global_position.distance_to(monde.heros.global_position) / 16.0, 0.0, 0.8))
	func eteint() -> void:                        # la nuit : la bête redevient une feuille
		if not vif: return
		vif = false; dort = false
		Jeu.son("froisse", randf_range(1.1, 1.4), 0.7)
		if fil: fil.queue_free(); fil = null
		Formes.particules(monde.lieu, corps.global_position + Vector3.UP * 0.4, Color("f4f1ea"), 12, 2.4, 0.09, 0.8)
		if Jeu.vite: _feuille(); return
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3(1.12, 1.06, 0.55), 0.18)
		tw.tween_callback(func(): corps.regle("vivant", -1.0); corps.mine("ouvert", 1.0))
		tw.tween_property(corps, "scale", Vector3(1, 1, PLAT), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(corps, "position", Vector3.ZERO, 0.28)
		tw.tween_property(corps, "rotation", Vector3(-0.16, corps.rotation.y, 0.05), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	func au_lit(p: Vector3, a: float) -> void:
		position = p; rotation.y = a; _angle = a; _a = p; _de = p; dort = true
		corps.position = Vector3.ZERO; corps.rotation = Vector3.ZERO; corps.scale = Vector3.ONE
		corps.mine("ouvert", 0.0); corps.mine("sourire", 0.6)
		if fil: fil.visible = false

	func _physics_process(dt: float) -> void:
		age += dt
		corps.vit(dt)
		var h = monde.heros
		var d: Vector3 = h.global_position - global_position
		var loin := Vector2(d.x, d.z).length()
		if dort:                                   # elle respire
			corps.scale = Vector3(1.0 + 0.015 * sin(age * 2.0), 1.0 + 0.035 * sin(age * 2.0), 1.0 + 0.015 * sin(age * 2.0))
			if qui == "mouton": corps.os["cou"].rotation.x = 0.75
			if qui == "canard": corps.os["tete"].rotation = Vector3(0.35, 0.9, 0)
			return
		if not vif:
			if couleur != "" and Jeu.a_couleur(couleur) and loin < 9.0 and absf(d.y) < 5.0 and not monde.parle(): _retrouvee()
			return
		if betise and not _vu and loin < 4.5 and Jeu.veille() and not monde.histoire.scene:
			_vu = true
			if not Jeu.fait("vu_" + cle): Jeu.faire("vu_" + cle); Jeu.message.emit(Veille.BETISES[qui][1], 3.6)
		if loin > 60.0 and qui != "canard": return
		_pose_t = _pose_t + dt if h.v < 0.5 and h.etat == Heros.E.SOL else 0.0
		match qui:
			"grenouille": _grenouille(dt, h, d, loin)
			"canard": _canard(dt, h, d, loin)
			"papillon": _papillon(dt, h, loin)
			"escargot": _escargot(dt)
			"moulinet": corps.os["helice"].rotation.z -= dt * (1.6 + 1.5 * _vent(h, loin, dt)); corps.os["coeur"].rotation.z = 0.10 * sin(age * 1.7)
			"cerfvolant": _cerfvolant(dt)
			"tomates": _tomates()
			"mouton": _mouton(dt, h, loin)
		if RAYON.has(qui): _s_ecarte(h, d, loin)
	func _retrouvee() -> void:                    # sa couleur est revenue : elle aussi
		Jeu.faire("revu_" + cle)
		eveille(true)
		if cle in Veille.SIX or betise: Jeu.message.emit("Plume : « %s ! Exactement comme tu l%s. »" % [Veille.MIENS[qui].substr(0, 1).to_upper() + Veille.MIENS[qui].substr(1), "es avais peintes" if qui == "tomates" else "'avais peinte" if qui in Veille.FILLES else "'avais peint"], 4.0)
	func _sol(p: Vector3, haut := 1.4, bas := 1.6) -> float:       # la hauteur du sol, ou NAN
		var r: Dictionary = monde.heros._rayon(p + Vector3.UP * haut, p + Vector3.DOWN * bas)
		return r.position.y if not r.is_empty() and r.normal.y > 0.6 else NAN
	func _s_ecarte(h, d: Vector3, loin: float) -> void:
		var r: float = RAYON[qui] + 0.36
		if loin > r or absf(d.y) > 0.9 or qui == "grenouille" and _t > 0.0: return
		var p: Vector3 = global_position - Vector3(d.x, 0, d.z).normalized() * (r - loin) if loin > 0.02 else global_position + h.avant() * 0.1
		var y := _sol(p)
		if not is_nan(y): global_position = Vector3(p.x, y, p.z)
	func _tourne(vers: float, dt: float, vite := 7.0) -> void:
		_angle = lerp_angle(_angle, vers, minf(1.0, vite * dt)); rotation = Vector3(0, _angle, 0)
	# --- la grenouille : elle bondit autour de chez elle, et quand Ocre saute, elle saute
	func _grenouille(dt: float, h, d: Vector3, loin: float) -> void:
		if _t > 0.0:
			var T := 0.5
			_t = maxf(0.0, _t - dt)
			var k := 1.0 - _t / T
			global_position = _de.lerp(_a, k) + Vector3.UP * _haut * 4.0 * k * (1.0 - k)
			for c in ["G", "D"]: corps.os["cuisse" + c].rotation.x = 1.0 * sin(PI * k); corps.os["bras" + c].rotation.x = -0.9 * sin(PI * k)
			corps.scale = Vector3(1.0 - 0.10 * sin(PI * k), 1.0 + 0.16 * sin(PI * k), 1.0)
			if _t == 0.0:
				corps.scale = Vector3(1.14, 0.80, 1.14); create_tween().tween_property(corps, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_reste = randf_range(0.8, 2.4)
			return
		_reste -= dt
		var imite: bool = h.etat == Heros.E.AIR and h.vy > 4.0 and loin < 7.0
		if not imite and _reste > 0.0: _tourne(atan2(d.x, d.z) if loin < 7.0 else _angle, dt, 4.0); return
		for i in 6:
			var a := randf() * TAU
			var p := global_position if imite else maison + Vector3(cos(a), 0, sin(a)) * randf_range(0.6, 3.0)
			var y := _sol(p)
			if is_nan(y) or absf(y - global_position.y) > 0.7 or monde.eau_a(p) > y: continue
			_de = global_position; _a = Vector3(p.x, y, p.z); _t = 0.5; _haut = 1.5 if imite else 0.7
			if not imite: rotation.y = atan2(_a.x - _de.x, _a.z - _de.z); _angle = rotation.y
			if loin < 12.0 and (imite or randf() < 0.4): _crie()
			return
		_reste = 0.6
	# --- le canard : il suit Ocre partout où il peut ; sinon il l'attend, et il le dit
	func _canard(dt: float, h, d: Vector3, loin: float) -> void:
		var vite := 0.0
		var p := global_position
		if loin > 1.9 and loin < 60.0:
			vite = clampf((loin - 1.4) * 2.4, 1.2, 9.0)
			var bon := false
			for a in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var v := Vector3(d.x, 0, d.z).normalized().rotated(Vector3.UP, a)
				var q := p + v * vite * dt
				if not h._rayon(p + Vector3.UP * 0.45, p + Vector3.UP * 0.45 + v * 0.5).is_empty(): continue
				var y := _sol(q, 0.9, 2.2)
				var e: float = monde.eau_a(q + Vector3.UP * 0.4)
				if e > -99.0 and (is_nan(y) or e > y): y = e - 0.16
				if is_nan(y) or y - p.y > 0.62 or p.y - y > 1.9: continue
				global_position = Vector3(q.x, move_toward(p.y, y, 5.0 * dt) if absf(y - p.y) < 1.0 else y, q.z)
				_tourne(atan2(v.x, v.z), dt, 9.0)
				bon = true
				break
			if not bon: vite = 0.0; _tourne(atan2(d.x, d.z), dt)
		else: _tourne(atan2(d.x, d.z), dt, 3.0)
		_marche += dt * (6.0 + vite * 2.2) if vite > 0.0 else 0.0
		var b := sin(_marche * 2.0) * minf(1.0, vite)
		corps.rotation.z = 0.16 * b; corps.position.y = 0.05 * absf(b)
		corps.os["piedG"].rotation.x = 0.8 * b; corps.os["piedD"].rotation.x = -0.8 * b
		for c in [["aileG", 1.0], ["aileD", -1.0]]: corps.os[c[0]].rotation.z = c[1] * (0.25 + 0.35 * sin(age * 22.0) if vite > 5.0 else 0.06 * sin(age * 2.0))
		corps.os["tete"].rotation = Vector3(-0.35 if d.y > 1.5 else 0.05 * sin(age * 1.3), 0.0, 0.0)
		corps.os["queue"].rotation.y = 0.35 * sin(age * 12.0) * float(vite == 0.0 and fmod(age, 4.0) < 0.6)
		_coin -= dt
		if _coin < 0.0 and loin < 16.0: _coin = randf_range(5.0, 11.0); _crie()
	# --- le papillon : il tourne autour des fleurs, et se pose sur la tête de qui ne bouge plus
	func _papillon(dt: float, h, loin: float) -> void:
		var pose_: bool = _pose_t > 2.2 and loin < 15.0 and cle == "papillon" and not monde.histoire.scene
		var but := maison + Vector3(1.7 * sin(age * 0.71), 1.15 + 0.45 * sin(age * 1.9), 1.7 * sin(age * 0.53 + 1.0))
		if pose_: but = h.global_position + Vector3(0, 1.36, 0)
		var v := but - global_position
		global_position += v * minf(1.0, dt * (2.6 if pose_ else 1.8))
		var pret := pose_ and v.length() < 0.12
		if v.length() > 0.05 and not pret: _tourne(atan2(v.x, v.z), dt, 4.0)
		var a := 0.35 + 0.75 * sin(age * 3.0) if pret else 0.15 + 0.95 * sin(age * 17.0)
		corps.os["aileG"].rotation.y = -a; corps.os["aileD"].rotation.y = a
		corps.position.y = 0.0 if pret else 0.05 * sin(age * 17.0)
	# --- l'escargot : un tout petit tour, et sa couleur derrière lui
	func _escargot(dt: float) -> void:
		var r := 1.9
		_t += dt * 0.11 / r
		var p := maison + Vector3(sin(_t) * r, 0, (1.0 - cos(_t)) * r).rotated(Vector3.UP, angle0 - PI / 2)
		var av := p - global_position
		var y := _sol(p, 0.6, 0.9)
		if not is_nan(y): p.y = y
		global_position = p
		if av.length() > 0.0001: _tourne(atan2(av.x, av.z), dt, 2.0)
		corps.scale = Vector3(1.0, 1.0, 1.0 + 0.05 * sin(age * 3.0))
		corps.os["coquille"].rotation.z = 0.05 * sin(age * 1.5)
		_reste += 0.11 * dt
		if _reste > 0.18 and monde.trace: _reste = 0.0; monde.trace.pose_pure(global_position - Basis(Vector3.UP, _angle).z * 0.4, couleur, 0.20)
	func _vent(h, loin: float, dt: float) -> float:
		_marche = lerpf(_marche, h.v if loin < 6.0 else 0.0, minf(1.0, dt * 1.6))
		return _marche
	# --- le cerf-volant : il monte, et il tire sur sa ficelle
	func _cerfvolant(dt: float) -> void:
		_haut = move_toward(_haut, 6.4, dt * 2.6)
		var k := _haut / 6.4
		corps.position = Vector3(1.6 * k + 0.9 * k * sin(age * 0.6), 0.5 + _haut + 0.5 * k * sin(age * 1.1), -1.2 * k + 0.7 * k * cos(age * 0.45))
		corps.rotation = Vector3(-0.35 * k, 0.4 * sin(age * 0.5) * k, 0.22 * sin(age * 0.9) * k)
		for i in 3: corps.os["q%d" % (i + 1)].rotation.z = 0.5 * sin(age * 2.6 - i * 0.9)
		if fil == null: return
		var a := Vector3(0, 0.06, 0); var b := corps.position + corps.basis * Vector3(0, 0.62, -0.03)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		fil.transform = Transform3D(Basis(x, y * a.distance_to(b), x.cross(y)), (a + b) / 2)
	func _tomates() -> void:
		var froid := couleur == "bleu"
		corps.position.x = 0.012 * sin(age * 46.0) if froid else 0.0
		corps.os["tige"].rotation.z = 0.03 * sin(age * 1.4)
		corps.os["tomate"].rotation = Vector3(0, 0, 0.05 * sin(age * 31.0) if froid else 0.10 * sin(age * 1.8))
		corps.mine("humeur", -1.0 if froid else 0.0); corps.mine("sourire", -0.4 if froid else 1.2 if couleur == "rouge" else 0.8)
	func _mouton(dt: float, h, loin: float) -> void:
		_reste -= dt
		var cou = corps.os["cou"]; var tete = corps.os["tete"]
		if couleur == "vert":                       # il tourne après son propre dos
			var k := 0.5 + 0.5 * sin(age * 0.8)
			cou.rotation = cou.rotation.lerp(Vector3(0.1, 1.25, 0.0), minf(1.0, 3.0 * dt)); tete.rotation = Vector3(0.15 + 0.10 * sin(age * 9.0) * k, 0.9, 0)
			rotation.y += dt * 0.7 * k; _angle = rotation.y
			_pas(dt, 0.5 * k)
			return
		cou.rotation = cou.rotation.lerp(Vector3(0.95 if _reste > 0.0 and loin > 3.0 else 0.0, 0, 0), minf(1.0, 3.0 * dt))
		tete.rotation = Vector3(0.12 * sin(age * 7.0) if _reste > 0.0 and loin > 3.0 else 0.0, 0, 0)
		if _reste > 0.0: _pas(dt, 0.0); return
		var v := Vector3(_a.x - global_position.x, 0, _a.z - global_position.z)
		if v.length() < 0.15 or _reste < -6.0:
			_reste = randf_range(2.5, 6.0)
			var a := randf() * TAU
			_a = maison + Vector3(cos(a), 0, sin(a)) * randf_range(0.8, 3.0)
			if loin < 12.0 and randf() < 0.4: _crie()
			return
		var p := global_position + v.normalized() * 0.8 * dt
		var y := _sol(p)
		if is_nan(y) or absf(y - global_position.y) > 0.5: _a = maison; _reste = 0.0; return
		global_position = Vector3(p.x, y, p.z)
		_tourne(atan2(v.x, v.z), dt, 3.0); _pas(dt, 1.0)
	func _pas(dt: float, k: float) -> void:
		_marche += dt * 9.0 * k
		for c in [["avG", 0.0], ["arD", 0.0], ["avD", PI], ["arG", PI]]: corps.os[c[0]].rotation.x = 0.45 * k * sin(_marche + c[1])

# ------------------------------------------------------------------ la grande palette, dans l'herbe : une flaque remplit tout, et donne sa couleur
class Palette extends StaticBody3D:
	const FLAQUES := {"jaune": Vector2(-2.132, 0.276), "vert": Vector2(-2.022, -0.901), "bleu": Vector2(-0.772, -1.627), "violet": Vector2(0.790, -1.422), "rouge": Vector2(1.631, -0.422), "orange": Vector2(1.194, 0.712)}      # (outils/personnages.py, palette_garance)
	var monde
	var corps := Corps.new("palette_garance", true)
	var dessus := ""
	var pas := 0                       # les pieds pleins de peinture : encore quelques traces
	var _k := ""
	var _ou := Vector3.ZERO
	var _cote := 1.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_child(corps)
		var c := CollisionShape3D.new(); var f := ConvexPolygonShape3D.new()
		var p := PackedVector3Array()
		for i in 20:
			var a := TAU * i / 20
			p.append(Vector3(cos(a) * 3.15 + 0.1, -0.06, sin(a) * 2.45)); p.append(Vector3(cos(a) * 2.75 + 0.1, 0.075, sin(a) * 2.10))
		f.points = p; c.shape = f
		add_child(c)
		if Jeu.veille() and not Jeu.fait("palette_pretee"): _la(false)
	func _la(v: bool) -> void:
		visible = v; collision_layer = 1 if v else 0
	func pose() -> void:                          # elle la couche dans l'herbe
		if visible: return
		_la(true)
		Jeu.son("splotch", 0.8); Jeu.son("pli", 0.7)
		for k in FLAQUES: Formes.particules(monde.lieu, global_transform * Vector3(FLAQUES[k].x, 0.2, FLAQUES[k].y), Veille.teinte(k), 10, 4.0, 0.12, 0.7, true)
		if Jeu.vite: return
		corps.scale = Vector3(0.5, 3.0, 0.5)
		create_tween().tween_property(corps, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func _physics_process(_dt: float) -> void:
		if not visible: return
		var h = monde.heros
		var l: Vector3 = global_transform.affine_inverse() * h.global_position
		var k := ""
		if absf(l.y) < 0.6 and h.etat in [Heros.E.SOL, Heros.E.BAS]:
			for q in FLAQUES: if FLAQUES[q].distance_to(Vector2(l.x, l.z)) < 0.68: k = q
		if k != dessus:
			dessus = k
			if k != "": _trempe(k, h)
		if pas > 0 and h.etat == Heros.E.SOL and dessus == "" and h.global_position.distance_to(_ou) > 0.62:
			_ou = h.global_position; _cote = -_cote; pas -= 1
			monde.trace.pose_pure(h.global_position + h.avant().cross(Vector3.UP) * 0.15 * _cote, _k, 0.17)
	func _trempe(k: String, h) -> void:
		if not Jeu.couleurs_a_soi().has(k):
			Jeu.son("goutte", 0.7, 0.4)
			return
		for q in Jeu.pots_a_soi(): Jeu.verser(q, Jeu.pot_plein())
		h.couleur = k
		_k = k; _ou = h.global_position
		pas = 0 if Duel.en_cours else 9
		Jeu.son("splotch", 1.15, 0.8)
		Formes.particules(monde.lieu, h.global_position + Vector3.UP * 0.15, Veille.teinte(k), 18, 4.0, 0.12, 0.6)
		Jeu.compte_change.emit()

# ------------------------------------------------------------------ le fil de la veille : les petits conseils, et Garance qui peint ses croquis à elle, de loin
class Fil extends Node3D:
	var monde
	var t := 0.0
	var _dit := false
	func _init(w) -> void: monde = w
	func _process(dt: float) -> void:
		if not Jeu.veille(): queue_free(); return
		if monde.histoire.scene or monde.occupe or not Jeu.fait("mission"): return
		t += dt
		if not _dit and t > 14.0 and Veille.reveilles() == 0 and not Jeu.couleurs_a_soi().is_empty():
			_dit = true
			Jeu.message.emit("Et ces croquis gris, un peu partout ? Approche, et peins-les, pour voir.", 4.5)
		if Jeu.fait("palette_pretee") and t > 1.6:
			var k := Veille.chez_garance()
			if k < 3 and Veille.reveilles() >= 2 * k + 1: t = 0.0; _garance(k)
		if Veille.reveilles() == 6 and Jeu.fait("palette_pretee") and not Jeu.fait("jardin_eveille") and t > 4.0:
			Jeu.faire("jardin_eveille")
			Jeu.son("carillon", 1.1, 0.7)
			Jeu.message.emit("Tout le jardin est réveillé ! Quand tu auras sommeil, va le dire à Garance.", 5.5)
	func _garance(k: int) -> void:
		var g = monde.trouve("garance")
		var x: Eveille = null
		for q in Veille.eveilles(monde): if q.cle == Veille.SIENS[k]: x = q
		if g == null or x == null: return
		var co: String = ["rouge", "jaune", "violet"][k]
		var de: Vector3 = g.global_position + Vector3(0, 1.5, 0)
		var a: Vector3 = x.global_position + Vector3(0, 0.5, 0)
		g.tourne = atan2(a.x - de.x, a.z - de.z)
		var b := Formes.pose(monde.lieu, Formes.boule(0.20, 12), Formes.matiere(Veille.teinte(co), 0.4), de)
		b.visible = false
		var tw := create_tween()
		tw.tween_interval(0.4)
		tw.tween_callback(func(): b.visible = true; Jeu.son("pinceau", 0.9))
		tw.tween_method(func(u: float): b.position = de.lerp(a, u) + Vector3.UP * 7.0 * u * (1.0 - u), 0.0, 1.0, 0.85)
		tw.tween_callback(func():
			b.queue_free()
			if is_instance_valid(x): x.prend(co, true)
			Jeu.message.emit(["Garance : « Et un pour moi ! Je ne regarde même pas ! »", "Garance : « Tu vas vite. Moi aussi ! »", "Garance : « Et de trois ! Sans quitter mon tabouret. »"][k], 3.0))
		tw.tween_interval(1.2)
		tw.tween_callback(func(): if is_instance_valid(g): g.tourne = null)

# ------------------------------------------------------------------ quelqu'un regarde, de loin, et se sauve dès qu'on l'a vu
class Guet extends Node3D:
	const OU := [Vector3(-27.6, 15.1, -11.6), Vector3(32.4, 13.9, -8.2), Vector3(-55.4, 20.0, -25.6)]      # le haut de la tour, la cheminée, un îlot hors de portée
	var monde
	var corps := Corps.new("fusain", true)
	var i := -1
	var regarde := 0.0
	var t := 0.0
	var fuit := false
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_child(corps)
		visible = false
	func _process(dt: float) -> void:
		if not Jeu.veille(): queue_free(); return
		if not Jeu.fait("mission") or monde.histoire.scene or fuit: return
		t += dt
		if i < 0 or not visible:
			if t < (6.0 if i < 0 else 16.0): return
			var n := 0
			while n < 3 and Jeu.fait("guet_%d" % n): n += 1
			if n == 3: queue_free(); return
			if OU[n].distance_to(monde.heros.global_position) < 24.0: return      # (il ne vient pas quand on y est)
			i = n; t = 0.0; regarde = 0.0
			visible = true
			global_position = OU[i]
			corps.position = Vector3.ZERO
		var p: Vector3 = monde.heros.global_position
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(p.x - global_position.x, p.z - global_position.z), minf(1.0, 4.0 * dt))
		corps.vit(dt)
		var c: Camera3D = monde.cam.oeil
		var v: Vector3 = global_position + Vector3.UP * 0.8 - c.global_position
		if (-c.global_basis.z).dot(v.normalized()) > 0.975 and v.length() < 75.0 and monde.heros._rayon(c.global_position, global_position + Vector3.UP * 0.9).is_empty(): regarde += dt
		if regarde > 1.5 or global_position.distance_to(p) < 13.0 or Vector2(p.x - global_position.x, p.z - global_position.z).length() < 6.0 and p.y > global_position.y - 7.0: _file()
	func _file() -> void:                         # un petit bond, et il n'y a plus personne
		fuit = true
		Jeu.faire("guet_%d" % i)
		if regarde > 0.6 and not Jeu.fait("vu_silhouette"): Jeu.faire("vu_silhouette")
		Jeu.son("elan", 1.5, 0.35)
		var dos: Vector3 = global_position - monde.heros.global_position; dos.y = 0.0; dos = dos.normalized()
		var tw := create_tween()
		tw.tween_method(func(k: float): corps.position = dos * 1.5 * k + Vector3.UP * (3.6 * k * (1.0 - k) - 0.9 * k * k), 0.0, 1.0, 0.05 if Jeu.vite else 0.55)
		tw.tween_callback(func():
			Formes.particules(monde.lieu, corps.global_position + Vector3.UP * 0.6, Color("2b2730"), 16, 3.0, 0.13, 0.9, true)
			visible = false; fuit = false; t = 0.0)

# ------------------------------------------------------------------ sur la toile de Garance, en haut du clocher : la Lanterne du bourg (le bourg est DANS la peinture)
class LanternePeinte extends Node3D:
	static var ici: LanternePeinte
	var m := ShaderMaterial.new()
	var force := 1.0
	var age := 0.0
	func _ready() -> void:
		ici = self
		position = Vector3(1.34, 0.66, 0.10)                       # (toile_vide.png : le haut du clocher)
		m.shader = preload("res://shaders/halo.gdshader")
		var q := QuadMesh.new(); q.size = Vector2(0.95, 0.95)
		var x := Formes.pose(self, q, m)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(dt: float) -> void:
		age += dt
		m.set_shader_parameter("force", force * (0.80 + 0.20 * sin(age * 2.1) * sin(age * 0.7)))
	func s_eteint() -> void:
		var tw := create_tween()
		tw.tween_property(self, "force", 1.6, 0.15); tw.tween_property(self, "force", 0.0, 0.7)

# ------------------------------------------------------------------ la nuit : elles viennent dormir autour de lui, puis s'éteignent, une par une
const AU_LIT := {"canard": [Vector3(-1.62, 0, 0.62), 0.9], "grenouille": [Vector3(-1.25, 0, -1.35), 0.5], "papillon": [Vector3(0.35, 0.02, -1.45), 0.2], "mouton": [Vector3(-2.75, 0, -0.75), 1.1]}
static func se_couchent(monde) -> void:
	for x in eveilles(monde):
		if x.vif and AU_LIT.has(x.cle):
			var p: Vector3 = Ouverture.LIT + AU_LIT[x.cle][0]
			var y: float = x._sol(p)
			x.au_lit(Vector3(p.x, y if not is_nan(y) else 0.0, p.z), AU_LIT[x.cle][1])
		elif x.vif: x.dort = x.qui not in ["moulinet", "cerfvolant"]
static func s_eteignent(monde) -> void:                    # (ouverture.gd : pendant que la caméra tourne autour d'Ocre)
	var t := {"tomates": 1.4, "g_papillon": 1.6, "g_grenouille": 1.9, "g_moulinet": 2.1, "moulinet": 2.3, "cerfvolant": 2.5, "escargot": 2.7, "mouton": 3.0, "grenouille": 3.9, "papillon": 4.7, "canard": 6.4}
	for x in eveilles(monde):
		if not x.vif: continue
		var e: Eveille = x
		if e.cle == "canard":                             # lui se réveille : il regarde Ocre
			monde.get_tree().create_timer(0.02 if Jeu.vite else 5.1).timeout.connect(func():
				if not is_instance_valid(e) or not e.vif: return
				e.corps.mine("ouvert", 1.0); e.corps.os["tete"].rotation = Vector3.ZERO; e.rotation.y = atan2(1.62, -0.62)
				Jeu.son("coin", 1.15, 0.8))
		monde.get_tree().create_timer(0.04 if Jeu.vite else t.get(e.cle, 2.0)).timeout.connect(func(): if is_instance_valid(e): e.eteint())
static func bonne_nuit(monde) -> void:                     # tout ce qui était à elle s'en va : la peinture dans les bocaux, et celle du sol
	for x in eveilles(monde): if x.betise and not Jeu.partie["eveilles"].has(x.cle): Jeu.partie["eveilles"][x.cle] = x.couleur
	for k in Jeu.POTS: Jeu.partie["pots"][k] = 0.0
	monde.heros.couleur = ""
	monde.trace.oublier_ici()
