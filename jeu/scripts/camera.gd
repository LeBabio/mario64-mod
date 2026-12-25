extends Node3D
# La caméra : on la tourne librement ; sinon elle se replace doucement derrière le héros quand il court.

var lacet := 0.0               # 0 : la caméra est au sud du héros et regarde vers le nord (-z)
var tangage := -0.32
var distance := 7.2
var cible: Heros
var oeil := Camera3D.new()
var dessus = null              # le milieu d'une arène : la caméra la regarde d'en haut, tout entière
var recul_dessus := 14.6       # à quelle distance, alors
var suivi_dessus := 0.24
var pente_dessus := -0.88        # plus ou moins à la verticale
var fixe = null                # captures : Transform3D imposé
var face = null                # une constellation (objets_nuit.gd) : on la regarde de face, comme un dessin au mur

var _pivot := Vector3.ZERO
var _repos := 9.0              # temps depuis le dernier geste sur la caméra
var _recul := 7.2
var _secousse := 0.0
var _recentre := 0.0
var _danse := 0.0
var _tourne := 0.0             # elle vient se placer (devant lui, quand il trouve un éclat), sans sauter
var _tourne_l := 0.0
var _tourne_t := 0.0
func tourne(l: float, tang: float, d := 0.9) -> void:
	if Jeu.vite: lacet = l; tangage = tang; return
	_tourne = d; _tourne_l = l; _tourne_t = tang; _recentre = 0.0
var _assis := 0.0
var _doux := 14.0              # la vivacité d'un recentrage
var premiere := false          # la vue à la première personne
var zoom := 0.0
var _main: Node3D              # le pinceau qu'on voit alors dans sa main
var _poil: MeshInstance3D
var _pas := 0.0
var _avance_ := Vector3.ZERO   # la caméra regarde un peu là où l'on va

const SUIVI := 1.9             # à quelle vitesse elle revient dans le dos

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	oeil.fov = 62.0
	oeil.near = 0.08
	oeil.far = 900.0
	add_child(oeil)
	oeil.make_current()
	_main = Formes.noeud(oeil, Vector3(0.40, -0.36, -0.75))
	var bois := Formes.matiere(Color("c98a52"), 0.0, false); var fer := Formes.matiere(Color("d9b45a"), 0.0, false)
	Formes.pose(_main, Formes.cylindre(0.030, 0.022, 0.55, 12), bois, Vector3(0, -0.10, 0))
	Formes.pose(_main, Formes.cylindre(0.045, 0.034, 0.10, 14), fer, Vector3(0, 0.20, 0))
	_poil = Formes.pose(_main, Formes.tour([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.075, 0.09), Vector2(0.05, 0.18), Vector2(0.0, 0.27)], 16), Formes.matiere(Color.WHITE, 0.15, false).duplicate(), Vector3(0, 0.24, 0))
	for x in _main.get_children():
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if x.material_override is ShaderMaterial and x != _poil: x.material_override.set_shader_parameter("vivant", 2.0)
	_poil.material_override.set_shader_parameter("vivant", 2.0)
	_main.visible = false

# le Reflet : l'eau traversée, le monde est à l'envers ; elle se remet à l'endroit
var _tour := 0.0
func retourne() -> void:
	if Jeu.vite or premiere or fixe != null: return
	_tour = 1.0
	if float(Jeu.reglages.get("retournement", 1.0)) < 0.5: _tour = 0.0; secoue(0.15)
func _a_l_envers(dt: float) -> void:
	if cible and cible.niveau and cible.niveau.reflet and fixe == null: global_transform.origin.y = maxf(global_transform.origin.y, 0.35)
	if _tour <= 0.0:
		if oeil.rotation != Vector3.ZERO: oeil.rotation = Vector3.ZERO
		return
	_tour = maxf(0.0, _tour - dt / 0.55)
	var k := smoothstep(0.0, 1.0, _tour)
	oeil.basis = Basis(Vector3.RIGHT, -1.5 * tangage * k) * Basis(Vector3.BACK, PI * k)

func secoue(f: float) -> void: _secousse = maxf(_secousse, f)

