class_name ObjetsN
# La Nuit étoilée : les étoiles où planter le compas, les constellations, la rivière de lait, Mouchette, et ce qui sort du ciel une fois
# plié (le Moulin, le Bateau, le Chat, l'Oiseau, Celle qui n'a pas de nom). Le plan : docs/nuit.md ; les scènes : scripts/nuit.gd

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"figure_ciel": return Figure.new(monde, o)
		"riviere_lait": return Riviere.new(monde, o)
	return null

static func figures(monde) -> Array: return monde.lieu.get_children().filter(func(x): return x is Figure)
static func figure(monde, k: int) -> Figure:
	for x in figures(monde): if x.n == k: return x
	return null
static func reliees() -> int: return range(5).filter(func(i): return Jeu.fait("nuit_c%d" % i)).size()

# ---------------------------------------------------------------- une étoile : un anneau du compas (scripts/compas.gd), dessiné
class Etoile extends Node3D:
	var fig: Figure
	var i := 0
	var plan := Vector3.ZERO
	var mat := ShaderMaterial.new()
	var tenu := false
	var allumee := true                    # (celles du Chat clignent)
	var mouche := false                    # Mouchette est assise dessus
	var dore := 0.0
	var _vif := 1.0
	var _vu := 0.0
	var _e := 1.0
	func _ready() -> void:
		add_to_group("anneaux")
		var q := QuadMesh.new()
		q.size = Vector2(4.6, 4.6)
		mat.shader = preload("res://shaders/etoile.gdshader")
		mat.render_priority = 102
		mat.set_shader_parameter("graine", fposmod(float(i) * 0.37 + position.length() * 0.13, 1.0))
		var m := Formes.pose(self, q, mat)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func point() -> Vector3: return global_position
	func envie() -> float:                 # à choisir, plutôt une étoile qu'on n'a pas encore reliée
		if not fig.rails.is_empty(): return 1.25 if fig.rails[i][3] else 1.0
		return 0.72 if fig.traits.any(func(t): return not t[3] and (t[0] == i and t[1] == fig.dernier or t[1] == i and t[0] == fig.dernier)) else 1.0
	func libre() -> bool: return is_inside_tree() and fig.vivante() and (allumee or tenu)
	func prend(_h) -> void:
		tenu = true; _e = 1.35
		Formes.particules(fig.monde.lieu, global_position, Color("ffe9a8"), 12, 4.0, 0.09, 0.5)
		fig.prise(self)
	func lache(_h) -> void: tenu = false; _e = 1.2; fig.quittee(self)
	func _process(dt: float) -> void:
		var vise: bool = fig.monde.heros.cible_anneau == self
		_vif = move_toward(_vif, 0.0 if mouche or not allumee and not tenu else 1.0, dt * 6.0)
		_vu = move_toward(_vu, 1.0 if vise or tenu else 0.0, dt * 7.0)
		_e = lerpf(_e, 1.0 + 0.10 * _vu, 1.0 - exp(-9.0 * dt))
		mat.set_shader_parameter("vif", _vif); mat.set_shader_parameter("vise", _vu); mat.set_shader_parameter("dore", dore)
		scale = Vector3.ONE * _e
		if vise and not tenu and int(Jeu.partie["etapes"].get("n_etoiles", 0)) < 14: fig.monde.ui.invite_geste(global_position + Vector3.UP * 1.0, "coup", "le compas")

