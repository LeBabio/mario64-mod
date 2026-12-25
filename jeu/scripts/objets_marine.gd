class_name ObjetsD
# Marine, la gardienne du bleu : la première mer que Garance a essayé de peindre. Trop grande pour la corbeille, elle vit sous le lac de papier de la Vallée,
# dans le noir, et elle serre le bleu contre elle. On ne la bat pas : trois ronds de lumière autour d'elle, et elle voit enfin où elle habite.
# Avant les miroirs : une ombre timide, qui s'écarte. Après : elle attend, le bleu dans les bras. Ensuite, elle nage dans le lac (docs/couleurs_combat.md).
const EAU := -0.6

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"gardienne": return Marine.new(monde, o)
	return null
static func marine(monde) -> Marine: return monde.get_tree().get_first_node_in_group("marine") if monde.is_inside_tree() else null

# un pli qui court sur la feuille, en rond : on saute par-dessus
class Pli extends MeshInstance3D:
	const LOIN := 15.0
	const RANGS := 9
	static var _anneau: ArrayMesh
	var monde
	var r := 1.6
	var m := ShaderMaterial.new()
	var _touche := false
	func _init(w) -> void: monde = w
	static func maille() -> ArrayMesh:
		if _anneau: return _anneau
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 96
		for i in n + 1:
			for k in RANGS:
				st.set_uv(Vector2(2.0 * k / (RANGS - 1) - 1.0, 0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)))
		for i in n:
			for k in RANGS - 1:
				var a := i * RANGS + k
				for q in [a, a + RANGS, a + 1, a + 1, a + RANGS, a + RANGS + 1]: st.add_index(q)
		_anneau = st.commit()
		return _anneau
	func _ready() -> void:
		mesh = maille()
		m.shader = preload("res://shaders/pli.gdshader")
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 3, 40))
	func haut() -> float: return 0.72 * smoothstep(1.4, 2.6, r) * (1.0 - smoothstep(LOIN - 5.0, LOIN, r))
	func _physics_process(dt: float) -> void:
		r += 6.2 * Jeu.allure() * dt
		m.set_shader_parameter("rayon", r)
		m.set_shader_parameter("haut", haut())
		if r > LOIN: queue_free(); return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if _touche or haut() < 0.3 or monde.parle() or absf(Vector2(d.x, d.z).length() - r) > 0.45: return
		if h.is_on_floor() and d.y < 0.45 and monde.sur_papier(h.global_position): _touche = h.blesser(global_position)