func derriere() -> void:
	lacet = wrapf(cible.cap + PI, -PI, PI)
	tangage = -0.32
	_pivot = cible.global_position + Vector3.UP * 1.45
	_recul = distance
	_avance_ = Vector3.ZERO
	_monte = 0.0; _decale = Vector3.ZERO
	if _dedans() and is_inside_tree():                 # on entre chez quelqu'un : elle est tout de suite à sa place
		for k in 24: _ecarte(0.05); _sous_le_plafond(distance, 0.05)
		_recul = _libre(lacet, distance, tangage + _monte)

var _jusque := 0.0
var jumelles := false            # l'œil à la longue-vue
func vise(p: Vector3, cap: float) -> void:
	changer_vue(true)
	jumelles = true
	_jusque = 0.3
	zoom = 0.0
	_pivot = p
	lacet = wrapf(cap + PI, -PI, PI)
	tangage = 0.0
	cible.controle = false
	cible.v = 0.0
	Jeu.message.emit("Tout ce qui brille reste à trouver.   « %s » : revenir" % Jeu.touche("parler"), 4.0)
var pose_a := -99                # (l'instant où l'on a quitté la longue-vue)
func repose() -> void:
	jumelles = false
	pose_a = Engine.get_physics_frames()
	cible.controle = true
	changer_vue(false)

func changer_vue(oui: bool) -> void:
	if oui == premiere: return
	premiere = oui
	_main.visible = oui
	if oui:
		lacet = wrapf(cible.cap + PI, -PI, PI)
		tangage = -0.05
	else:
		derriere()
		cible.cache = false

# par ses yeux
func _yeux(dt: float) -> void:
	if jumelles:
		cible.cache = false
		_main.visible = false
		zoom = clampf(zoom + (Input.get_action_strength("avant") - Input.get_action_strength("arriere")) * dt * 0.8, 0.0, 1.0)
		oeil.fov = lerpf(38.0, 14.0, zoom)
		oeil.position = Vector3.ZERO
		global_transform = Transform3D(Basis.from_euler(Vector3(tangage, lacet, 0)), _pivot)
		_jusque -= dt
		if _jusque < 0.0 and (Input.is_action_just_pressed("parler") or Input.is_action_just_pressed("saut") or Input.is_action_just_pressed("bas")): repose()
		return
	var haut := 0.35 if cible.etat == Heros.E.OMBRE else (0.85 if cible.etat == Heros.E.BAS else 1.30)
	var p := cible.get_global_transform_interpolated().origin
	_pivot.x = p.x; _pivot.z = p.z
	_pivot.y = lerpf(_pivot.y, p.y + haut, 1.0 - exp(-22.0 * dt)) if absf(_pivot.y - p.y - haut) < 1.5 else p.y + haut
	cible.cache = true
	zoom = move_toward(zoom, 1.0 if Input.is_action_pressed("recentrer") and cible.controle else 0.0, dt * 4.0)
	var vit := Vector2(cible.velocity.x, cible.velocity.z).length()
	_pas += vit * dt * 1.9
	var pas := clampf(vit / 6.0, 0.0, 1.0) * float(cible.is_on_floor())
	_secousse = maxf(0.0, _secousse - dt * 1.3)
	global_transform = Transform3D(Basis.from_euler(Vector3(tangage, lacet, 0)), _pivot + Vector3.UP * sin(_pas * 2.0) * 0.035 * pas)
	oeil.position = Vector3(randf() - 0.5, randf() - 0.5, 0) * _secousse * 0.2
	oeil.fov = lerpf(72.0, 22.0, smoothstep(0.0, 1.0, zoom))
	var tape := clampf(cible.coup / 0.32, 0.0, 1.0)
	var brosse := sin(Time.get_ticks_msec() * 0.016) * 0.5 if cible.peint else 0.0
	_main.visible = zoom < 0.3
	_main.position = Vector3(0.40 + sin(_pas) * 0.02 * pas - 0.35 * sin(tape * PI) + brosse * 0.12, -0.36 + absf(cos(_pas)) * 0.02 * pas - (0.10 if cible.peint else 0.0), -0.75)
	_main.rotation = Vector3(-0.35 - 0.9 * sin(tape * PI) - (0.9 if cible.peint else 0.0), 0.0, 0.42 + brosse)
	_poil.material_override.set_shader_parameter("teinte", cible.couleur_vive())

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0028 * Jeu.reglages["sensibilite"]
		lacet -= e.relative.x * s
		tangage -= e.relative.y * s * (-1.0 if Jeu.reglages["inverse_y"] else 1.0)
		_repos = 0.0
	if e is InputEventMouseButton and e.pressed:
		var cran := 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0
		if cran != 0 and cible.regle_trait(cran): return      # (pendant qu'il peint, la molette règle la largeur du trait)
		if premiere: return
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: distance = maxf(4.0, distance - 0.7)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = minf(12.0, distance + 0.7)