# ---------------------------------------------------------------- un trait dans le ciel. pts : en (a, b), dans le plan de la figure
static func ruban(polys: Array, larg: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 0.0
	for pts in polys:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
			var d := (b - a).normalized()
			var u0 := Vector2(-d.y, d.x); var u1 := u0                                # les coins se rejoignent
			if i > 0: u0 = (u0 + _nor(pts[i - 1], a)).normalized() / maxf(0.55, cos(d.angle_to(a - pts[i - 1]) * 0.5))
			if i < pts.size() - 2: u1 = (u1 + _nor(b, pts[i + 2])).normalized() / maxf(0.55, cos(d.angle_to(pts[i + 2] - b) * 0.5))
			var l := a.distance_to(b)
			var q := [[a - u0 * larg, s, 0.0], [a + u0 * larg, s, 1.0], [b + u1 * larg, s + l, 1.0], [b - u1 * larg, s + l, 0.0]]
			for k in [0, 1, 2, 0, 2, 3]: st.set_uv(Vector2(q[k][1], q[k][2])); st.set_normal(Vector3.BACK); st.add_vertex(Vector3(q[k][0].x, q[k][0].y, 0))
			s += l
	return st.commit()
static func _nor(a: Vector2, b: Vector2) -> Vector2: var d := (b - a).normalized(); return Vector2(-d.y, d.x)
static func longueur(polys: Array) -> float:
	var s := 0.0
	for p in polys: for i in p.size() - 1: s += p[i].distance_to(p[i + 1])
	return s

class Trait extends MeshInstance3D:
	var l := 0.0
	var mat := ShaderMaterial.new()
	func _init(polys: Array, larg := 0.20, craie := 0.55) -> void:
		mesh = ObjetsN.ruban(polys, larg)
		l = ObjetsN.longueur(polys)
		mat.shader = preload("res://shaders/trait_ciel.gdshader")
		mat.render_priority = 101
		mat.set_shader_parameter("craie", craie)
		material_override = mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func avance(x: float) -> void: mat.set_shader_parameter("avance", x)
	func force(x: float) -> void: mat.set_shader_parameter("force", x)

# ---------------------------------------------------------------- une constellation. On relie ses étoiles en passant de l'une à l'autre sans se poser
class Figure extends Node3D:
	var monde
	var o: Dictionary
	var n := 0
	var u := Vector3.RIGHT                 # vers la droite, quand on la regarde de face
	var nor := Vector3.BACK                # vers celui qui la regarde
	var etoiles: Array[Etoile] = []
	var traits := []                       # [de, à, Trait, relié, où en est l'or]
	var rails := []                        # le Bateau : [courbe, Trait, où en est l'étoile, fini, depuis quand on l'a lâchée]
	var dessin: Trait
	var faite := false
	var pliee := false
	var dernier := -1
	var age := 0.0
	var bord := 3.0
	var _pres := false
	var _dit := 0.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d; n = int(d["n"])
	func vivante() -> bool: return not faite
	func pt(q) -> Vector2: return Vector2(q[0], q[1])
	func ou(a: float, b: float, d := 0.0) -> Vector3: return global_position + u * a + Vector3.UP * b + nor * d      # d'un point du dessin à sa place dans le ciel
	func _ready() -> void:
		add_to_group("figures")
		u = Vector3(o["u"][0], 0, o["u"][1])
		nor = Vector3(-u.z, 0, u.x)
		basis = Basis(u, Vector3.UP, nor)
		bord = {0: 2.7, 1: 7.4, 2: 6.4, 3: 4.6, 4: 0.0}[n]
		faite = Jeu.fait("nuit_c%d" % n)
		if faite: pliee = true; _sortie.call_deferred(true); return
		dessin = Trait.new(o["dessin"].map(func(p): return p.map(pt)), 0.10, 0.36)
		dessin.position.z = -0.30
		add_child(dessin)
		for t in o["traits"]:
			var a: Vector2 = pt(o["etoiles"][int(t[0])]); var b: Vector2 = pt(o["etoiles"][int(t[1])])
			var x := Trait.new([[a, b]], 0.24, 0.75)
			x.position.z = -0.15
			add_child(x)
			traits.append([int(t[0]), int(t[1]), x, false, 0.0])
		for r in o.get("rails", []):
			var c := Curve2D.new()
			var l: Array = r.map(pt)
			for i in l.size():
				var t: Vector2 = (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]) / 6.0
				c.add_point(l[i], -t, t)
			c.bake_interval = 0.2
			var x := Trait.new([Array(c.tessellate_even_length(4, 0.5))], 0.24, 0.75)
			x.position.z = -0.15
			add_child(x)
			rails.append([c, x, 0.0, false, 0.0])
		for i in o["etoiles"].size():
			var e := Etoile.new()
			e.fig = self; e.i = i; e.plan = nor
			var p := pt(o["etoiles"][i]) if rails.is_empty() else pt(o["rails"][i][0])
			e.position = Vector3(p.x, p.y, 0)
			add_child(e)
			etoiles.append(e)
		var m := int(o.get("mouchette", -1))
		if m >= 0 and not Jeu.fait("nuit_m%d" % n): etoiles[m].mouche = true; Mouchette.assise(monde, self, m)

	# ce qui se passe quand Ocre prend une étoile, et quand il la lâche
	func prise(e: Etoile) -> void:
		Jeu.partie["etapes"]["n_etoiles"] = int(Jeu.partie["etapes"].get("n_etoiles", 0)) + 1
		Jeu.son("etoile", [1.0, 1.122, 1.26, 1.498, 1.682, 1.888, 2.0][e.i % 7])
		if e.mouche:
			e.mouche = false
			Jeu.faire("nuit_m%d" % n)
			for x in monde.get_tree().get_nodes_in_group("mouchette"): if x.fig == self: x.file()
		if rails.is_empty() and dernier >= 0 and dernier != e.i:
			for t in traits:
				if t[0] == mini(dernier, e.i) and t[1] == maxi(dernier, e.i) and not t[3]: _relie(t)
		dernier = e.i
	func quittee(_e: Etoile) -> void: pass
	func _relie(t: Array) -> void:
		t[3] = true; t[4] = 0.0
		for i in 2: etoiles[t[i]].dore = 1.0
		var k := traits.filter(func(x): return x[3]).size()
		Jeu.son("trait_or", 0.9 + 0.08 * k)
		if k == traits.size(): _finie.call_deferred()
	func reste() -> int: return traits.filter(func(x): return not x[3]).size() if rails.is_empty() else rails.filter(func(x): return not x[3]).size()
	func _finie() -> void:
		if faite: return
		faite = true
		Jeu.son("constellation")
		var tw := create_tween()
		var l := dessin.l
		tw.tween_method(func(x): dessin.avance(x), 0.0, l + 0.5, 0.1 if Jeu.vite else 1.8)
		for e in etoiles: Formes.particules(monde.lieu, e.global_position, Color("ffd98a"), 16, 6.0, 0.10, 0.8)
		Nuit.reliee(monde, self)

	func _physics_process(dt: float) -> void:
		if pliee: return
		age += dt
		_dit = maxf(0.0, _dit - dt)
		var h: Heros = monde.heros
		for t in traits:
			if t[3] and t[4] < t[2].l + 1.0:
				t[4] += dt * 26.0
				t[2].avance(t[4])
		_glisse(dt)
		if o.has("cligne"):
			var on := float(o["cligne"][0]) ; var tour := on + float(o["cligne"][1])
			for e in etoiles: e.allumee = faite or fposmod(age + (tour * 0.5 if e.i % 2 else 0.0), tour) < on
		var p := h.global_position - global_position
		var a := p.dot(u); var d := p.dot(nor); var b := p.y
		var c: Array = o["cadre"]
		var ici: bool = Jeu.geste("compas") and absf(d) < 9.0 and a > float(c[0]) and a < float(c[1]) and b > -17.0 and b < 30.0
		var sol := h.is_on_floor()
		if sol:
			if dernier >= 0:
				dernier = -1
				if o.has("traite") and not faite: _efface()
			ici = ici and absf(d) < 4.6 and a > bord - (4.4 if _pres else 3.4) and a < bord + 2.0 or n == 4 and ici
		elif h.etat == Heros.E.COMPAS: ici = h.anneau is Etoile and h.anneau.fig == self
		if faite and sol or monde.occupe: ici = false
		if ici != _pres:
			_pres = ici
			if ici: monde.cam.face = self
			elif monde.cam.face == self: monde.cam.face = null
		# le dessin est à plat : en l'air, on reste doucement dans son plan
		if ici and not sol and h.etat in [Heros.E.AIR, Heros.E.PLONGEON]:
			h.vh -= nor * h.vh.dot(nor) * (1.0 - exp(-7.0 * dt))
			h.global_position -= nor * clampf(d * (1.0 - exp(-5.0 * dt)), -6.0 * dt, 6.0 * dt)
	func _exit_tree() -> void:
		if monde.cam.face == self: monde.cam.face = null
	func _efface() -> void:
		if not traits.any(func(t): return t[3]): return
		for t in traits: t[3] = false; t[4] = 0.0; t[2].avance(0.0)
		for e in etoiles: e.dore = 0.0
		Jeu.son("trait_or", 0.55, 0.8)
		if _dit <= 0.0: _dit = 14.0; Jeu.message.emit("Le trait s'est effacé : celle-ci se dessine d'une seule traite, sans toucher le sol.", 3.5)

	# les étoiles filantes du Bateau : elles avancent tant qu'on s'y tient, et tracent leur propre trait
	func _glisse(dt: float) -> void:
		for i in rails.size():
			var r: Array = rails[i]; var e := etoiles[i]
			var l: float = r[0].get_baked_length()
			if e.tenu:
				r[4] = 0.0
				var v0 := 6.4 * minf(1.0, 0.35 + r[2] / 5.0) * minf(1.0, 0.25 + (l - r[2]) / 2.0)
				r[2] = minf(l, r[2] + v0 * dt)
				if r[2] >= l - 0.02 and not r[3]:
					r[3] = true
					e.dore = 1.0
					Jeu.son("trait_or", 0.98 + 0.12 * rails.filter(func(x): return x[3]).size())
					if reste() == 0: _finie.call_deferred()
			else:
				r[4] += dt
				if r[4] > (3.0 if r[3] else 0.7): r[2] = maxf(0.0, r[2] - 9.0 * dt)
			var p: Vector2 = r[0].sample_baked(r[2])
			e.position = Vector3(p.x, p.y, 0)
			r[1].avance(r[1].l + 1.0 if r[3] else r[2] / l * r[1].l if r[2] > 0.05 else 0.0)

	# la caméra : de face, toute la figure si elle tient, sinon elle suit
	func regarde() -> Vector3:
		var p: Vector3 = monde.heros.get_global_transform_interpolated().origin - global_position
		var c: Array = o["cadre"]
		var l: float = c[1] - c[0]
		var vu := float(o["recul"]) * 2.0                                               # (ce qui tient dans l'image, en largeur)
		var m: float = (c[0] + c[1]) / 2.0
		var a := lerpf(m, clampf(p.dot(u), c[0], c[1]), clampf((l - vu * 0.62) / (vu * 0.38), 0.22, 0.92))
		return ou(a, float(o["haut"]) + clampf((p.y - float(o["haut"]) + 4.0) * 0.40, -1.2, 7.0))

	# ---- pliée : elle se ferme comme une feuille, et il en sort quelque chose
	func plie() -> void:
		pliee = true
		var pts := PackedVector2Array()
		for q in o["etoiles"]: pts.append(pt(q))
		for l in o["dessin"]: for q in l: pts.append(pt(q))
		var r := Rect2(pts[0], Vector2.ZERO)
		for q in pts: r = r.expand(q)
		r = r.grow(0.8)
		var c := r.get_center()
		var feuille := Formes.noeud(self, Vector3(c.x, c.y, -0.4))
		var volets := []
		for s in [-1.0, 1.0]:
			var g := Formes.noeud(feuille)
			var m := Formes.pose(g, Formes.boite(Vector3(r.size.x / 2, r.size.y, 0.05)), Formes.matiere(Color("3d57c0") if s < 0 else Color("4a68d4"), 0.25), Vector3(s * r.size.x / 4, 0, 0))
			m.material_override.set_shader_parameter("vivant", 1.0)
			for k in 2: Formes.pose(g, Formes.boite(Vector3(r.size.x / 2, 0.16, 0.10)), Formes.matiere(Color("ffd25a"), 0.4, false), Vector3(s * r.size.x / 4, (k - 0.5) * r.size.y, 0))
			volets.append(g)
		feuille.scale = Vector3(1, 0.001, 1)
		var v := 0.02 if Jeu.vite else 1.0
		Jeu.son("pli")
		var tw := create_tween()
		tw.tween_property(feuille, "scale", Vector3.ONE, 0.35 * v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.25 * v)
		tw.tween_callback(func():
			Jeu.son("pli", 1.2)
			for e in etoiles: e.visible = false
			for t in traits: t[2].visible = false
			for t in rails: t[1].visible = false
			dessin.visible = false)
		tw.tween_property(volets[0], "rotation:y", 1.52, 0.42 * v).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(volets[1], "rotation:y", -1.52, 0.42 * v).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func(): Jeu.son("pli", 1.4))
		tw.tween_property(feuille, "scale", Vector3(0.25, 0.25, 0.25), 0.34 * v).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(feuille, "rotation:y", 3.6, 0.34 * v)
		await tw.finished
		Formes.particules(monde.lieu, feuille.global_position, Color("ffd98a"), 40, 9.0, 0.14, 0.9)
		Formes.particules(monde.lieu, feuille.global_position, Color("7a9cff"), 30, 7.0, 0.12, 0.9)
		var de := feuille.global_position
		feuille.queue_free()
		await _sortie(false, de)

	func _sortie(vite: bool, de := Vector3.ZERO) -> void:
		var x: Node3D
		match n:
			0: x = Moulin.new(monde)
			1: x = Bateau.new(monde)
			2: x = Chat.new(monde, self)
			3: x = Oiseau.new(monde)
			4: x = Petit.new(monde)
		monde.lieu.add_child(x)
		if vite: x.pose_la(); return
		x.pose_la()
		await x.arrive(de)