class Marine extends Node3D:
	const E := 1.4                             # sa taille
	const DEHORS := EAU - 0.34 * E             # la tête et les bras au-dessus du papier
	const DEDANS := EAU - 3.6 * E
	const TROU := 1.72
	const AIGUILLE := 1.97                     # de quel côté du lac se dresse l'aiguille de pierre
	var _bord_ := 0.0
	const COINCEE := [9.0, 8.0, 10.0]          # combien de temps elle reste coincée, à chaque fois
	const TAPES := [[], [3.4], [2.4, 5.3, 8.2]]     # quand elle tape sur la feuille. La troisième fois, la peinture s'envole : il faut fermer le rond entre deux plis
	const RONDE := 19.0
	var monde
	var o: Dictionary
	var rayon := 1.9
	var qui := "marine"
	var mode := "rode"                         # rode, attend, scene, suit, feinte, gonfle, coincee, touchee, plonge, amie
	var t := 0.0
	var age := randf() * 6.0
	var coups := 0
	var corps: Corps
	var porteur: Node3D
	var mines: Mines
	var tete := "calme"
	var bleu: Node3D                           # ce qu'elle serre contre elle
	var volets: Node3D
	var solide: CollisionShape3D
	var dome: CollisionShape3D
	var nappe: ShaderMaterial
	var morceau: MeshInstance3D
	var cap := 0.0
	var ombre := 0.0
	var ouverts := 0.0                         # ses yeux, vus au travers
	var hauteur := DEDANS
	var bras := 1.0                            # 1 : serrés sur le bleu ; 0 : posés sur le papier ; -1 : levés
	var _bosse := Vector2(0.0, 0.0)            # rayon, hauteur
	var _trou := 0.0
	var _feintes := 0
	var _tapes := 0
	var _parti := 0.0
	var _vu_haut := false
	var _jets := []
	var _fenetres := []
	var _rate := 0
	var _dit_ := {}
	var _but := Vector3.ZERO
	var _saut := -1.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _exit_tree() -> void: _camera(false)
	func _ready() -> void:
		add_to_group("marine")
		add_to_group("frappable")
		add_to_group("cerclables")
		porteur = Formes.noeud(self)
		corps = Corps.new("marine", true)
		corps.scale = Vector3.ONE * E
		porteur.add_child(corps)
		corps.regle("doux", 0.35)
		mines = Mines.new(corps)
		bleu = Formes.noeud(corps, Vector3(0, 0.50, 1.22))
		Objets.Pigment.goutte(bleu, "bleu", 0.62)
		var b := StaticBody3D.new(); b.collision_mask = 0; add_child(b)
		solide = CollisionShape3D.new()
		var c := CapsuleShape3D.new(); c.radius = 1.62; c.height = 6.0
		solide.shape = c; solide.position.y = 0.55; b.add_child(solide)       # (de sous le papier jusqu'en haut de la tête)
		dome = CollisionShape3D.new(); dome.shape = SphereShape3D.new(); b.add_child(dome)
		b.set_meta("matiere", "papier")
		solide.disabled = true; dome.disabled = true
		for x in monde.lieu.get_children(): if x.has_meta("nappe"): nappe = x.material_override
		morceau = MeshInstance3D.new()
		var p := PlaneMesh.new(); p.size = Vector2(8, 8); p.subdivide_width = 72; p.subdivide_depth = 72
		morceau.mesh = p
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/eau.gdshader")
		m.set_shader_parameter("piece", 1.0)
		morceau.material_override = m
		morceau.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 4, 8))
		morceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(morceau)
		volets = Formes.noeud(self)
		_dechire()
		position.y = EAU
		if Jeu.pigment("bleu"): devient_amie(true); return
		coups = clampi(int(Jeu.partie["etapes"].get("marine_coups", 0)), 0, 2)
		for i in coups: _fenetres.append(_place(TAU * (0.08 + 0.33 * i)))
		if Jeu.nombre("miroirs", monde.nom) >= 3: mode = "attend"; ombre = 0.9; ouverts = 1.0; lumieres.call_deferred(1.0)
		_ecrit()

	# --- le papier
	func _regle(k: String, v) -> void:
		if nappe: nappe.set_shader_parameter(k, v)
		morceau.material_override.set_shader_parameter(k, v)
	func _ecrit() -> void:                       # ce que la feuille laisse voir d'elle
		var p := global_position
		_regle("dessous", Vector4(p.x, p.z, cap, ombre))
		_regle("yeux", ouverts)
		_regle("coeur", 0.0 if mode == "rode" or not bleu.visible else 0.85 + 0.15 * sin(age * 3.0))
		_regle("bosse", Vector4(p.x, p.z, _bosse.x, _bosse.y))
		_regle("trou", Vector3(p.x, p.z, _trou))
		var f := []
		for i in 3: f.append(_fenetres[i] if i < _fenetres.size() else Vector3.ZERO)
		_regle("fenetres", f)
		morceau.visible = _bosse.y > 0.0
		corps.visible = _trou > 0.0 or mode in ["amie", "scene"] and hauteur > DEDANS + 0.2
		volets.visible = _trou > 0.0
		volets.scale = Vector3.ONE * clampf(_trou / TROU, 0.01, 1.0)
		dome.disabled = _bosse.y < 0.12 or _trou > 0.0
		if not dome.disabled:
			var r := (_bosse.x * _bosse.x + _bosse.y * _bosse.y) / (2.0 * _bosse.y)
			dome.shape.radius = r
			dome.position.y = _bosse.y - r
		porteur.position.y = hauteur - EAU
	func _dechire() -> void:                     # neuf lambeaux de papier, retournés autour du trou
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 9:
			var a := TAU * i / 9.0
			var l := 0.50 + 0.22 * sin(i * 2.7)
			var q := []
			for k in 5:                              # la feuille se relève, puis s'enroule vers le dehors
				var u := k / 4.0
				var w := 0.36 * (1.0 - u * u)
				var r := TROU * 0.97 + l * (0.25 * u + 0.65 * u * u)
				var y := l * (1.35 * u - 0.55 * u * u)
				q.append([Vector3(cos(a - w) * r, y, sin(a - w) * r), Vector3(cos(a + w) * r, y, sin(a + w) * r)])
			for k in 4:
				for f in [[q[k][0], q[k + 1][0], q[k][1]], [q[k][1], q[k + 1][0], q[k + 1][1]]]:
					var n: Vector3 = (f[2] - f[0]).cross(f[1] - f[0]).normalized()
					for v in f: st.set_normal(n); st.add_vertex(v)
					for v in [f[0], f[2], f[1]]: st.set_normal(-n); st.add_vertex(v)
		var mt := Formes.matiere(Color("f3ead8"), 0.12, false)
		mt.set_shader_parameter("vivant", 2.0)
		Formes.pose(volets, st.commit(), mt)
	func _place(a: float, r := RONDE) -> Vector3: return Vector3(sin(a) * r, cos(a) * r, 2.6)      # (x, z, rayon d'un rond de lumière)
	func lumieres(k: float) -> void:             # les trois rayons des miroirs entrent dans le lac
		if _jets.is_empty():
			for x in monde.get_tree().get_nodes_in_group("miroirs"):
				var j := ObjetsG.Jet.new(Color("fff1bd"), 0.55, 0.13)
				monde.lieu.add_child(j)
				_jets.append([j, x.global_position + Vector3.UP * 0.3])
		for q in _jets:
			var d := Vector2(q[1].x, q[1].z).normalized() * 17.0
			q[0].va(q[1], q[1].lerp(Vector3(d.x, EAU, d.y), clampf(k, 0.0, 1.0)))
		_regle("clair", smoothstep(0.75, 1.0, k))
	func libre(p: Vector3) -> bool:              # rien qui dépasse du papier, ici, sur la largeur d'un rond
		var l := Vector2(p.x, p.z).length()
		if l < 11.8 or l > 25.6: return false
		var h: Heros = monde.heros
		for i in 12:
			for r in [1.9, 3.2]:
				var q := p + Vector3(cos(TAU * i / 12.0) * r, 0, sin(TAU * i / 12.0) * r)
				var x: Dictionary = h._rayon(Vector3(q.x, EAU + 4.0, q.z), Vector3(q.x, EAU - 0.5, q.z))
				if x.is_empty() or x["position"].y > EAU + 0.25: return false
		return true
	func _vers_libre(p: Vector3) -> Vector3:     # l'endroit libre le plus proche, sur l'anneau de papier
		var a := atan2(p.x, p.z)
		var r := clampf(Vector2(p.x, p.z).length(), 12.6, 24.6)
		for e in [0.0, 0.14, -0.14, 0.28, -0.28, 0.45, -0.45, 0.65, -0.65, 0.9, -0.9]:
			for u in [r, 18.0, 15.0, 21.0]:
				var q := Vector3(sin(a + e) * u, EAU, cos(a + e) * u)
				if libre(q): return q
		return Vector3(0, EAU, RONDE)

	# --- le combat
	func en_cours() -> bool: return mode in ["suit", "feinte", "gonfle", "coincee", "touchee", "plonge"]
	func _va(m: String) -> void: mode = m; t = 0.0
	func coeur() -> Vector3: return global_position + Vector3.UP * (hauteur - EAU + 1.3 * E)
	func invite_en() -> Vector3: return coeur() + Vector3.UP * 1.9
	func commence() -> void:
		_feintes = 0; _rate = 0; _parti = 0.0
		_va("suit")
		Jeu.message.emit(["Attends qu'elle sorte la tête, et peins un rond de lumière autour d'elle !", "Elle a peur de la lumière. Elle va essayer de te tromper...", "Encore un rond, et tout le lac s'éclaire !"][coups], 4.5)
	func _camera(haut: bool) -> void:
		if haut == _vu_haut or monde == null or not is_instance_valid(monde.cam): return
		_vu_haut = haut
		var c = monde.cam
		c.dessus = global_position if haut else null
		c.recul_dessus = 15.5 if haut else 14.6
		c.suivi_dessus = 0.5 if haut else 0.24
		c.pente_dessus = -0.74 if haut else -0.88
	func _parle(k: String, texte: String, duree := 3.2) -> void:            # une phrase pendant le combat, une fois
		if _dit_.has(k): return
		_dit_[k] = true
		corps.parle = 1.2
		Jeu.son("parle", 0.62)
		Jeu.message.emit(texte, duree)
	func _process(dt: float) -> void:            # (la caméra passe du côté de la rive : on voit le lac, et le clocher derrière)
		if not _vu_haut or monde.histoire.scene: return
		var c = monde.cam
		var h: Heros = monde.heros
		var p := global_position if mode != "suit" else h.global_position.lerp(global_position, 0.35)
		c.dessus = c.dessus.lerp(Vector3(p.x, EAU, p.z), 1.0 - exp(-3.0 * dt))
		if Input.get_vector("cam_gauche", "cam_droite", "cam_haut", "cam_bas").length() < 0.2:
			var but := atan2(h.global_position.x, h.global_position.z)
			var e := angle_difference(AIGUILLE, but)             # (la grande aiguille du lac cacherait tout : l'œil passe à côté)
			if absf(e) < 0.70:
				if _bord_ == 0.0: _bord_ = signf(angle_difference(AIGUILLE, c.lacet)) if absf(angle_difference(AIGUILLE, c.lacet)) > 0.2 else signf(e)
				if absf(e) > 0.35 and signf(e) != _bord_: _bord_ = signf(e)
				but = AIGUILLE + 0.70 * _bord_
			else: _bord_ = 0.0
			c.lacet = rotate_toward(c.lacet, but, clampf(absf(angle_difference(c.lacet, but)) - 0.25, 0.0, 1.0) * 1.3 * dt)
	func _physics_process(dt: float) -> void:
		t += dt
		age += dt
		if mode == "amie": _nage(dt); return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		var loin := Vector2(h.global_position.x, h.global_position.z).length()
		var sur: bool = loin < 29.8 and h.global_position.y < EAU + 3.4 and h.global_position.y > EAU - 0.6
		var scene: bool = monde.parle()
		if en_cours():
			_camera(not scene)
			_parti = _parti + dt if loin > 32.0 or h.global_position.y > EAU + 7.0 else 0.0
			if _parti > 2.0: _abandonne(); return
		else: _camera(false)
		if scene and mode in ["suit", "gonfle", "feinte", "coincee"]: t -= dt      # (on se parle : le temps s'arrête)
		var a := Jeu.allure()
		match mode:
			"rode":                                  # timide : une ombre, au loin, qui s'écarte quand on approche
				tete = "calme"
				ombre = move_toward(ombre, 0.42 if loin < 46.0 else 0.0, 0.3 * dt)
				var ah := atan2(h.global_position.x, h.global_position.z)
				var moi := atan2(global_position.x, global_position.z)
				var e := angle_difference(ah, moi)
				var cote := 1.0 if e >= 0.0 else -1.0
				_glisse(moi + clampf(cote * 0.62 - e, -1.0, 1.0), 2.2 + 3.0 * float(plat.length() < 9.0), dt)
				if sur and loin > 9.5 and plat.length() < 15.0 and h.etat == Heros.E.SOL and not scene and not Jeu.fait("ombre_du_lac"):
					Jeu.faire("ombre_du_lac")
					Jeu.son("outremer", 1.5, 0.5)
					monde.histoire.ombre_du_lac.call_deferred(self)
			"attend":                                # les trois lumières la montrent : elle ne se cache plus
				ombre = move_toward(ombre, 0.95, 0.8 * dt); ouverts = move_toward(ouverts, 1.0, 1.5 * dt)
				tete = "inquiet"
				cap = rotate_toward(cap, atan2(plat.x, plat.z), 1.5 * dt)
				if plat.length() > 12.0: _glisse(atan2(h.global_position.x, h.global_position.z), 2.4, dt)
				if sur and loin > 9.5 and plat.length() < 9.0 and h.etat == Heros.E.SOL and not scene: _va("scene"); monde.histoire.marine_defi.call_deferred(self)
			"scene": pass
			"suit":
				tete = "decide"
				ombre = move_toward(ombre, 1.0, 2.0 * dt); ouverts = 1.0
				if plat.length() > 0.6:
					cap = rotate_toward(cap, atan2(plat.x, plat.z), 4.0 * dt)
					var q := global_position + plat.normalized() * minf((5.4 if plat.length() < 6.0 else 9.5) * a * dt, plat.length())
					var l := clampf(Vector2(q.x, q.z).length(), 11.8, 25.6)
					var n := Vector2(q.x, q.z).normalized() * l
					if not scene: global_position = Vector3(n.x, EAU, n.y)
				if t > (2.6 - 0.35 * coups) / a:
					_but = _vers_libre(global_position)
					global_position = _but
					if _feintes < coups and randf() < 0.75: _feintes += 1; _va("feinte")
					else: _va("gonfle")
					Jeu.son("pas_papier", 0.5, 1.0)
			"feinte":                                # la feuille se gonfle... et puis non
				var k := sin(PI * clampf(t / (1.0 / a), 0.0, 1.0))
				_bosse = Vector2(3.0, 0.75 * k)
				if t > 1.0 / a: _bosse = Vector2.ZERO; _va("suit"); t = 1.1
			"gonfle":
				var k := smoothstep(0.0, 1.0, t / (1.35 / a))
				_bosse = Vector2(1.4 + 1.9 * k, 1.35 * k)
				porteur.position.x = 0.0
				if k >= 1.0: _sort(plat)
			"coincee": _coincee(h, plat, d, a)
			"touchee":                                # la lumière entre : elle ouvre de grands yeux
				tete = "emerveille" if t > 0.5 else "surpris"
				bras = lerpf(bras, -0.8, 1.0 - exp(-6.0 * dt))
				corps.regle("lueur", 0.45 * sin(PI * clampf(t / 2.4, 0.0, 1.0)))
				if t > 2.4:
					corps.regle("lueur", 0.0)
					if coups >= 3: _va("scene"); monde.histoire.marine_battue.call_deferred(self)
					else: _va("plonge")
			"plonge":
				var k := clampf(t / 0.7, 0.0, 1.0)
				hauteur = lerpf(DEHORS, DEDANS, k * k)
				solide.disabled = true
				if k >= 1.0:
					_trou = move_toward(_trou, 0.0, 6.0 * dt)
					_bosse = Vector2(2.4, 0.28 * _trou / TROU) if _trou > 0.0 else Vector2.ZERO
					if _trou <= 0.0: _feintes = 0; _va("suit")
		_anime(dt, h)
		_ecrit()
	func _glisse(a: float, v: float, dt: float) -> void:                      # elle nage sous la feuille, le long de l'anneau
		var moi := atan2(global_position.x, global_position.z)
		var r := move_toward(Vector2(global_position.x, global_position.z).length(), RONDE, 1.5 * dt)
		var n := rotate_toward(moi, a, minf(v / RONDE, absf(angle_difference(moi, a)) * 1.2) * dt)
		var p := Vector3(sin(n) * r, EAU, cos(n) * r)
		var e := p - global_position
		if e.length() > 0.004: cap = rotate_toward(cap, atan2(e.x, e.z), 2.0 * dt)
		global_position = p
	func _sort(plat: Vector3) -> void:
		var h: Heros = monde.heros
		_trou = TROU
		_bosse = Vector2(2.5, 0.28)
		hauteur = DEDANS
		solide.disabled = false
		_tapes = 0
		_va("coincee")
		var p := global_position
		Jeu.son("depliage", 0.7); Jeu.son("splotch", 0.6, 0.8); Jeu.son("outremer_a", 1.6, 0.7)
		monde.cam.secoue(0.45)
		for q in [["f6eedd", 30, 9.0, 0.16], ["cfc3ac", 16, 6.0, 0.10]]: Formes.particules(monde.lieu, p + Vector3.UP * 0.4, Color(q[0]), q[1], q[2], q[3], 0.9, true)
		if plat.length() < 2.5: h.blesser(p)
		if monde.histoire.scene: return              # (elle ne fait que se montrer)
		if coups >= 1: _pli()
		_gouttes()
	func _gouttes() -> void:                      # ce qui dormait sous la feuille jaillit avec elle : de quoi peindre un rond, toujours
		Objets.jeter_gouttes(monde, global_position + Vector3.UP * 2.2, 5, "jaune")
	func _pli() -> void:
		var p := Pli.new(monde)
		monde.lieu.add_child(p)
		p.global_position = Vector3(global_position.x, EAU + 0.01, global_position.z)
		Jeu.son("pas_papier", 0.55, 1.0); Jeu.son("boing", 0.6, 0.5)
	func _coincee(h: Heros, plat: Vector3, d: Vector3, a: float) -> void:
		var k := clampf(t / 0.32, 0.0, 1.0)
		hauteur = lerpf(DEDANS, DEHORS, 1.0 - (1.0 - k) * (1.0 - k)) + 0.25 * sin(PI * clampf((t - 0.25) / 0.5, 0.0, 1.0))
		cap = rotate_toward(cap, atan2(plat.x, plat.z), 1.6 * get_physics_process_delta_time())
		var total: float = COINCEE[mini(coups, 2)] * Jeu.large()
		if t < 1.2: tete = "surpris"
		elif t > total - 1.6: tete = "effort"
		else: tete = "inquiet"
		var tapes: Array = TAPES[mini(coups, 2)]
		bras = 1.0
		if _tapes < tapes.size() and tapes[_tapes] / minf(a, 1.0) < total - 1.0:      # (au plus dur, ses plis courent plus vite ; mais entre deux, on a toujours le temps d'un rond)
			var r: float = tapes[_tapes] / minf(a, 1.0) - t
			if r < 0.7: bras = -1.0; tete = "decide"          # elle lève les bras : c'est le signal
			if r <= 0.0:
				_tapes += 1; bras = 0.0; _pli()
				if coups >= 2: _secoue()
		if t > 1.0 and monde.trace.fraiche(global_position) == "jaune" and [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK].all(func(q): return monde.trace.fraiche(global_position + q * 1.4) == "jaune"):
			_eclairee(); return                         # (le rond était déjà là : elle est sortie dedans)
		if h.is_on_floor() and plat.length() < 1.75 and d.y > 2.0: h.rebond(); tete = "surpris"
		if t > total:
			_rate += 1
			if _rate == 1: Jeu.message.emit("Trop tard ! Le rond doit se refermer, sans trou, pendant qu'elle a la tête dehors.", 3.6)
			_va("plonge")
			Jeu.son("splotch", 0.7, 0.7)
	func _secoue() -> void:                      # la feuille claque : la peinture posée autour d'elle s'envole
		var p := global_position
		var la := false
		for i in 16: if monde.trace.ici(p + Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * 2.7) != "": la = true
		monde.trace.effacer(p, 4.8, true)
		if not la: return
		for i in 8: Formes.particules(monde.lieu, p + Vector3(cos(TAU * i / 8.0) * 2.8, 0.2, sin(TAU * i / 8.0) * 2.8), Color("ffc928"), 5, 5.0, 0.09, 0.6, true)
		_parle("secoue", "Elle a secoué la feuille : la peinture s'est envolée ! Ferme le rond entre deux plis.", 3.6)
	func au_cercle(k: String) -> void:
		if k != "jaune": return
		if mode == "coincee": _eclairee()
		elif mode in ["suit", "gonfle", "feinte", "attend"]: Jeu.message.emit("Elle est sous la feuille : la lumière ne passe pas. Attends qu'elle sorte la tête !", 3.2)
	func _eclairee() -> void:                    # un rond de lumière de plus
		coups += 1
		Jeu.partie["etapes"]["marine_coups"] = mini(coups, 2)
		_va("touchee")
		_fenetres.append(Vector3(global_position.x, global_position.z, 3.1))
		Jeu.son("eclat", 0.9 + 0.1 * coups, 0.8); Jeu.son("outremer", 1.35 + 0.1 * coups, 0.8)
		Objets.Lueur.sur(monde, global_position + Vector3.UP * 0.2, Color("ffe27a"), 4.5)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 2.0, Color("ffe27a"), 34, 8.0, 0.13, 0.9, true)
		if coups < 3: _parle("coup%d" % coups, ["", "« Aïe, mes yeux ! ...C'est quoi, ça ? »    Lumière : 1 / 3", "« Il y a... des herbes, en bas ? »    Lumière : 2 / 3"][coups], 4.0)
	func _abandonne() -> void:                   # Ocre a quitté le lac : elle retourne au fond, mais la lumière, elle, reste
		_camera(false)
		_trou = 0.0; _bosse = Vector2.ZERO; hauteur = DEDANS; solide.disabled = true; _parti = 0.0
		corps.regle("lueur", 0.0)
		_va("attend")
		_ecrit()
		if not monde.occupe: Jeu.message.emit("Elle est retournée au fond du lac. Elle attend.", 3.0)
		Jeu.musique(monde.air())
	func frappe(_genre: String, h) -> void:
		if mode != "coincee": return
		Jeu.son("boing", 0.8)
		h.rebond()
		_parle("tape", "« Eh ! Ça chatouille ! » Taper dessus ne sert à rien.")

	# --- son corps
	func _anime(dt: float, h: Heros) -> void:
		corps.vit(dt)
		var k := 1.0 - exp(-9.0 * dt)
		var os_ := corps.os
		var v := corps.to_local(h.global_position + Vector3.UP * 0.9) - Vector3(0, 1.34, 0)
		mines.vers(tete, Vector2(clampf(v.x * 0.30, -1, 1), clampf(v.y * 0.35, -1, 1)), dt)
		var tire := 0.0
		if mode == "coincee" and bras > 0.5: tire = sin(age * 9.0) * smoothstep(1.0, 1.6, t)        # elle tire pour se dégager
		porteur.rotation = Vector3(0, cap, 0.05 * tire)
		var lent := sin(age * 1.7)
		for q in [["G", 1.0], ["D", -1.0]]:
			var s: float = q[1]
			var serre := clampf(bras, 0.0, 1.0); var leve := clampf(-bras, 0.0, 1.0)
			os_["aile" + q[0]].vers(Vector3(0.10 * tire, -s * 0.85 * serre, s * (-0.10 + 0.18 * serre + 1.15 * leve + 0.05 * lent)), k)
			os_["main" + q[0]].vers(Vector3(0, -s * 1.10 * serre, s * (0.35 * leve + 0.08 * sin(age * 2.6 + s))), k)
			os_["meche" + q[0]].vers(Vector3(0, 0, s * 0.10 * sin(age * 2.2 + s)), k)
		os_["crete"].vers(Vector3(0.05 * sin(age * 1.6), 0, 0.06 * lent), k)
		os_["boucle"].vers(Vector3(0, 0, 0.16 * sin(age * 2.1 - 0.7)), k)
		os_["haut"].vers(Vector3(0.05 * lent, clampf(v.x * 0.06, -0.3, 0.3), 0.04 * tire), k)
		var nage := 1.0 if mode == "amie" else 0.35
		os_["queue"].vers(Vector3(0.35 * nage * sin(age * 3.2), 0, 0), k)
		os_["bout"].vers(Vector3(0.55 * nage * sin(age * 3.2 - 0.9), 0, 0), k)
		var q := 1.0 + 0.025 * sin(age * 2.0)
		corps.scale = Vector3(2.0 - q, q, 2.0 - q) * E
		bleu.rotation.y += 1.4 * dt
		bleu.position.y = 0.50 + 0.03 * sin(age * 2.4)

	# --- ensuite : le lac est à elle
	func devient_amie(vite := false) -> void:
		_camera(false)
		for q in _jets: q[0].queue_free()
		_jets = []; _fenetres = []; _trou = 0.0; _bosse = Vector2.ZERO; ombre = 0.0
		bleu.visible = false
		solide.disabled = true; dome.disabled = true
		remove_from_group("cerclables"); remove_from_group("frappable")
		tete = "content"; bras = 0.0
		_ecrit()
		_regle("clair", 0.0)
		_va("amie")
		volets.visible = false; morceau.visible = false; corps.visible = true
		if vite: global_position = Vector3(6.0, -3.6, 16.0)
		hauteur = EAU; porteur.position.y = 0.0
	func bondit(a: Vector3, b: Vector3, d := 1.5) -> void:                    # elle saute hors de l'eau, comme un dauphin
		_saut = 0.0
		var w := create_tween()
		w.tween_method(func(k: float):
			var p := a.lerp(b, k) + Vector3.UP * (4.0 * 5.2 * k * (1.0 - k))
			var e := (b - a).normalized() + Vector3.UP * (4.0 * 5.2 * (1.0 - 2.0 * k)) / a.distance_to(b)
			global_position = p
			cap = atan2(e.x, e.z)
			porteur.rotation = Vector3(PI / 2 - atan2(e.y, Vector2(e.x, e.z).length()), cap, 0)
			_saut = k, 0.0, 1.0, d)
		w.tween_callback(func(): _saut = -1.0; Jeu.son("plouf", 0.8); Formes.particules(monde.lieu, Vector3(b.x, EAU, b.z), Color("dff6ff"), 30, 8.0, 0.16))
		Jeu.son("plouf", 0.9)
		Formes.particules(monde.lieu, Vector3(a.x, EAU, a.z), Color("dff6ff"), 26, 7.0, 0.15)
	func _nage(dt: float) -> void:
		var h: Heros = monde.heros
		if _saut >= 0.0:
			var r := porteur.rotation
			_anime(dt, h); porteur.rotation = r
			return
		var d := h.global_position - global_position
		var loin := Vector2(h.global_position.x, h.global_position.z).length()
		var avec: bool = loin < 28.0 and loin > 9.0 and h.global_position.y < 2.5 and h.global_position.y > -9.0 and Vector2(d.x, d.z).length() < 13.0 and h.etat in [Heros.E.NAGE, Heros.E.SOL]
		var but: Vector3
		if avec:                                   # elle vient voir : elle s'arrête devant lui, à sa hauteur
			var n := Vector3(d.x, 0, d.z).normalized()
			but = h.global_position - n * 3.4
			but.y = clampf(h.global_position.y - 1.5, -4.2, EAU - 0.6)
		else:
			var a := 0.35 + 1.15 * sin(age * 0.13)
			but = Vector3(sin(a) * 17.0, -3.0 + 0.8 * sin(age * 0.37), cos(a) * 17.0)
			if fposmod(age, 24.0) < 0.03 and loin < 60.0 and not monde.histoire.scene:     # de temps en temps, un bond, pour rien, parce que c'est bien
				bondit(Vector3(sin(a) * 17.0, -2.4, cos(a) * 17.0), Vector3(sin(a + 0.5) * 17.0, -2.4, cos(a + 0.5) * 17.0))
		var r := Vector2(but.x, but.z).length()
		if r < 12.5 or r > 23.5: var q := Vector2(but.x, but.z).normalized() * clampf(r, 12.5, 23.5); but.x = q.x; but.z = q.y
		var e := but - global_position
		global_position += e.limit_length(4.2) * (1.0 - exp(-1.3 * dt)) if e.length() > 0.05 else Vector3.ZERO
		var va := e.length() > 1.4
		cap = rotate_toward(cap, atan2(e.x, e.z) if va else atan2(d.x, d.z), 2.2 * dt)
		tete = "content" if not avec else "rit" if corps.parle > 0.0 else "content"
		bras = 0.0
		_anime(dt, h)
		porteur.rotation.x = lerpf(porteur.rotation.x, 0.0, 1.0)
		_pente = lerpf(_pente, 0.95 if va and not avec else 0.0, 1.0 - exp(-2.0 * dt))
		porteur.rotation.x = _pente
		if not avec or d.length() > 5.6 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self)
		if h.controle and Input.is_action_just_pressed("parler"): monde.histoire.marine_amie(self)
	var _pente := 0.0