# passer de la vue d'en haut à la vue de dos (et l'inverse) : elle glisse, elle ne saute pas
var _en_haut := false
var _bascule := 0.0
var _avant_ := Transform3D.IDENTITY
var _en_face := false
var _garde := []                                     # l'image a tourné pendant qu'on tenait le stick : il garde son sens tant qu'on ne le lâche pas
func repere(s: Vector2) -> float:
	if _garde.is_empty(): return lacet
	if s.length() < 0.25 or absf(s.angle_to(_garde[1])) > 0.7: _garde = []; return lacet
	return _garde[0]
# ce qui s'efface devant la caméra (Ocre, Plume, un feuillage) : jusqu'à cette distance, le trait de plume ne se dessine plus (sinon il noircit chaque point du fondu)
var fondus := {"ocre": 0.0, "plume": 0.0, "feuilles": 0.0}
func fond(qui: String, d: float) -> void:
	if fondus[qui] == d: return
	fondus[qui] = d
	RenderingServer.global_shader_parameter_set("fondu", maxf(fondus["ocre"], maxf(fondus["plume"], fondus["feuilles"])))
var _efface := 0.0
func _process(dt: float) -> void:
	_efface = 0.0
	var a := global_transform
	var cap_ := lacet
	_bouge(dt)
	fond("ocre", _efface)
	var face_ := face != null and fixe == null and not premiere
	if face_ != _en_face:
		_en_face = face_
		if fixe == null and not premiere and not Jeu.vite: _bascule = 1.0; _avant_ = a
		var s := Input.get_vector("gauche", "droite", "avant", "arriere", 0.2)
		_garde = [cap_, s] if s.length() > 0.2 else []
	var haut_ := dessus != null and fixe == null and not premiere
	if haut_ != _en_haut:
		_en_haut = haut_
		if fixe == null and recul_dessus > 15.0: _bascule = 1.0; _avant_ = a
	var fixe_ := fixe != null
	if fixe_ != _fixee:
		_fixee = fixe_
		_bascule = 0.0
		if glisse and not Jeu.vite and not premiere: _passe_a(a)
	elif premiere or fixe_ and not _long: _bascule = 0.0
	if _bascule > 0.0:
		_bascule = maxf(0.0, _bascule - dt / (_duree if _long else 0.7))
		var k := smoothstep(0.0, 1.0, 1.0 - _bascule)
		var b := global_transform
		if _long:                                      # la tête reste droite : on tourne le lacet et le tangage, pas le roulis
			var ea := _avant_.basis.get_euler(); var eb := b.basis.get_euler()
			var o := _avant_.origin.lerp(b.origin, k) + Vector3.UP * _arc * 4.0 * k * (1.0 - k)
			global_transform = Transform3D(Basis.from_euler(Vector3(lerp_angle(ea.x, eb.x, k), lerp_angle(ea.y, eb.y, k), lerp_angle(ea.z, eb.z, k))), o)
		else: global_transform = _avant_.interpolate_with(b, k)
	else: _long = false
	_a_l_envers(dt)

# Au début et à la fin d'une scène, l'œil glisse d'une vue à l'autre : tout droit, ou par-dessus ce qui gêne. S'il n'y a pas de chemin, l'ancienne image s'efface doucement.
# (Les plans d'une même scène, eux, s'enchaînent comme au cinéma.)
var glisse := true
var _fixee := false
var _long := false
var _duree := 0.7
var _arc := 0.0
func en_route() -> bool: return _bascule > 0.12 and _long
func _voit(p: Vector3, q: Vector3) -> bool: return cible._rayon(p, q).is_empty()
func _passe_a(a: Transform3D) -> void:
	var ui = cible.niveau.ui
	if ui.couvert(): return                                # (derrière le rideau, personne n'a rien vu)
	var b := global_transform
	var d := a.origin.distance_to(b.origin)
	if d < 0.05 and a.basis.is_equal_approx(b.basis): return
	if d < 75.0:
		for h in ([0.0, d * 0.10, d * 0.28] if not cible.niveau.infos.get("interieur", false) else [0.0]):
			var m: Vector3 = (a.origin + b.origin) * 0.5 + Vector3.UP * h
			if not _voit(a.origin, m) or not _voit(m, b.origin): continue
			_long = true; _bascule = 1.0; _avant_ = a; _arc = h
			_duree = clampf(0.55 + d * 0.020, 0.6, 1.7)
			return
	ui.fondu()