# ---------------------------------------------------------------- du papier plié : des facettes, des deux côtés
class Papier:
	static func maille(tris: Array) -> ArrayMesh:              # [a, b, c] : chaque triangle a sa face, et son envers
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in tris:
			for k in [t, [t[0], t[2], t[1]]]:
				var q: Vector3 = (k[2] - k[0]).cross(k[1] - k[0]).normalized()
				for v in k: st.set_normal(q); st.add_vertex(v + q * 0.012)
		return st.commit()
	static func pose(p: Node3D, tris: Array, c: String, lueur := 0.12) -> MeshInstance3D:
		var m := Formes.matiere(Color(c), lueur)
		m.set_shader_parameter("vivant", 1.0)
		return Formes.pose(p, maille(tris), m)
	static func quatre(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array: return [[a, b, c], [a, c, d]]

class Sorti extends Node3D:                                     # ce qui sort du ciel
	var monde
	var age := 0.0
	func _init(w) -> void: monde = w
	func pose_la() -> void: pass
	func arrive(de: Vector3) -> void:
		var p := global_position; var e := scale
		global_position = de; scale = Vector3.ONE * 0.1
		var v := 0.02 if Jeu.vite else 1.0
		var tw := create_tween()
		tw.tween_property(self, "scale", e * 0.8, 0.5 * v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "global_position", p, 1.3 * v).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "scale", e, 0.35 * v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		Jeu.son("pli", 0.8)
		Formes.particules(monde.lieu, p, Color("ffd98a"), 24, 5.0, 0.10, 0.7)

static func ile(monde, k: int) -> Vector3: var c: Array = monde.infos["chemins"]["iles"][k]; return Vector3(c[0], c[1], c[2])

# le Moulin : un grand moulin de papier, au bout de son île ; son vent monte jusqu'à la rivière
class Moulin extends Sorti:
	var ailes: Node3D
	func _ready() -> void:
		var b := 1.0; var h := 4.2; var s := 0.55
		var P := []; var Q := []
		for i in 4:
			var a0 := TAU * i / 4 + PI / 4; var a1 := a0 + PI / 2
			var x0 := Vector3(sin(a0), 0, cos(a0)); var x1 := Vector3(sin(a1), 0, cos(a1))
			var l := Papier.quatre(x0 * b * 1.42, x1 * b * 1.42, x1 * s * 1.42 + Vector3.UP * h, x0 * s * 1.42 + Vector3.UP * h)
			if i % 2: P += l
			else: Q += l
			P.append([x0 * s * 1.75 + Vector3.UP * h, x1 * s * 1.75 + Vector3.UP * h, Vector3.UP * (h + 1.25)])
		Papier.pose(self, P, "f4f0ff"); Papier.pose(self, Q, "cfd8ff")
		Papier.pose(self, Papier.quatre(Vector3(-0.32, 0, 1.03), Vector3(0.32, 0, 1.03), Vector3(0.28, 1.1, 0.93), Vector3(-0.28, 1.1, 0.93)), "ffd25a", 0.5)
		ailes = Formes.noeud(self, Vector3(0, h - 0.25, 1.0))
		for i in 4:                                                  # des ailes de moulinet, pliées vers le milieu
			var g := Formes.noeud(ailes)
			g.rotation.z = PI / 2 * i
			Papier.pose(g, [[Vector3.ZERO, Vector3(2.6, 0.0, 0.05), Vector3(2.6, 1.5, 0.05)], [Vector3.ZERO, Vector3(2.6, 1.5, 0.05), Vector3(1.2, 1.35, 0.55)]], ["5f86f2", "ffd25a"][i % 2])
		Formes.pose(ailes, Formes.boule(0.20, 12), Formes.matiere(Color("fff3c8"), 0.5), Vector3(0, 0, 0.35))
		var c := CylinderShape3D.new(); c.radius = 1.15; c.height = h
		monde._solide(c).reparent(self, false)
		get_child(-1).position = Vector3(0, h / 2, 0)
	func pose_la() -> void:
		global_position = ObjetsN.ile(monde, 2) + Vector3(0.4, 0, -2.3)
		rotation.y = 0.35
	func _process(dt: float) -> void: age += dt; ailes.rotation.z -= dt * (1.4 + 0.5 * sin(age * 0.6))

# ce qui nous transporte : un chemin, un quai à chaque bout ; on monte, on regarde, on arrive
class Passeur extends Sorti:
	var c := Curve3D.new()
	var bout := 0                                             # 0 : au départ ; 1 : à l'arrivée
	var route := false
	var s := 0.0
	var v := 7.5
	var siege := Vector3(0, 0.4, 0)
	var verbe := "monter"
	var _d := Vector3.FORWARD
	func chemin(p: Array) -> void:
		c.bake_interval = 0.4
		for i in p.size():
			var t: Vector3 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
			c.add_point(p[i], -t, t)
	func quai() -> Vector3: return c.sample_baked(0.0 if bout == 0 else c.get_baked_length())
	func depose(_b: int) -> Vector3: return quai()
	func flotte() -> Vector3: return Vector3.UP * 0.10 * sin(age * 1.5)
	func pose_la() -> void:
		var p: Vector3 = monde.heros.global_position
		bout = 0 if c.sample_baked(0.0).distance_to(p) < c.sample_baked(c.get_baked_length()).distance_to(p) else 1
		s = 0.0 if bout == 0 else c.get_baked_length()
		global_position = quai()
		_d = (c.sample_baked(s + (1.5 if bout == 0 else -1.5)) - quai()).normalized()
		rotation.y = atan2(_d.x, _d.z)
		reset_physics_interpolation()
	func _physics_process(dt: float) -> void:
		age += dt
		if not route:
			if monde.histoire.scene or monde.occupe: return
			var la: Vector3 = monde.heros.global_position            # parti sans lui ? Il revient l'attendre du bon côté
			if quai().distance_to(la) > 30.0 and c.sample_baked(c.get_baked_length() if bout == 0 else 0.0).distance_to(la) < 22.0: pose_la()
			global_position = quai() + flotte()
			var h: Heros = monde.heros
			var d := h.global_position - global_position
			if h.controle and h.is_on_floor() and absf(d.y) < 3.0 and Vector2(d.x, d.z).length() < 4.8:
				monde.ui.invite(self, verbe)
				if h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): part()
			return
	func part() -> void:
		route = true
		var h: Heros = monde.heros
		h.controle = false
		h.figer()
		var tw := create_tween()
		var de := h.global_position
		tw.tween_method(func(k): h.global_position = de.lerp(global_position + global_basis * siege, k) + Vector3.UP * 1.3 * sin(PI * k), 0.0, 1.0, 0.05 if Jeu.vite else 0.5)
		await tw.finished
		await vogue()
	func assied(h: Heros) -> void: h.modele.geste = "assis"
	func vogue() -> void:
		var h: Heros = monde.heros
		assied(h)
		var l := c.get_baked_length()
		var sens := 1.0 if bout == 0 else -1.0
		var t := 0.0
		while (s < l if sens > 0 else s > 0.0):
			await monde.get_tree().physics_frame
			if not is_inside_tree(): return
			var dt := get_physics_process_delta_time()
			t += dt
			var r: float = l - s if sens > 0 else s
			s = clampf(s + sens * (v * (60.0 if Jeu.vite else 1.0)) * minf(1.0, 0.15 + t * 0.5) * minf(1.0, 0.15 + r / 5.0) * dt, 0.0, l)
			var p := c.sample_baked(s, true)
			var d := (c.sample_baked(clampf(s + sens * 1.6, 0, l), true) - c.sample_baked(clampf(s - sens * 0.6, 0, l), true)).normalized()
			_d = _d.lerp(d, 1.0 - exp(-3.0 * dt)).normalized()
			global_position = p + flotte()
			penche(dt)
			h.global_position = global_position + global_basis * siege
			h.velocity = Vector3.ZERO; h.vy = 0.0
			h.cap = global_rotation.y
			monde.cam.lacet = lerp_angle(monde.cam.lacet, h.cap + PI, 1.0 - exp(-1.6 * dt))
			for g in monde.get_tree().get_nodes_in_group("gouttes"): if g.global_position.distance_to(h.global_position) < 3.0 and g.has_method("attire"): g.attire()
			en_route(s / l if sens > 0 else 1.0 - s / l)
		bout = 1 - bout
		route = false
		h.modele.geste = ""
		var a := h.global_position; var b := depose(bout)
		h.cap = atan2(b.x - a.x, b.z - a.z)
		var tw := create_tween()
		tw.tween_method(func(k): h.global_position = a.lerp(b, k) + Vector3.UP * 1.4 * sin(PI * k), 0.0, 1.0, 0.05 if Jeu.vite else 0.55)
		await tw.finished
		h.liberer()
		h.controle = true
		arrivee()
	func penche(_dt: float) -> void: rotation = Vector3(-asin(clampf(_d.y, -0.7, 0.7)) * 0.7, atan2(_d.x, _d.z), 0.04 * sin(age * 1.3))
	func en_route(_k: float) -> void: pass
	func arrivee() -> void: pass

# le Bateau : le bateau de papier de tous les enfants
class Bateau extends Passeur:
	func _init(w) -> void: super(w); siege = Vector3(0, 0.82, -0.55); verbe = "embarquer"
	func _ready() -> void:
		var R: Array = monde.infos["objets"].filter(func(x): return x["genre"] == "riviere_lait")[0]["pts"].map(func(p): return Vector3(p[0], p[1], p[2]))
		var q: Array = monde.infos["chemins"]["quais"].map(func(p): return Vector3(p[0], p[1], p[2]))
		var i0 := 0; var i1 := 0
		for i in R.size():
			if R[i].distance_to(q[0]) < R[i0].distance_to(q[0]): i0 = i
			if R[i].distance_to(q[1]) < R[i1].distance_to(q[1]): i1 = i
		var l := []
		for i in range(i0, i1 + 1, 4): l.append(R[i])
		l.append(R[i1])
		chemin(l)
		var B := Vector3(0, 1.45, 2.7); var S := Vector3(0, 1.45, -2.7); var K1 := Vector3(0, 0, 1.4); var K2 := Vector3(0, 0, -1.4)
		var clair := []; var fonce := []; var dedans := []
		for x in [-1.0, 1.0]:
			var m1 := Vector3(x * 1.12, 0.95, 0.75); var m2 := Vector3(x * 1.12, 0.95, -0.75)
			clair += [[B, K1, m1], [S, m2, K2]]
			fonce += Papier.quatre(K1, K2, m2, m1)
			dedans += [[B, m1, Vector3(0, 0.42, 0.9)], [m1, m2, Vector3(0, 0.42, 0)], [S, Vector3(0, 0.42, -0.9), m2], [m1, Vector3(0, 0.42, 0), Vector3(0, 0.42, 0.9)], [m2, Vector3(0, 0.42, -0.9), Vector3(0, 0.42, 0)]]
		Papier.pose(self, clair, "f4f0ff"); Papier.pose(self, fonce, "d3dcff"); Papier.pose(self, dedans, "9fb4f6")
		Papier.pose(self, [[Vector3(-0.10, 0.45, 1.35), Vector3(0.10, 0.45, 0.10), Vector3(0, 3.5, 0.72)], [Vector3(0.10, 0.45, 1.35), Vector3(-0.10, 0.45, 0.10), Vector3(0, 3.5, 0.72)]], "ffd25a", 0.3)
		Formes.pose(self, Formes.boule(0.15, 10), Formes.matiere(Color("fff3c8"), 0.7), Vector3(0, 3.6, 0.72))
	func depose(b: int) -> Vector3:
		var q: Array = monde.infos["chemins"]["quais"][b]
		var i := ObjetsN.ile(monde, 3 if b == 0 else 4)
		return Vector3(q[0], q[1], q[2]).lerp(i, 0.36) + Vector3.UP * 0.15
	func part() -> void: Jeu.son("embarque"); super()
	func en_route(k: float) -> void:
		if fmod(age, 0.16) < 0.017: Formes.particules(monde.lieu, global_position - global_basis.z * 2.4, Color("dfeaff"), 3, 2.0, 0.09, 0.7)
		Nuit.sur_la_riviere(monde, k)