func _entier() -> void: cible.modele.peau.pres(0.0); cible.modele.pinceau.pres(0.0)      # (une scène commence pendant que l'œil était collé à lui : il redevient entier)
func _bouge(dt: float) -> void:
	if fixe != null:
		if oeil.projection == Camera3D.PROJECTION_PERSPECTIVE: oeil.near = 0.08      # (les cartes, elles, coupent les plafonds)
		if premiere: changer_vue(false)
		if cible: cible.cache = false; _entier()
		global_transform = fixe
		oeil.transform = Transform3D.IDENTITY
		return
	if cible == null: return
	_repos += dt
	if cible.controle and not jumelles and Input.is_action_just_pressed("vue"): changer_vue(not premiere)
	if premiere and not jumelles and cible.etat == Heros.E.FIGE: changer_vue(false)
	var s := Input.get_vector("cam_gauche", "cam_droite", "cam_haut", "cam_bas", 0.18)
	if s.length() > 0.01:
		s = s * s.length()
		lacet -= s.x * 3.3 * dt * Jeu.reglages["sensibilite"]
		tangage -= s.y * 2.3 * dt * Jeu.reglages["sensibilite"] * (-1.0 if Jeu.reglages["inverse_y"] else 1.0)
		_repos = 0.0
	if oeil.near > 1.0 and dessus == null: oeil.near = 0.08
	if dessus != null and not premiere:
		_plongee(dt); return
	if face != null and not premiere:
		_de_face(dt); return
	if premiere:
		tangage = clampf(tangage, -1.45, 1.45)
		lacet = wrapf(lacet, -PI, PI)
		_yeux(dt)
		return
	if Input.is_action_just_pressed("recentrer") and cible.controle: _recentre = 0.35; _doux = 14.0; _tourne = 0.0
	var p := cible.get_global_transform_interpolated().origin
	var der := cible.cap + PI
	if _tourne > 0.0:
		_tourne -= dt
		lacet = lerp_angle(lacet, _tourne_l, 1.0 - exp(-6.5 * dt))
		tangage = lerpf(tangage, _tourne_t, 1.0 - exp(-6.5 * dt))
	elif _recentre > 0.0:
		_recentre -= dt
		lacet = lerp_angle(lacet, der, 1.0 - exp(-_doux * dt))
		tangage = lerpf(tangage, -0.32, 1.0 - exp(-_doux * dt))
	elif cible.etat == Heros.E.WAGON and cible.wagon and _repos > 0.5:      # derrière le wagonnet, le nez dans la pente
		var w: Wagonnet = cible.wagon
		var tw: Vector3 = w.tangente() * w.regard
		var kw := (1.0 - exp(-(1.4 + 0.16 * absf(w.v)) * dt)) * smoothstep(0.5, 1.2, _repos)
		lacet = lerp_angle(lacet, atan2(-tw.x, -tw.z), kw)
		tangage = lerpf(tangage, -0.27 + 0.55 * clampf(tw.y, -0.35, 0.35), kw)
	elif cible.etat == Heros.E.GRIMPE and _repos > 0.5: lacet = lerp_angle(lacet, der, 1.0 - exp(-2.2 * dt))
	elif _repos > 0.7:
		var vit := Vector2(cible.velocity.x, cible.velocity.z).length()
		var doux: float = smoothstep(0.7, 1.6, _repos) * float(Jeu.reglages.get("suivi", 1.0))      # (elle ne reprend pas la main d'un coup)
		if vit > 2.0:
			# sur le côté, elle suit ; de face (le héros court vers nous), elle ne bouge pas
			var e := angle_difference(lacet, der)
			lacet += sin(e) * SUIVI * clampf(vit / Heros.V_MAX, 0.0, 1.2) * doux * dt
			# un mur dans le dos ? elle glisse du côté où il y a de la place, au lieu de venir coller au héros
			if _recul < distance * 0.72:
				var g := _libre(lacet - 0.55, 1.0) + 0.5 * _libre(lacet - 1.1, 1.0)
				var d := _libre(lacet + 0.55, 1.0) + 0.5 * _libre(lacet + 1.1, 1.0)
				if maxf(g, d) > _recul * 1.5 + 0.8: lacet += (1.7 if d > g else -1.7) * (1.0 - _recul / distance) * doux * dt
			# une longue chute : elle regarde vers le bas
			var vise := -0.62 if cible.vy < -13.0 and cible.etat == Heros.E.AIR else -0.32
			tangage = lerpf(tangage, vise, 1.0 - exp(-(2.2 if vise < -0.5 else 0.9) * doux * dt))
	_a_l_etroit(dt)
	tangage = clampf(tangage, -1.35, 0.75)
	lacet = wrapf(lacet, -PI, PI)
	# le pivot suit vite sur le côté, plus lentement en hauteur : les petits sauts ne secouent pas l'image
	var va := Vector3(cible.velocity.x, 0, cible.velocity.z) * 0.11
	_avance_ = _avance_.lerp(va if cible.etat != Heros.E.FIGE else Vector3.ZERO, 1.0 - exp(-2.2 * dt))
	var but := p + Vector3.UP * 1.45 + _avance_
	var kh := 1.0 - exp(-16.0 * dt)
	_pivot.x = lerpf(_pivot.x, but.x, kh)
	_pivot.z = lerpf(_pivot.z, but.z, kh)
	var dy := but.y - _pivot.y
	var ky := 9.0 if cible.is_on_floor() or cible.etat in [Heros.E.NAGE, Heros.E.CORNICHE] or dy < -0.2 else (5.0 if absf(dy) > 2.2 else 1.6)
	_pivot.y = lerpf(_pivot.y, but.y, 1.0 - exp(-ky * dt))
	_pivot = _devant_le_mur(p + Vector3.UP * 0.95, _pivot)
	_assis = lerpf(_assis, 1.0 if cible.etat == Heros.E.ASSIS else 0.0, 1.0 - exp(-1.8 * dt))
	var dist := lerpf(distance, minf(distance, 4.3), _assis)              # (assis sur un banc : elle s'approche)
	_danse = move_toward(_danse, 1.0 if cible.etat == Heros.E.FIGE else 0.0, dt * 1.6)
	dist = lerpf(dist, 4.6, smoothstep(0.0, 1.0, _danse))
	_ecarte(dt)
	var tang := _avec_l_eau(dt) if not _dedans() else _sous_le_plafond(dist, dt)
	var base := Basis.from_euler(Vector3(tang, lacet, 0))
	var recul := base * Vector3(0, 0, 1)
	var libre := _libre(lacet, dist, tang)              # ne pas passer dans les murs
	_recul = libre if libre < _recul else lerpf(_recul, libre, 1.0 - exp(-5.0 * dt))
	_secousse = maxf(0.0, _secousse - dt * 1.3)
	var sec := Vector3(randf() - 0.5, randf() - 0.5, 0) * _secousse * 0.5
	global_transform = Transform3D(base, _pivot + _decale + recul * _recul)
	oeil.position = sec * clampf(_recul - 0.6, 0.0, 1.0)      # (collée à un mur, elle ne tremble pas : elle passerait à travers)
	oeil.near = 0.03 if _recul < 1.6 else 0.08
	cible.cache = _recul < 0.95
	var pr := clampf((1.9 - _recul) / 0.9, 0.0, 0.85)
	cible.modele.peau.pres(pr); cible.modele.pinceau.pres(pr)
	if pr > 0.0: _efface = _recul + 0.8
	oeil.fov = lerpf(oeil.fov, 62.0 + (10.0 * (1.0 - smoothstep(2.6, 4.6, _recul)) if _dedans() else 0.0) + (6.0 if cible.figure == "long" and cible.etat == Heros.E.AIR else 0.0) + (12.0 * smoothstep(8.0, 24.0, absf(cible.wagon.v)) if cible.etat == Heros.E.WAGON and cible.wagon else 0.0), 1.0 - exp(-6.0 * dt))