# le Chat : il s'étire d'une île à l'autre, et son dos est un pont
class Chat extends Sorti:
	var fig: Figure
	var tete: Node3D
	var queue: Array[Node3D] = []
	func _init(w, f: Figure) -> void: super(w); fig = f
	func dos(a: float) -> float: return 3.0 * a / 34.5 + 1.5 * sin(PI * clampf((a - 4.0) / 27.5, 0.0, 1.0))      # la hauteur du dos, le long
	func _ready() -> void:
		basis = Basis(fig.u, Vector3.UP, fig.nor)
		var P := []; var Q := []; var R := []
		var n := 14
		for i in n:
			var a0 := lerpf(4.4, 31.4, float(i) / n); var a1 := lerpf(4.4, 31.4, float(i + 1) / n)
			var y0 := dos(a0); var y1 := dos(a1)
			var w0 := 1.05 + 0.55 * sin(PI * float(i) / n); var w1 := 1.05 + 0.55 * sin(PI * float(i + 1) / n)
			P += Papier.quatre(Vector3(a0, y0, -w0), Vector3(a1, y1, -w1), Vector3(a1, y1, w1), Vector3(a0, y0, w0))
			for s in [-1.0, 1.0]:
				var t := Papier.quatre(Vector3(a0, y0, s * w0), Vector3(a1, y1, s * w1), Vector3(a1, y1 - 1.7, s * w1 * 0.55), Vector3(a0, y0 - 1.7, s * w0 * 0.55))
				if i % 2: Q += t
				else: R += t
			R += Papier.quatre(Vector3(a0, y0 - 1.7, -w0 * 0.55), Vector3(a1, y1 - 1.7, -w1 * 0.55), Vector3(a1, y1 - 1.7, w1 * 0.55), Vector3(a0, y0 - 1.7, w0 * 0.55))
		var corps := Papier.maille(P)
		Papier.pose(self, P, "ffb45a", 0.30); Papier.pose(self, Q, "f8a548", 0.30); Papier.pose(self, R, "ee9038", 0.30)
		for s in [-1.0, 1.0]:                                           # la hanche et l'épaule : de grands plis, sur les côtés
			for l in [[4.4, 9.8, 0.0, 6.0], [31.6, 26.4, 3.0, 30.2]]:
				var a0: float = l[0]; var a1: float = l[1]; var y: float = l[2]; var m: float = (a0 + a1) / 2.0
				var w := 1.05 + 0.55 * sin(PI * (m - 4.4) / 27.0)
				var h0 := Vector3(a0, dos(clampf(a0, 4.4, 31.4)) + 0.05, s * w); var h1 := Vector3(a1, dos(a1) + 0.05, s * w); var g := Vector3(m, dos(m) - 1.0, s * (w + 0.75))
				var p0 := Vector3(l[3] - 1.5, y + 0.03, s * (w + 0.35)); var p1 := Vector3(l[3] + 0.9, y + 0.03, s * (w + 0.35)); var b := Vector3(lerpf(m, a1, 0.7), dos(m) - 2.0, s * w * 0.6)
				Papier.pose(self, [[h0, h1, g]], "ffc67a", 0.30); Papier.pose(self, [[h0, g, p0], [g, p1, p0]], "f8a548", 0.30); Papier.pose(self, [[h1, b, g], [g, b, p1]], "ee9038", 0.30)
				Papier.pose(self, [[p0, p1, Vector3(l[3] - 0.3, y + 0.5, s * (w + 0.95))], [p0, Vector3(l[3] - 0.3, y + 0.5, s * (w + 0.95)), Vector3(l[3] - 0.3, y + 0.03, s * (w + 1.3))]], "fff3e0", 0.30)
		for i in 4:                                                    # des rayures, pliées sur le dos
			var a := 9.0 + 5.2 * i
			var w := 1.05 + 0.55 * sin(PI * (a - 4.4) / 27.0)
			Papier.pose(self, [[Vector3(a, dos(a) + 0.03, -w), Vector3(a + 0.9, dos(a + 0.9) + 0.03, -w), Vector3(a + 0.45, dos(a + 0.45) + 0.03, w * 0.5)]], "d9702a", 0.05)
		tete = Formes.noeud(self, Vector3(32.4, dos(31.4) + 1.35, 3.1))
		var T := Vector3(0, 0.95, 0); var J := Vector3(0, -0.95, 0.25)
		var G := Vector3(-1.35, 0.25, 0); var D := Vector3(1.35, 0.25, 0); var N_ := Vector3(0, 0.0, 0.95)
		Papier.pose(tete, [[G, T, N_], [T, D, N_]], "ffc67a", 0.30); Papier.pose(tete, [[G, N_, J], [N_, D, J]], "fff3e0", 0.35)
		Papier.pose(tete, [[G, J, Vector3(0, 0, -0.9)], [J, D, Vector3(0, 0, -0.9)], [D, T, Vector3(0, 0, -0.9)], [T, G, Vector3(0, 0, -0.9)]], "ee9038", 0.30)
		for s in [-1.0, 1.0]:
			Papier.pose(tete, [[Vector3(s * 1.30, 0.28, 0), Vector3(s * 0.35, 0.80, 0.1), Vector3(s * 1.20, 1.60, 0.05)]], "f8a548", 0.30)
			Papier.pose(tete, [[Vector3(s * 1.12, 0.44, 0.06), Vector3(s * 0.62, 0.72, 0.14), Vector3(s * 1.10, 1.26, 0.10)]], "ff9fb0", 0.2)
			var o := Formes.pose(tete, Formes.gelule(0.05, 0.42), Formes.matiere(Color("4a2a18"), 0.0, false), Vector3(s * 0.55, 0.22, 0.60), Vector3.ONE, Vector3(0, s * 0.6, PI / 2 + s * 0.20))      # il dort à moitié
			o.material_override.set_shader_parameter("vivant", 1.0)
			for k in 2: Formes.pose(tete, Formes.gelule(0.022, 1.0), Formes.matiere(Color("fff8ea"), 0.3, false), Vector3(s * 1.15, -0.10 - 0.16 * k, 0.55), Vector3.ONE, Vector3(0, 0, PI / 2 + s * (0.10 - 0.22 * k)))
		Formes.pose(tete, Formes.boule(0.12, 10), Formes.matiere(Color("ff7f8f"), 0.2), Vector3(0, 0.02, 0.98), Vector3(1.2, 0.8, 0.8))
		var p: Node3D = self
		for i in 7:                                                   # la queue, un pli après l'autre
			var g := Formes.noeud(p, Vector3(4.5, dos(4.5) - 0.3, -1.5) if i == 0 else Vector3(0, 1.05, 0))
			var w := 0.42 - 0.035 * i; var w2 := 0.42 - 0.035 * (i + 1)
			var tr := []
			for k in 4:
				var a0 := TAU * k / 4; var a1 := TAU * (k + 1) / 4
				tr += Papier.quatre(Vector3(cos(a0) * w, 0, sin(a0) * w), Vector3(cos(a1) * w, 0, sin(a1) * w), Vector3(cos(a1) * w2, 1.1, sin(a1) * w2), Vector3(cos(a0) * w2, 1.1, sin(a0) * w2))
			if i == 6: tr = tr.map(func(t): return t.map(func(v): return Vector3(v.x * (1.0 - v.y / 1.1), v.y, v.z * (1.0 - v.y / 1.1))))
			Papier.pose(g, tr, "ffb45a" if i % 2 else "f8a548" if i < 6 else "fff3e0", 0.30)
			queue.append(g)
			p = g
		# on marche dessus : une dalle un peu plus épaisse que le papier
		var f := PackedVector3Array()
		for t in P: for v in t: f.append(v)
		for s in [-1.0, 1.0]:
			for i in n:
				var a0 := lerpf(4.4, 31.4, float(i) / n); var a1 := lerpf(4.4, 31.4, float(i + 1) / n)
				var w0 := 1.05 + 0.55 * sin(PI * float(i) / n); var w1 := 1.05 + 0.55 * sin(PI * float(i + 1) / n)
				for t in Papier.quatre(Vector3(a0, dos(a0), s * w0), Vector3(a1, dos(a1), s * w1), Vector3(a1, dos(a1) - 1.7, s * w1 * 0.55), Vector3(a0, dos(a0) - 1.7, s * w0 * 0.55)): for v in t: f.append(v)
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(f)
		monde._solide(sh).reparent(self, false)
		get_child(-1).transform = Transform3D.IDENTITY
	func pose_la() -> void: global_position = fig.global_position
	func arrive(_de: Vector3) -> void:                                  # il s'étire
		var tw := create_tween()
		scale = Vector3(0.12, 0.4, 0.5)
		Jeu.son("miaou")
		tw.tween_property(self, "scale", Vector3(1.04, 1.0, 1.0), 0.02 if Jeu.vite else 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector3.ONE, 0.02 if Jeu.vite else 0.4)
		await tw.finished
	func _process(dt: float) -> void:
		age += dt
		tete.rotation = Vector3(0.05 * sin(age * 0.9), 0.25 * sin(age * 0.5), 0.10 * sin(age * 0.7))
		for i in queue.size(): queue[i].rotation = Vector3(0, 0, (0.55 if i == 0 else 0.20 - 0.10 * i) + 0.12 * sin(age * 1.4 - i * 0.6))

# l'Oiseau : la grande sœur de Plume. Du nid à la lune
class Oiseau extends Passeur:
	var corps: Corps
	func _init(w) -> void: super(w); siege = Vector3(0, 1.02, -0.25); verbe = "grimper sur son dos"; v = 10.0
	func _ready() -> void:
		var f := ObjetsN.ile(monde, 6); var l := Vector3(monde.infos["chemins"]["lune"][0], monde.infos["chemins"]["lune"][1], monde.infos["chemins"]["lune"][2])
		chemin([f + Vector3(4.2, 1.2, -4.2), f + Vector3(9.0, 3.0, 6.0), f + Vector3(8, 6.0, 22), f + Vector3(24, 11.0, 34), Vector3(l.x + 12, l.y + 4.0, l.z + 30), Vector3(l.x + 26, l.y + 6.0, l.z + 8), Vector3(l.x + 18, l.y + 3.0, l.z - 9), Vector3(l.x + 4.0, l.y - 2.6, l.z - 6.0)])
		corps = Corps.new("plume", true)
		add_child(corps)
		corps.scale = Vector3.ONE * 8.0
		corps.position.y = 0.6
		for m in corps.matieres: m.set_shader_parameter("teinte", Color("a9c0ff"))
	func depose(b: int) -> Vector3:
		return ObjetsN.ile(monde, 6) + Vector3(1.6, 0.15, -2.2) if b == 0 else Vector3(monde.infos["chemins"]["lune"][0], monde.infos["chemins"]["lune"][1], monde.infos["chemins"]["lune"][2]) + Vector3(1.6, -5.2, 0)
	func flotte() -> Vector3: return Vector3.UP * (0.35 * sin(age * 2.0) if route else 0.12 * sin(age * 1.5))
	func _process(dt: float) -> void:
		var bat := sin(age * (3.4 if route else 1.8)) * (0.62 if route else 0.16)
		corps.os["aileG"].rotation = Vector3(0, 0, bat + (0.10 if route else 0.42))
		corps.os["aileD"].rotation = Vector3(0, 0, -bat - (0.10 if route else 0.42))
		corps.os["tete"].rotation = Vector3(0.06 * sin(age * 1.1), 0.25 * sin(age * 0.6), 0)
		corps.vit(dt)
	func part() -> void: Jeu.son("grande_aile"); super()
	func en_route(_k: float) -> void: if fmod(age, 0.92) < 0.017: Jeu.son("grande_aile", randf_range(0.9, 1.05), 0.6)
	func arrivee() -> void: if bout == 1: Nuit.sur_la_lune(monde)