# il nage : elle reste du même côté de la surface que lui (dessous s'il plonge, dessus s'il flotte), jamais à cheval
var _eau := 0.0
func _avec_l_eau(dt: float) -> float:
	var vise := 0.0
	var e: float = cible.niveau.eau_a(cible.global_position) if cible.etat == Heros.E.NAGE else -INF
	if e > -INF:
		var dessous := _pivot.y < e - 0.45
		var lim := -asin(clampf((e + (-0.45 if dessous else 0.35) - _pivot.y) / maxf(_recul, 1.0), -0.95, 0.95))
		vise = (maxf(tangage, lim) if dessous else minf(tangage, lim)) - tangage
	_eau = lerpf(_eau, vise, 1.0 - exp(-7.0 * dt)) if absf(_eau - vise) > 0.001 else vise
	return clampf(tangage + _eau, -1.35, 0.95)

# un tronc, un mur dans le dos : elle se range toute seule là où il y a de la place. D'abord en montant (les commandes
# ne changent pas de sens), puis sur le côté ; en plein saut, tout doucement.
var _serre := 0.0
var _place_ = null                                  # [de combien tourner, à quelle hauteur]
func _a_l_etroit(dt: float) -> void:
	if _repos < 0.45 or _recentre > 0.0 or cible.etat == Heros.E.FIGE or _recul > distance * (0.30 if _dedans() else 0.55):
		_serre = 0.0; _place_ = null; return
	if _place_ == null or _serre > 0.2:
		_serre = 0.0
		var mieux := minf(_libre(lacet, distance, tangage), 5.5) + 1.2
		_place_ = null
		for x in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0]:
			for y in [tangage, -0.62, -0.95]:
				var n := minf(_libre(lacet + x, distance, y), 5.5) - 1.1 * absf(x) - (0.5 if y != tangage else 0.0)
				if n > mieux: mieux = n; _place_ = [lacet + x, y]
	_serre += dt
	if _place_ == null: return
	var k: float = 1.0 if cible.is_on_floor() else 0.35
	lacet = rotate_toward(lacet, _place_[0], minf(2.4 * k, 5.0 * absf(angle_difference(lacet, _place_[0])) + 0.1) * dt)
	tangage = move_toward(tangage, _place_[1], 1.5 * dt)