# Celle qui n'a pas de nom : un petit bonhomme de papier, un béret, un pinceau
class Petit extends Sorti:
	var tete: Node3D
	var bras: Node3D
	func _ready() -> void:
		var b := 0.46; var P := []
		var h := Vector3(0, 1.05, 0)
		for i in 5:
			var a0 := TAU * i / 5; var a1 := TAU * (i + 1) / 5
			P.append([Vector3(sin(a0) * b, 0.10, cos(a0) * b), Vector3(sin(a1) * b, 0.10, cos(a1) * b), h])
		Papier.pose(self, P, "ffd25a", 0.25)
		tete = Formes.noeud(self, Vector3(0, 1.22, 0))
		var T := []
		for i in 6:
			var a0 := TAU * i / 6; var a1 := TAU * (i + 1) / 6
			var x0 := Vector3(sin(a0), 0, cos(a0)) * 0.40; var x1 := Vector3(sin(a1), 0, cos(a1)) * 0.40
			T += [[x0, x1, Vector3(0, 0.36, 0)], [x1, x0, Vector3(0, -0.34, 0)]]
		Papier.pose(tete, T, "fff6e4", 0.25)
		var B := []
		for i in 7:                                                   # un béret : une galette, un peu de travers, et sa petite queue
			var a0 := TAU * i / 7; var a1 := TAU * (i + 1) / 7
			var x0 := Vector3(sin(a0), 0, cos(a0)); var x1 := Vector3(sin(a1), 0, cos(a1))
			B += Papier.quatre(x0 * 0.36 + Vector3(0, 0.10, 0), x1 * 0.36 + Vector3(0, 0.10, 0), x1 * 0.60 + Vector3(-0.06, 0.24, -0.04), x0 * 0.60 + Vector3(-0.06, 0.24, -0.04))
			B.append([x0 * 0.60 + Vector3(-0.06, 0.24, -0.04), x1 * 0.60 + Vector3(-0.06, 0.24, -0.04), Vector3(-0.08, 0.36, -0.06)])
		var be := Papier.pose(tete, B, "8fb0ff", 0.25)
		Formes.pose(be, Formes.cylindre(0.025, 0.018, 0.12, 6), Formes.matiere(Color("8fb0ff"), 0.2), Vector3(-0.08, 0.41, -0.06))
		be.rotation = Vector3(-0.10, 0, 0.16)
		for s in [-1.0, 1.0]:
			Formes.pose(tete, Formes.boule(0.045, 10), Formes.matiere(Color("2a2a5a"), 0.0, false), Vector3(s * 0.13, 0.0, 0.335), Vector3(1, 1.5, 0.6))
			Formes.pose(tete, Formes.boule(0.05, 10), Formes.matiere(Color("ffb0a0"), 0.2, false), Vector3(s * 0.24, -0.09, 0.27), Vector3(1.2, 0.7, 0.5))
			Papier.pose(self, [[Vector3(s * 0.10, 0.12, 0.1), Vector3(s * 0.30, 0.12, 0.1), Vector3(s * 0.22, -0.16, 0.22)]], "8fb0ff", 0.2)
		bras = Formes.noeud(self, Vector3(0.22, 0.82, 0.05))
		Papier.pose(bras, [[Vector3(0, 0.08, 0), Vector3(0, -0.10, 0), Vector3(0.44, 0.0, 0.05)]], "ffd25a", 0.25)
		Formes.pose(bras, Formes.cylindre(0.030, 0.022, 0.80, 8), Formes.matiere(Color("c98a52"), 0.2), Vector3(0.46, 0.16, 0.05), Vector3.ONE, Vector3(0, 0, -0.35))
		Formes.pose(bras, Formes.boule(0.075, 10), Formes.matiere(Color("ff8f5a"), 0.5), Vector3(0.62, 0.56, 0.05), Vector3(1, 1.6, 1))
		Papier.pose(self, [[Vector3(-0.22, 0.90, 0.05), Vector3(-0.22, 0.72, 0.05), Vector3(-0.60, 0.62, 0.10)]], "ffd25a", 0.25)
	func pose_la() -> void:
		var l: Array = monde.infos["chemins"]["lune"]
		global_position = Vector3(l[0], l[1], l[2]) + Vector3(-2.6, -5.04, 0.6)
		scale = Vector3.ONE * 1.05
	func _process(dt: float) -> void:
		age += dt
		var h: Vector3 = monde.heros.global_position - global_position
		if h.length() < 14.0: rotation.y = lerp_angle(rotation.y, atan2(h.x, h.z), 1.0 - exp(-3.0 * dt))
		tete.rotation = Vector3(0.06 * sin(age * 1.7), 0, 0.14 * sin(age * 1.1))
		bras.rotation.z = 0.35 + 0.55 * maxf(0.0, sin(age * 0.8)) * sin(age * 7.0) * 0.6
		position.y += 0.0

# ---------------------------------------------------------------- la rivière de lait d'étoiles, et le garde du vide
class Riviere extends Node3D:
	var monde
	var o: Dictionary
	var _ref := 0.0
	var _k := 0
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _ready() -> void:
		var p: Array = o["pts"].map(func(q): return Vector3(q[0], q[1], q[2]))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s := 0.0
		var L := []
		for i in p.size():
			var d: Vector3 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
			var c := d.cross(Vector3.UP).normalized()
			if i > 0: s += p[i].distance_to(p[i - 1])
			var w := 3.4 + 0.7 * sin(s * 0.11) + 5.0 * smoothstep(14.0, 0.0, float(mini(i, p.size() - 1 - i)))      # (très large au bout : elle se perd dans le ciel)
			L.append([p[i] - c * w, p[i] + c * w, s])
		for i in L.size() - 1:
			for j in 8:
				var x0 := j / 8.0; var x1 := (j + 1) / 8.0
				var a: Array = L[i]; var b: Array = L[i + 1]
				var q := [[a[0].lerp(a[1], x0), x0, a[2]], [a[0].lerp(a[1], x1), x1, a[2]], [b[0].lerp(b[1], x1), x1, b[2]], [b[0].lerp(b[1], x0), x0, b[2]]]
				for k in [0, 1, 2, 0, 2, 3]: st.set_uv(Vector2(q[k][1], q[k][2])); st.set_normal(Vector3.UP); st.add_vertex(q[k][0])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/riviere_lait.gdshader")
		m.render_priority = 101
		m.set_shader_parameter("longueur", s)
		var x := Formes.pose(self, st.commit(), m)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.extra_cull_margin = 2.0
	func _physics_process(_dt: float) -> void:                          # le fond suit : on ne tombe pas trois secondes pour rien. S'il y a une île dessous, on la laisse venir
		var h: Heros = monde.heros
		if h.is_on_floor() or h.etat == Heros.E.VENT or h.etat == Heros.E.FIGE: _ref = h.global_position.y
		_k -= 1
		if _k > 0: return
		_k = 6
		var p := h.global_position
		var sous := h._rayon(p, p - Vector3.UP * 75.0)
		monde.fond = -60.0 if not sous.is_empty() else _ref - 15.0