# vue d'en haut : on tourne autour au stick, le reste se règle tout seul
var _haut := Vector3.ZERO
func _plongee(dt: float) -> void:
	var p: Vector3 = dessus + (cible.get_global_transform_interpolated().origin - dessus) * Vector3(suivi_dessus, 0.0, suivi_dessus) + Vector3(sin(lacet), 0, cos(lacet)) * 1.1
	_haut = p if _haut.distance_to(p) > 9.0 else _haut.lerp(p, 1.0 - exp(-4.0 * dt))
	lacet = wrapf(lacet, -PI, PI)
	var base := Basis.from_euler(Vector3(pente_dessus, lacet, 0))
	_secousse = maxf(0.0, _secousse - dt * 1.3)
	global_transform = Transform3D(base, _haut + base * Vector3(0, 0, recul_dessus))
	oeil.position = Vector3(randf() - 0.5, randf() - 0.5, 0) * _secousse * 0.5
	oeil.fov = 58.0
	oeil.near = 5.5                                     # (ce qui pend du plafond, juste devant l'œil, ne se voit pas)
	cible.cache = false; _entier()
	_pivot = _haut + Vector3.UP * 1.45

# de face, à plat : toute la constellation si elle tient dans l'image, sinon elle suit Ocre
var _f := Vector3.ZERO
func _de_face(dt: float) -> void:
	var b: Vector3 = face.regarde()
	_f = b if _f.distance_to(b) > 30.0 else _f.lerp(b, 1.0 - exp(-3.2 * dt))
	lacet = atan2(face.nor.x, face.nor.z)
	tangage = -0.12
	_secousse = maxf(0.0, _secousse - dt * 1.3)
	global_transform = Transform3D(Basis.from_euler(Vector3(-0.05, lacet, 0)), _f + face.nor * float(face.o["recul"]) + Vector3.UP * 0.8)
	oeil.position = Vector3(randf() - 0.5, randf() - 0.5, 0) * _secousse * 0.5
	oeil.fov = lerpf(oeil.fov, 62.0, 1.0 - exp(-6.0 * dt))
	cible.cache = false
	cible.modele.peau.pres(0.0); cible.modele.pinceau.pres(0.0)
	_pivot = cible.get_global_transform_interpolated().origin + Vector3.UP * 1.45      # (pour la suite : elle reprendra d'ici)
	_recul = distance
	_avance_ = Vector3.ZERO

# la place libre derrière le héros, dans une direction
func _libre(angle: float, d: float, tang := -0.25) -> float:
	if d <= 1.0: d = distance
	var chemin := Basis.from_euler(Vector3(tang, angle, 0)) * Vector3(0, 0, 1) * d
	return _avance_libre(_pivot + _decale, chemin, RAYON, 25 if _dedans() else 9)      # (dans une maison, les murs de la pièce comptent aussi : on ne voit jamais dehors)
func _dedans() -> bool: return cible != null and cible.niveau != null and cible.niveau.infos.get("interieur", false)

# dans une petite pièce, un mur tout près dans le dos : au lieu de coller à Ocre, elle monte vers le plafond et regarde plus d'en haut
const ASSEZ := 3.0
var _monte := 0.0
var _decale := Vector3.ZERO                         # (Ocre a le dos au mur : elle regarde un peu devant lui, et d'en haut, au lieu de lui rentrer dedans)
func _ecarte(dt: float) -> void:
	var but := Vector3.ZERO
	if _dedans():
		var dos := Vector3(sin(lacet), 0, cos(lacet))
		var manque := 1.5 - _avance_libre(_pivot, dos * 1.5, RAYON, 25)
		if manque > 0.05: but = -dos * _avance_libre(_pivot, -dos * manque * 0.75, RAYON, 25)
	_decale = _decale.lerp(but, 1.0 - exp(-7.0 * dt)) if _decale.distance_squared_to(but) > 0.0001 else but
func _sous_le_plafond(d: float, dt: float) -> float:
	var vise := 0.0
	var mieux := minf(_libre(lacet, d, tangage), ASSEZ)
	for x in [-0.2, -0.4, -0.6, -0.8, -1.0]:
		if mieux >= ASSEZ or tangage + x < -1.30: break
		var l := minf(_libre(lacet, d, tangage + x), ASSEZ)
		if l > mieux + 0.15: mieux = l; vise = x
	_monte = lerpf(_monte, vise, 1.0 - exp(-5.0 * dt))
	return clampf(tangage + _monte, -1.35, 0.95)

const RAYON := 0.30              # la place qu'il lui faut : un peu plus que le bord de l'image, tout près
# jusqu'où une boule peut-elle aller ? Attention : le moteur ignore un mur que la boule touche déjà au départ. On la rapetisse donc
# jusqu'à ce qu'elle ne touche rien, et un simple rayon, qui lui n'ignore jamais rien, a toujours le dernier mot.
func _avance_libre(de: Vector3, chemin: Vector3, rayon: float, masque := 9) -> float:
	var d := chemin.length()
	if d < 0.001: return 0.0
	var ss := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var f := SphereShape3D.new()
	q.shape = f
	q.collision_mask = masque
	q.transform = Transform3D(Basis.IDENTITY, de)
	var loin := d
	for r in [rayon, rayon * 0.6, rayon * 0.3]:
		f.radius = r
		q.motion = Vector3.ZERO
		if not ss.intersect_shape(q, 1).is_empty(): continue
		q.motion = chemin
		loin = maxf(0.0, d * ss.cast_motion(q)[0] - (rayon - r))
		break
	var k := PhysicsRayQueryParameters3D.create(de, de + chemin * (1.0 + 0.15 / d), masque)
	k.hit_back_faces = true
	var t := ss.intersect_ray(k)
	if not t.is_empty(): loin = minf(loin, maxf(0.0, t.position.distance_to(de) - 0.15))
	return loin
# d'Ocre jusqu'au point qu'on regarde : s'il y a un mur entre les deux, on reste de ce côté-ci
func _devant_le_mur(de: Vector3, a: Vector3) -> Vector3:
	if cible.etat == Heros.E.OMBRE: return a
	return de + (a - de).normalized() * _avance_libre(de, a - de, 0.30, 25 if _dedans() else 9)

func derriere_doux() -> void: _tourne = 0.0; _recentre = 1.0; _doux = 6.0