# ---------------------------------------------------------------- Mouchette, l'éteignoir de laiton
class Mouchette extends Node3D:
	var monde
	var fig: Figure
	var corps: Node3D
	var oeil := []
	var paupieres := []
	var pieds := []
	var chapeau: Node3D
	var age := randf() * 6.0
	var etat := "assise"
	var humeur := "vexee"                                       # vexee, fatiguee, dort
	var _v := Vector3.ZERO
	var _t := 0.0
	static func assise(w, f: Figure, i: int) -> void:
		var x := Mouchette.new()
		x.monde = w; x.fig = f
		x.position = f.ou(f.etoiles[i].position.x, f.etoiles[i].position.y + 0.55, 0.15)
		x.rotation.y = atan2(f.nor.x, f.nor.z)
		w.lieu.add_child(x)
	func _ready() -> void:
		if monde: add_to_group("mouchette")
		corps = Formes.noeud(self)
		var laiton := Formes.matiere(Color("f0bb4e"), 0.28); var clair := Formes.matiere(Color("ffe59a"), 0.32); var noir := Formes.matiere(Color("33304a"), 0.0, false)
		for m in [laiton, clair, noir]: m.set_shader_parameter("vivant", 1.0)
		chapeau = Formes.noeud(corps, Vector3(0, 0.23, 0))
		Formes.pose(chapeau, Formes.tour([Vector2(0.44, 0.0), Vector2(0.47, 0.05), Vector2(0.44, 0.11), Vector2(0.36, 0.20), Vector2(0.27, 0.46), Vector2(0.17, 0.76), Vector2(0.09, 0.98), Vector2(0.0, 1.03)], 24), laiton)
		Formes.pose(chapeau, Formes.boule(0.10, 12), clair, Vector3(0, 1.08, 0))
		var t := TorusMesh.new()
		t.inner_radius = 0.42; t.outer_radius = 0.50; t.rings = 28; t.ring_segments = 10
		Formes.pose(chapeau, t, clair, Vector3(0, 0.05, 0))
		# le manche, qui lui fait une queue en crosse
		var q := [Vector3(0, 0.22, -0.36), Vector3(0, 0.30, -0.70), Vector3(0, 0.52, -0.98), Vector3(0, 0.86, -1.05), Vector3(0, 1.10, -0.92), Vector3(0, 1.12, -0.74)]
		for i in q.size() - 1: Compas.Anneau._barre(chapeau, q[i], q[i + 1], 0.045, laiton)
		Formes.pose(corps, Formes.boule(0.34, 18), Formes.matiere(Color("4a4470")), Vector3(0, 0.16, 0), Vector3(1.05, 0.72, 1.05))      # ce qu'il y a dessous : de la nuit, et deux yeux
		for s in [-1.0, 1.0]:
			var e := Formes.pose(corps, Formes.boule(0.105, 14), Formes.matiere(Color("fff8e0"), 0.35, false), Vector3(s * 0.135, 0.13, 0.31), Vector3(1, 1.25, 0.55))
			var p := Formes.pose(e, Formes.boule(0.055, 10), noir, Vector3(0, 0, 0.085))
			oeil.append(p)
			paupieres.append(Formes.pose(corps, Formes.boule(0.115, 12), Formes.matiere(Color("6a62a0"), 0.0, false), Vector3(s * 0.135, 0.13, 0.315), Vector3(1.05, 0.01, 0.62)))
			pieds.append(Formes.pose(corps, Formes.boule(0.10, 12), laiton, Vector3(s * 0.16, -0.08, 0.06), Vector3(1, 0.7, 1.4)))
		for m in corps.get_children(): if m is MeshInstance3D and m.material_override is ShaderMaterial: m.material_override.set_shader_parameter("vivant", 1.0)
		if monde and Jeu.fait("mouchette_part") and monde.nom == "nuit": queue_free()
	func file() -> void:                                         # délogée : elle saute en l'air et s'en va, vexée
		if etat == "file": return
		etat = "file"; _t = 0.0
		_v = fig.nor * 3.0 + fig.u * 4.0 + Vector3.UP * 9.0
		Jeu.son("mouchette")
		Formes.particules(monde.lieu, global_position, Color("ffd98a"), 14, 5.0)
		Nuit.mouchette(monde, fig.n)
	func s_en_va() -> void:                                      # elle part vivre à l'observatoire, sur ses petits pieds
		etat = "file"; humeur = "fatiguee"; _t = 0.0
		_v = Vector3(3.0, 6.0, 3.0)
		Jeu.son("mouchette", 0.8)
	func _process(dt: float) -> void:
		age += dt
		var ferme := 1.0 if fposmod(age, 3.7) < 0.13 else 0.0
		if humeur == "fatiguee": ferme = maxf(ferme, 0.62)
		if humeur == "dort": ferme = 1.0
		for i in 2: paupieres[i].scale.y = lerpf(0.01, 1.32, ferme)
		match etat:
			"assise":
				corps.position.y = 0.03 * sin(age * 2.0)
				chapeau.rotation = Vector3(0.05 * sin(age * 1.3), 0, 0.06 * sin(age * 0.9))
				for i in 2: pieds[i].position.y = -0.08 + 0.05 * sin(age * 4.0 + i * PI)
				var h: Vector3 = monde.heros.global_position + Vector3.UP - global_position if monde else Vector3(sin(age * 0.8), 0.2, 2.0)      # (dans le carnet, elle regarde ailleurs)
				var l := (global_basis.inverse() * h if monde else h).normalized()
				for x in oeil: x.position = Vector3(l.x * 0.045, l.y * 0.045, 0.085)
			"file":
				_t += dt
				_v.y -= 9.0 * dt
				if _t > 0.55: _v = _v.lerp(Vector3(0, 17.0, 0), 1.0 - exp(-2.0 * dt))
				global_position += _v * dt
				corps.rotation.y += dt * 9.0
				if _t > 3.0: queue_free()
			"marche":
				for i in 2: pieds[i].position = Vector3([-0.16, 0.16][i], -0.08 + 0.07 * maxf(0.0, sin(age * 12.0 + i * PI)), 0.06 + 0.12 * cos(age * 12.0 + i * PI))
				corps.position.y = 0.05 * absf(sin(age * 12.0))
				chapeau.rotation.z = 0.10 * sin(age * 12.0)
			"dort":
				chapeau.rotation = Vector3(0.20 + 0.04 * sin(age * 1.4), 0, 0)
				corps.position.y = 0.015 * sin(age * 1.4)
