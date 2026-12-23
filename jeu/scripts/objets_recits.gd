class_name ObjetsH
# Ce qu'on voit des histoires de chacun dans le monde. Les conversations et le carnet sont dans recits.gd ; le fil de chacun : docs/recits.md
# Les brouillons qui ont un nom (Pâté, Mie, Copeau, Pique, Huit-Plis, le petit doute), l'ombre de Lilas, le bateau d'Indigo,
# la colline de Pistache, le ciel de la Fête, la cachette de Fusain, et le Roi quand il nous suit.

const BOUEES := 18                         # à la régate : deux tours, neuf portes par tour
const CHAPEAUX := {"chat": "Les oreilles de chat", "copeau": "Le copeau enroulé", "casquette": "La casquette du père d'Indigo"}

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"pate": return Pate.new(monde, o)
		"mie": return Mie.new(monde, o)
		"copeau": return Copeau.new(monde, o)
		"pique": return Pique.new(monde, o)
		"huitplis": return HuitPlis.new(monde, o)
		"doute": return Doute.new(monde, o)
		"colline": return Colline.new(monde, o)
		"ombre_lilas": return OmbreLilas.new(monde, o)
		"cachette": return Cachette.new(monde, o)
		"indigo_lac": return Mouillage.new(monde, o)
		"ciel_fete": return Ciel.new(monde, o)
	return null

# --------------------------------------------------------------------------- de petits outils
static func sol(monde, p: Vector3, haut := 5.0, bas := 16.0) -> Vector3:       # le sol sous un point (INF : il n'y en a pas)
	var r: Dictionary = monde.heros._rayon(p + Vector3.UP * haut, p + Vector3.DOWN * bas)
	return r.position if not r.is_empty() else Vector3.INF
static func flaque(taille := 2.8) -> MeshInstance3D:                            # une ombre qui vit toute seule
	var f := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(taille, taille)
	f.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ombre.gdshader")
	m.render_priority = 101
	f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f
static func feuille(image: Texture2D, vent := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/feuille.gdshader")
	m.set_shader_parameter("image", image)
	m.set_shader_parameter("vent", vent)
	return m
static func papier(l: float, h: float, n := 8) -> ArrayMesh:                    # une feuille debout, le bas à y = 0, vue des deux côtés
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n:
		for i in n:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u: float = float(i + q[0]) / n; var v: float = float(j + q[1]) / n
				st.set_uv(Vector2(u, 1.0 - v)); st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3((u - 0.5) * l, v * h, 0))
	return st.commit()
static func donne_chapeau(n: String, monde) -> void:
	Jeu.partie["achats"]["chapeau:" + n] = 1
	Jeu.partie["porte"]["chapeau"] = n
	monde.heros.modele.habille()
	Jeu.son("cadeau")
	Formes.particules(monde.lieu, monde.heros.global_position + Vector3.UP * 2.0, Color("ffd84a"), 22, 5.0)
	Jeu.sauver()
	if not Jeu.vite: monde.ui.nouveau("Un chapeau", CHAPEAUX[n], "Mimosa te le garde", "Il remplace le béret. Tu peux en changer quand tu veux, dans le carnet (Affaires) ou chez Mimosa.")

# --------------------------------------------------------------------------- quelqu'un à qui on parle, et qui ne fait pas de mal
class Quidam extends AnimatableBody3D:
	var monde
	var o: Dictionary
	var qui := ""
	var corps: Corps
	var tourne: Node3D                       # ce qui se tourne vers Ocre
	var age := randf() * 5.0
	var portee := 2.5
	var regarde := true
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
		sync_to_physics = false
	func _ready() -> void:
		add_to_group("parleurs")
		collision_layer = 1
		collision_mask = 0
		tourne = Formes.noeud(self)
		bati()
	func bati() -> void: pass
	func habille(n: String, taille := 1.0, r := 0.42, h := 1.0) -> void:
		if corps: corps.queue_free()
		corps = Corps.new(n, true)
		corps.scale = Vector3.ONE * taille
		tourne.add_child(corps)
		if r > 0.0 and get_node_or_null("bute") == null:
			var c := CollisionShape3D.new()
			c.name = "bute"
			var k := CylinderShape3D.new()
			k.radius = r; k.height = h
			c.shape = k
			c.position.y = h / 2
			add_child(c)
	func libre() -> bool: return not monde.occupe and not monde.histoire.scene
	func plat() -> Vector3: return (monde.heros.global_position - global_position) * Vector3(1, 0, 1)
	func vise() -> float: return atan2(plat().x, plat().z) - global_rotation.y
	func pres() -> bool:
		var h: Heros = monde.heros
		return libre() and plat().length() < portee and absf(h.global_position.y - global_position.y) < 1.6 and h.etat == Heros.E.SOL
	func propose(mot := "parler") -> bool:      # l'invite, et vrai quand on appuie
		if not pres(): return false
		monde.ui.invite(self, mot)
		return monde.heros.controle and Input.is_action_just_pressed("parler")
	func _physics_process(dt: float) -> void:
		if plat().length() > 60.0: return
		age += dt
		if corps:
			corps.vit(dt)
			if regarde and plat().length() < 9.0: tourne.rotation.y = rotate_toward(tourne.rotation.y, wrapf(vise(), -PI, PI), 4.0 * dt)
		joue(dt)
	func joue(_dt: float) -> void: pass

# --------------------------------------------------------------------------- Pâté : une tache qui devait être un chat (le bourg)
class Pate extends Quidam:
	var mode := ""                           # arbre, tombe, tache, chat
	var perche := Vector3.ZERO
	var place := Vector3.ZERO
	var t := 0.0
	var _miaule := 1.0
	var _tour := []
	var _i := 0
	var _marche := 0.0
	var _dort := 0.0
	var _arbre: Node3D
	func bati() -> void:
		qui = "pate"
		place = Vector3(o["place"][0], o["place"][1], o["place"][2])
		perche = position
		if Jeu.fait("pate"): _chat(); return
		habille("tache", 0.78, 0.0)
		if Jeu.fait("pate_vu"): _pose()
		else:
			mode = "arbre"
			regarde = false
			add_to_group("frappable")
	var rayon := 1.1
	func coeur() -> Vector3: return Vector3(global_position.x, place.y + 1.0, global_position.z)         # (on tape sur le tronc)
	func frappe(_g: String, _h) -> void: secoue()
	func _pose() -> void:
		mode = "tache"
		regarde = true
		position = place
		_butoir(0.34, 0.8)
		if Jeu.a_couleur("orange"): _a_peindre()
	func _butoir(r: float, h: float) -> void:
		if get_node_or_null("bute"): return
		var c := CollisionShape3D.new()
		c.name = "bute"
		var k := CylinderShape3D.new()
		k.radius = r; k.height = h
		c.shape = k; c.position.y = h / 2
		add_child(c)
	func _a_peindre() -> void:
		if get_node_or_null("poil"): return
		var p := Poil.new(monde, {"genre": "pate_poil", "id": 0})
		p.name = "poil"; p.pate = self
		add_child(p)
	func secoue() -> void:
		if mode != "arbre": return
		mode = "tombe"
		remove_from_group("frappable")
		Jeu.son("feuille", 0.8)
		Formes.particules(monde.lieu, perche, Color("7fb850"), 26, 4.0, 0.12)
		var a := global_position
		var tw := create_tween()
		tw.tween_method(func(k: float): global_position = a.lerp(place, k) + Vector3.UP * (1.2 * sin(k * PI)), 0.0, 1.0, 0.75)
		tw.parallel().tween_property(corps, "rotation:x", TAU, 0.7)
		tw.tween_callback(func(): Jeu.son("splotch", 1.4, 0.7); Formes.particules(monde.lieu, place, Color("3a3440"), 14, 3.5, 0.10); corps.scale = Vector3(1.15, 0.35, 1.15) * 0.78)
		tw.tween_property(corps, "scale", Vector3.ONE * 0.78, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		if not is_inside_tree(): return
		corps.rotation.x = 0.0
		_pose()
		await Recits.pate(monde.histoire, self)
	func _chat() -> void:
		mode = "chat"
		regarde = true
		habille("chat", 1.0, 0.36, 0.9)
		position = place
		_tour = o["tour"].map(func(q): return Vector3(q[0], q[1], q[2]))
	func change() -> void:                      # de l'orange : la goutte devient un chat
		mode = "change"
		var p := get_node_or_null("poil")
		if p: p.queue_free()
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("f4953c"), 40, 5.0, 0.13)
		Jeu.son("pigment", 1.3)
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3(0.5, 1.25, 0.5), 0.35)
		tw.tween_property(corps, "scale", Vector3(1.2, 0.2, 1.2), 0.18)
		tw.tween_callback(func(): _chat(); corps.scale = Vector3(1.2, 0.2, 1.2))
		tw.tween_property(self, "t", 0.0, 0.02)
		await tw.finished
		var tw2 := create_tween()
		tw2.tween_property(corps, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		corps.mine("sourire", 1.2)
	func joue(dt: float) -> void:
		t += dt
		match mode:
			"arbre":
				corps.rotation.z = 0.10 * sin(age * 9.0)
				corps.mine("humeur", -0.9)
				var o1: Corps.Os = corps.os["pointe"]
				o1.rotation = Vector3(0.3 * sin(age * 6.0), 0, 0.3 * sin(age * 4.3))
				_miaule -= dt
				var h: Heros = monde.heros
				var d := Vector2(h.global_position.x - global_position.x, h.global_position.z - global_position.z).length()
				if _miaule <= 0.0 and d < 26.0 and libre():
					_miaule = randf_range(3.5, 6.0)
					Jeu.son("miaou", 1.25, clampf(1.0 - d / 30.0, 0.1, 0.8))
					Formes.particules(monde.lieu, global_position, Color("3a3440"), 3, 1.0, 0.07)
				if d < 2.4 and h.etat == Heros.E.SOL and libre():
					monde.ui.invite(self, "secouer l'arbre")
					if h.controle and Input.is_action_just_pressed("parler"): h.coup = 0.3; secoue()
			"tache":
				var e := sin(age * 5.0)
				corps.scale = Vector3(1.0 - 0.05 * e, 1.0 + 0.08 * e, 1.0 - 0.05 * e) * 0.78
				var o2: Corps.Os = corps.os["pointe"]
				o2.rotation = Vector3(0.2 * sin(age * 4.0), 0, 0.2 * sin(age * 3.1))
				corps.mine("humeur", -0.2)
				if not get_node_or_null("poil") and Jeu.a_couleur("orange"): _a_peindre()
				if propose(): Recits.pate(monde.histoire, self)
			"chat": _vie_de_chat(dt)
	func _vie_de_chat(dt: float) -> void:
		var os_: Dictionary = corps.os
		var but: Vector3 = _tour[_i]
		var d := (but - global_position) * Vector3(1, 0, 1)
		var loin := plat().length()
		var bouge := _marche > 0.0 and d.length() > 0.15 and loin > 2.0 and libre()
		_dort = maxf(0.0, _dort - dt)
		if _marche > 0.0 and d.length() <= 0.15: _marche = 0.0; _i = (_i + 1) % _tour.size(); t = 0.0; _dort = randf_range(6.0, 16.0) if randf() < 0.45 else 0.0
		if _marche <= 0.0 and t > 7.0 + _dort: _marche = 1.0; t = 0.0
		regarde = not bouge and _dort <= 0.0
		var q := 0.0
		if bouge:
			var pas := d.normalized() * minf(d.length(), 1.5 * dt)
			global_position += Vector3(pas.x, 0, pas.z)
			var s := ObjetsH.sol(monde, global_position, 1.2, 3.0)
			if s != Vector3.INF: global_position.y = lerpf(global_position.y, s.y, 0.3)
			tourne.rotation.y = rotate_toward(tourne.rotation.y, wrapf(atan2(d.x, d.z) - global_rotation.y, -PI, PI), 5.0 * dt)
			q = 1.0
		var c := age * 9.0
		os_["corps"].position.y = 0.0 + q * 0.035 * absf(sin(c))
		os_["corps"].rotation = Vector3(0, 0, q * 0.06 * sin(c))
		for k in [["piedG", 1.0], ["piedD", -1.0]]: os_[k[0]].rotation = Vector3(q * 0.6 * sin(c + (0.0 if k[1] > 0 else PI)), 0, 0)
		os_["queue"].rotation = Vector3(0, 0.35 * sin(age * 1.7), 0.12 * sin(age * 1.1))
		os_["queue2"].rotation = Vector3(0, 0.30 * sin(age * 1.7 - 0.7), 0.25 * sin(age * 1.3))
		os_["queue3"].rotation = Vector3(0.3 * sin(age * 2.1 - 1.2), 0, 0.4 * sin(age * 1.7 - 1.2))
		var tic := maxf(0.0, sin(age * 0.9) - 0.93) * 8.0
		os_["orG"].rotation = Vector3(0, 0, -0.35 * tic); os_["orD"].rotation = Vector3(0, 0, 0.25 * tic)
		corps.mine("sourire", 0.9)
		corps.mine("ouvert", 0.0 if _dort > 0.0 and loin > 3.0 else 1.0)
		if corps.scale.y > 0.98: corps.scale = Vector3.ONE * (1.0 + (0.02 * sin(age * 2.2) if _dort > 0.0 else 0.0))
		if propose(): _dort = 0.0; Jeu.son("miaou", randf_range(1.1, 1.4), 0.7); Recits.pate(monde.histoire, self)
	class Poil extends ObjetsC.Peignable:
		var pate
		func construit() -> void:
			couleur = "orange"
			portee = 2.0
		func consigne() -> String: return "peindre Pâté"
		func refus() -> String: return "« Pas celle-là ! De l'orange, s'il te plaît. »"
		func touche(p: Vector3) -> bool: return p.distance_to(global_position + Vector3.UP * 0.5) < 1.2
		func peint_en(_c: String, _p: Vector3) -> void:
			remove_from_group("peignables")
			if not Jeu.fait("pate_vu"): Jeu.faire("pate_vu")
			pate.change()
			Recits.pate_peinte(monde.histoire, pate)

# --------------------------------------------------------------------------- Mie : une gomme, et une page noircie (le Grand Pays)
class Page extends Node3D:                  # la grande feuille, posée sur l'herbe : elle suit le terrain
	const L := 11.0
	const H := 8.0
	var monde
	var m: MeshInstance3D
	var masque := Image.create(220, 160, false, Image.FORMAT_L8)
	var tex: ImageTexture
	var _vu := 0.0
	func pose(w) -> bool:
		monde = w
		if ObjetsH.sol(w, global_position) == Vector3.INF: return false
		var nx := 34; var nz := 26
		var pts := []
		for j in nz + 1:
			for i in nx + 1:
				var q := to_global(Vector3((float(i) / nx - 0.5) * L, 0, (float(j) / nz - 0.5) * H))
				var s := ObjetsH.sol(w, q, 4.0, 8.0)
				pts.append(to_local(s if s != Vector3.INF else q) + Vector3.UP * 0.05)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in nz:
			for i in nx:
				for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.set_uv(Vector2(float(i + c[0]) / nx, float(j + c[1]) / nz))
					st.add_vertex(pts[(j + c[1]) * (nx + 1) + i + c[0]])
		st.generate_normals()
		m = MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/page_mie.gdshader")
		mat.set_shader_parameter("image", load("res://assets/recits/page_mie.png"))
		tex = ImageTexture.create_from_image(masque)
		mat.set_shader_parameter("masque", tex)
		mat.set_shader_parameter("montre", 1.0 if Jeu.fait("mie") else 0.0)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		return true
	func sur(p: Vector3, marge := 0.0) -> bool:
		var q := to_local(p)
		return absf(q.x) < L / 2 + marge and absf(q.z) < H / 2 + marge and absf(q.y) < 2.5
	func gomme(p: Vector3, r := 0.42) -> void:       # Mie est passée là
		var q := to_local(p)
		var x := (q.x / L + 0.5) * masque.get_width(); var y := (q.z / H + 0.5) * masque.get_height()
		var k := r / L * masque.get_width()
		for j in range(maxi(0, int(y - k - 1)), mini(masque.get_height(), int(y + k + 2))):
			for i in range(maxi(0, int(x - k - 1)), mini(masque.get_width(), int(x + k + 2))):
				var v := clampf(k - Vector2(i + 0.5 - x, j + 0.5 - y).length() + 0.5, 0.0, 1.0)
				if v > masque.get_pixel(i, j).r: masque.set_pixel(i, j, Color(v, v, v))
		tex.update(masque)
	func efface() -> void: masque.fill(Color.BLACK); tex.update(masque)
	func montre() -> void:
		Jeu.son("revele")
		var mat: ShaderMaterial = m.material_override
		create_tween().tween_method(func(k: float): mat.set_shader_parameter("montre", k), 0.0, 1.0, 0.05 if Jeu.vite else 2.2)

class Mie extends Quidam:
	# les points numérotés, en mètres sur la page (outils/recits_images.py les lit ici pour dessiner l'image)
	const POINTS := [Vector2(-0.20, -2.93), Vector2(-2.16, -2.79), Vector2(-3.52, -1.39), Vector2(-3.61, 0.57), Vector2(-2.37, 2.09), Vector2(-0.43, 2.39), Vector2(1.22, 1.33), Vector2(-0.23, 1.42), Vector2(-1.44, 0.61), Vector2(-1.90, -0.77), Vector2(-1.42, -2.14)]
	var page: Page
	var mode := "attend"                     # attend, suit, rentre
	var k := 0                               # le prochain point (le dernier est le premier : on referme)
	var chez := Vector3.ZERO
	var pas := PackedVector3Array()
	var _marque: Node3D
	var _seule := 0.0
	func bati() -> void:
		qui = "mie"
		habille("gomme", 0.92, 0.40, 1.1)
		page = Page.new()
		add_child(page)
		page.top_level = true
		chez = position
	func ou(i: int) -> Vector3:
		var q: Vector2 = POINTS[i % POINTS.size()]
		return page.to_global(Vector3(q.x, 0, q.y))
	func commence() -> void:
		mode = "suit"; k = 0; _seule = 0.0
		pas = PackedVector3Array()
		page.efface()
		regarde = false
		get_node("bute").disabled = true
		Jeu.message.emit("Marche sur les points, dans l'ordre : Mie glisse derrière toi", 3.6)
		if _marque == null:
			_marque = Formes.noeud(page)
			var t := TorusMesh.new()
			t.inner_radius = 0.42; t.outer_radius = 0.56; t.rings = 28; t.ring_segments = 8
			var mat := Formes.matiere(Color("ffcb3d"), 0.6, false)
			mat.set_shader_parameter("vivant", 1.0)
			Formes.pose(_marque, t, mat, Vector3.ZERO, Vector3(1, 0.5, 1))
	func _arrete(fini: bool) -> void:
		mode = "rentre"
		if _marque: _marque.queue_free(); _marque = null
		if fini: Recits.mie_finie(monde.histoire, self)
		else: Jeu.message.emit("Mie t'attend au bord de la page", 2.6)
	func joue(dt: float) -> void:
		if page.m == null:
			page.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(o.get("page_angle", 0.0)))), Vector3(o["page"][0], o["page"][1], o["page"][2]))
			if not page.pose(monde): return
		var os_: Dictionary = corps.os
		var h: Heros = monde.heros
		var bouge := 0.0
		match mode:
			"attend":
				if propose(): Recits.mie(monde.histoire, self)
			"suit":
				var p := h.global_position
				if page.sur(p, 0.8) and h.is_on_floor():
					_seule = 0.0
					if pas.is_empty() or pas[-1].distance_to(p) > 0.25: pas.append(p)
				else:
					_seule += dt
					if _seule > 5.0: _arrete(false); return
				var but := ou(k)
				_marque.global_position = but + Vector3.UP * (0.16 + 0.05 * sin(age * 5.0))
				_marque.scale = Vector3.ONE * (1.0 + 0.10 * sin(age * 5.0))
				if (p - but).length() < 1.0 and h.is_on_floor():
					k += 1
					Jeu.son("ping", 0.8 + 0.07 * k, 0.8)
					if k == 1: pas = PackedVector3Array([but])           # (elle commence au premier point)
				if k > 0 and pas.size() > 0:
					var d := (pas[0] - global_position) * Vector3(1, 0, 1)
					var reste := (p - global_position) * Vector3(1, 0, 1)
					if d.length() < 0.2: pas.remove_at(0)
					elif reste.length() > 1.25 or k > POINTS.size():
						global_position += d.normalized() * minf(d.length(), (4.6 if reste.length() < 4.0 else 7.5) * dt)
						bouge = 1.0
						tourne.rotation.y = rotate_toward(tourne.rotation.y, wrapf(atan2(d.x, d.z) - global_rotation.y, -PI, PI), 8.0 * dt)
					if page.sur(global_position): page.gomme(global_position)
				if k > POINTS.size(): _arrete(true); return
			"rentre":
				if monde.histoire.scene: return
				var d := (chez - global_position) * Vector3(1, 0, 1)
				if d.length() < 0.2: mode = "attend"; regarde = true; get_node("bute").disabled = false
				else: global_position += d.normalized() * minf(d.length(), 3.4 * dt); bouge = 1.0; tourne.rotation.y = rotate_toward(tourne.rotation.y, wrapf(atan2(d.x, d.z) - global_rotation.y, -PI, PI), 8.0 * dt)
		if bouge > 0.0 or mode != "attend":
			var s := ObjetsH.sol(monde, global_position, 1.5, 3.0)
			if s != Vector3.INF: global_position.y = lerpf(global_position.y, s.y + 0.04, 0.4)
		# les mains dans le dos, sauf quand elle dessine
		var dos := 0.0 if mode == "suit" and k > 0 else 1.0
		var f := 1.0 - exp(-6.0 * dt)
		os_["brasG"].vers(Vector3(0.9 * dos, 0.5 * dos, 0.2 * dos + 0.5 * bouge * sin(age * 7.0)), f)
		os_["brasD"].vers(Vector3(0.9 * dos, -0.5 * dos, -0.2 * dos + 0.5 * bouge * sin(age * 7.0)), f)
		for q in [["piedG", 0.0], ["piedD", PI]]: os_[q[0]].rotation = Vector3(0.7 * bouge * sin(age * 10.0 + q[1]), 0, 0)
		os_["haut"].rotation = Vector3(0.12 * dos if not Jeu.fait("mie") else 0.0, 0, 0.05 * sin(age * 1.6))
		corps.mine("humeur", -0.5 if not Jeu.fait("mie") and mode != "suit" else 0.0)
		corps.mine("sourire", 1.0 if Jeu.fait("mie") or mode == "suit" and k > 3 else 0.2)

# --------------------------------------------------------------------------- Copeau, et le grand crayon qui n'écrit plus (le Grand Pays)
class GrandCrayon extends StaticBody3D:
	const R := 1.15                          # le rayon du crayon
	const H := 8.4                           # la hauteur du bois peint ; la pointe monte à H + 2.5
	const TOURS := 2.25
	var monde
	var taille_ := 0                         # combien de coups il a reçus
	var bout: Node3D
	var pointe_: Node3D
	var escalier: Node3D
	func _ready() -> void:
		collision_layer = 1
		collision_mask = 0
		var rouge := Formes.matiere(Color("e2503f"))
		var bois := Formes.matiere(Color("f3d7a2"))
		var mine_ := Formes.matiere(Color("7a2a35"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(R, 0.0), Vector2(R, H), Vector2(R - 0.06, H + 0.05)], 6), rouge)
		Formes.pose(self, Formes.cylindre(R + 0.015, R + 0.015, 0.34, 6), Formes.matiere(Color("f3c24a")), Vector3(0, 1.3, 0))
		bout = Formes.noeud(self)                # avant : usé, tout rond, une mine cassée au ras du bois
		Formes.pose(bout, Formes.tour([Vector2(R - 0.02, H), Vector2(R - 0.10, H + 0.45), Vector2(R - 0.36, H + 0.72), Vector2(0.34, H + 0.80), Vector2(0.0, H + 0.80)], 18), bois)
		Formes.pose(bout, Formes.tour([Vector2(0.36, H + 0.78), Vector2(0.30, H + 0.90), Vector2(0.10, H + 0.84), Vector2(0.0, H + 0.86)], 9), mine_)
		pointe_ = Formes.noeud(self)             # après : une vraie pointe
		Formes.pose(pointe_, Formes.tour([Vector2(R - 0.01, H), Vector2(0.36, H + 1.75)], 18), bois)
		Formes.pose(pointe_, Formes.tour([Vector2(0.37, H + 1.73), Vector2(0.02, H + 2.55), Vector2(0.0, H + 2.56)], 14), mine_)
		pointe_.visible = false
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = R; k.height = H + 0.8
		c.shape = k; c.position.y = k.height / 2
		add_child(c)
		if Jeu.fait("copeau"): _pointu(true)
	func secoue(d: Vector3) -> void:
		var tw := create_tween()
		var a := Basis(Vector3.UP.cross(d).normalized(), 0.05)
		tw.tween_property(self, "basis", a, 0.06)
		tw.tween_property(self, "basis", Basis(Vector3.UP.cross(d).normalized(), -0.03), 0.10)
		tw.tween_property(self, "basis", Basis.IDENTITY, 0.16)
	func pointe() -> void: _pointu(false)
	func _pointu(vite: bool) -> void:            # le copeau se déroule : un ruban de bois qui fait le tour, et qui monte
		bout.visible = false
		pointe_.visible = true
		if escalier: return
		escalier = Formes.noeud(self)
		var n := 150
		var haut := H + 0.35
		var st := SurfaceTool.new(); var bord := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES); bord.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := PackedVector3Array()
		var p := func(i: int, u: float, dy: float) -> Vector3:      # u : 0 contre le crayon, 1 au bord ; le bord ondule comme un vrai copeau
			var f := float(i) / n
			var a := TAU * TOURS * f
			var r := lerpf(R + 0.05, R + 2.0 + 0.16 * sin(a * 9.0) + 0.9 * smoothstep(0.93, 1.0, f), u)
			return Vector3(cos(a) * r, lerpf(-0.25, haut, minf(1.0, f / 0.94)) + dy + 0.05 * u * sin(a * 9.0), sin(a) * r)
		var quad := func(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, solide: bool) -> void:
			var nn := (b - a).cross(c - a).normalized()
			for v in [a, b, c, a, c, d]:
				s.set_normal(nn); s.add_vertex(v)
				if solide: faces.append(v)
		for i in n:
			for q in 3:
				var u0 := [0.0, 0.5, 0.90][q] as float; var u1 := [0.5, 0.90, 1.0][q] as float
				var s: SurfaceTool = bord if q == 2 else st
				quad.call(s, p.call(i, u0, 0.0), p.call(i, u1, 0.0), p.call(i + 1, u1, 0.0), p.call(i + 1, u0, 0.0), true)
				quad.call(s, p.call(i, u0, -0.14), p.call(i + 1, u0, -0.14), p.call(i + 1, u1, -0.14), p.call(i, u1, -0.14), true)
			quad.call(bord, p.call(i, 1.0, 0.0), p.call(i, 1.0, -0.14), p.call(i + 1, 1.0, -0.14), p.call(i + 1, 1.0, 0.0), true)
		quad.call(st, p.call(n, 0.0, 0.0), p.call(n, 1.0, 0.0), p.call(n, 1.0, -0.14), p.call(n, 0.0, -0.14), false)
		Formes.pose(escalier, st.commit(), Formes.matiere(Color("f6dcaa")))
		Formes.pose(escalier, bord.commit(), Formes.matiere(Color("e2503f")))
		var c := CollisionShape3D.new()
		var f_ := ConcavePolygonShape3D.new()
		f_.backface_collision = true
		f_.set_faces(faces)
		c.shape = f_
		if vite: add_child(c); return
		for k in 3: Formes.particules(monde.lieu, global_position + Vector3.UP * (H + k), Color("f3d7a2"), 30, 7.0, 0.16)
		Jeu.son("taille", 0.6); Jeu.son("copeaux", 0.7)
		escalier.scale = Vector3(0.3, 0.02, 0.3); escalier.rotation.y = -2.6
		var tw := create_tween().set_parallel()
		tw.tween_property(escalier, "scale", Vector3.ONE, 0.05 if Jeu.vite else 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(escalier, "rotation:y", 0.0, 0.05 if Jeu.vite else 2.2).set_ease(Tween.EASE_OUT)
		await tw.finished
		if is_inside_tree(): add_child(c)
	func sommet() -> Vector3:                    # le palier, en haut du ruban
		var a := TAU * TOURS * 0.985
		return to_global(Vector3(cos(a) * (R + 1.4), H + 0.4, sin(a) * (R + 1.4)))

class Copeau extends Quidam:
	const VITE := 11.0
	var crayon: GrandCrayon
	var mode := "attend"                     # attend, place, vise, fonce, coince, rentre
	var t := 0.0
	var tours := 0
	var cap := 0.0
	var chez := Vector3.ZERO
	var _dit := 0.0
	func bati() -> void:
		qui = "copeau"
		habille("taillecrayon", 1.0, 0.45, 1.0)
		chez = position
		crayon = GrandCrayon.new()
		crayon.monde = monde
		crayon.position = Vector3(o["crayon"][0], o["crayon"][1], o["crayon"][2])
		monde.lieu.add_child.call_deferred(crayon)
	func commence() -> void:
		tours = 0
		_place()
		get_node("bute").disabled = true
		regarde = false
		Jeu.message.emit("Mets-toi derrière le grand crayon, face à Copeau", 3.6)
	func _place() -> void:                       # un nouveau côté à chaque fois
		mode = "place"; t = 0.0
	func _cote() -> Vector3:
		var a := atan2(chez.x - crayon.position.x, chez.z - crayon.position.z) + [0.0, 2.1, -2.1][tours % 3] as float
		return crayon.position + Vector3(sin(a), 0, cos(a)) * 7.0
	func _aligne() -> bool:                      # Ocre est-il derrière le crayon, vu d'ici ?
		var a := (crayon.global_position - global_position) * Vector3(1, 0, 1)
		var b := plat()
		return b.length() > a.length() + 0.6 and b.length() < 22.0 and a.normalized().dot(b.normalized()) > cos(asin(clampf(0.95 / a.length(), 0.0, 1.0)))
	func _avance(v: float, dt: float) -> void:
		global_position += Vector3(sin(cap), 0, cos(cap)) * v * dt
		var s := ObjetsH.sol(monde, global_position, 1.5, 4.0)
		if s != Vector3.INF: global_position.y = lerpf(global_position.y, s.y, 0.4)
	func joue(dt: float) -> void:
		t += dt
		var h: Heros = monde.heros
		var bouge := 0.0; var penche := 0.0
		if crayon.is_inside_tree() and Jeu.fait("copeau") and not Jeu.fait("copeau_haut") and h.is_on_floor() and h.global_position.distance_to(crayon.sommet()) < 1.7 and libre():
			Jeu.faire("copeau_haut")
			Habitants.donner({"perles": 5}, monde)
			Jeu.message.emit("Tout en haut du copeau : « Merci. » C'est le crayon qui l'a écrit.", 4.0)
		match mode:
			"attend":
				if propose(): Recits.copeau(monde.histoire, self)
			"place":
				var d := (_cote() - global_position) * Vector3(1, 0, 1)
				# il contourne le crayon, jamais au travers
				var c := (global_position - crayon.global_position) * Vector3(1, 0, 1)
				if c.length() < 4.5 and d.length() > 3.0: d = d.normalized() + c.normalized() * 1.2
				if (_cote() - global_position).length() < 0.6: mode = "vise"; t = 0.0
				else:
					cap = rotate_toward(cap, atan2(d.x, d.z), 9.0 * dt); _avance(5.0, dt); bouge = 1.0
			"vise":
				var p := plat()
				cap = rotate_toward(cap, atan2(p.x, p.z), 5.0 * dt)
				penche = -0.25 * smoothstep(0.0, 0.8, t)
				if p.length() > 26.0:
					_rentre("Copeau t'attend à côté du crayon"); return
				if not _aligne():
					t = minf(t, 0.35)
					_dit -= dt
					if _dit <= 0.0: _dit = 5.0; Jeu.message.emit("« Derrière lui ! Sinon, c'est sur toi que je fonce ! »", 2.6)
				elif t > 1.1: mode = "fonce"; t = 0.0; Jeu.son("taille_vu")
			"fonce":
				penche = 0.30
				_avance(VITE, dt); bouge = 1.0
				var c := (crayon.global_position - global_position) * Vector3(1, 0, 1)
				if c.length() < GrandCrayon.R + 0.75: _touche(c.normalized())
				elif t > 2.2: mode = "vise"; t = 0.0
			"coince":
				if t > 1.4:
					if tours >= 3: _fini()
					else: _place()
			"rentre":
				if monde.histoire.scene: return
				var d := (chez - global_position) * Vector3(1, 0, 1)
				var c := (global_position - crayon.global_position) * Vector3(1, 0, 1)
				if d.length() < 0.5: mode = "attend"; regarde = true; get_node("bute").disabled = false; return
				if c.length() < 4.2 and d.length() > 3.0: d = d.normalized() + c.normalized() * 1.2
				cap = rotate_toward(cap, atan2(d.x, d.z), 9.0 * dt); _avance(4.0, dt); bouge = 1.0
		if mode != "attend": tourne.rotation.y = wrapf(cap - global_rotation.y, -PI, PI)
		corps.rotation.x = lerpf(corps.rotation.x, penche, 0.2)
		corps.position.y = 0.05 * absf(sin(age * 14.0)) * bouge
		for q in [["piedG", 0.0], ["piedD", PI]]: if corps.os.has(q[0]): corps.os[q[0]].rotation = Vector3(0.8 * bouge * sin(age * 16.0 + q[1]), 0, 0)
		corps.mine("humeur", -0.4 if mode == "attend" and not Jeu.fait("copeau") else 0.0)
		corps.mine("sourire", 1.0 if Jeu.fait("copeau") else 0.2)
	func _touche(d: Vector3) -> void:
		tours += 1
		mode = "coince"; t = 0.0
		crayon.secoue(d)
		Jeu.son("frotte"); Jeu.son("copeaux")
		monde.cam.secoue(0.3)
		for y in [1.0, 4.0, 8.0]: Formes.particules(monde.lieu, crayon.global_position + Vector3.UP * y, Color(["f3d7a2", "e2503f"][int(y) % 2]), 18, 6.0, 0.13)
		if tours < 3: Jeu.message.emit(["Un côté de fait ! « Encore ! Il dit encore ! »", "Deux ! « Il a presque une pointe ! »"][tours - 1], 2.4)
	func _fini() -> void:
		mode = "rentre"
		Recits.copeau_fini(monde.histoire, self)
	func _rentre(m: String) -> void:
		mode = "rentre"
		Jeu.message.emit(m, 2.6)

# --------------------------------------------------------------------------- Pique, et l'affiche qui a pris goût au vent (la Fête)
class Pique extends Quidam:
	var panneau: Node3D
	var affiche: Affiche
	var pose_ := Transform3D()
	func bati() -> void:
		qui = "pique"
		habille("punaise", 0.95, 0.38, 0.9)
		panneau = Formes.noeud(self, Vector3(o["panneau"][0], 0, o["panneau"][1]))
		var bois := Formes.matiere(Color("b9774a")); var clair := Formes.matiere(Color("e8c48c"))
		for s in [-1.0, 1.0]: Formes.pose(panneau, Formes.cylindre(0.09, 0.075, 2.5, 10), bois, Vector3(s * 0.92, 1.2, 0))
		Formes.pose(panneau, Formes.boite(Vector3(1.9, 1.62, 0.10)), clair, Vector3(0, 1.55, 0))
		for y in [0.72, 2.38]: Formes.pose(panneau, Formes.boite(Vector3(2.04, 0.10, 0.15)), bois, Vector3(0, y, 0))
		var toit := Formes.matiere(Color("e2574c"))
		for s in [-1.0, 1.0]: Formes.pose(panneau, Formes.boite(Vector3(1.22, 0.07, 0.55)), toit, Vector3(s * 0.55, 2.62, 0), Vector3.ONE, Vector3(0, 0, -s * 0.30))
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.0, 2.6, 0.3)
		c.shape = b; c.position = panneau.position + Vector3(0, 1.3, 0)
		add_child(c)
		pose_ = Transform3D(Basis(Vector3.FORWARD, 0.03), Vector3(0, 0.80, 0.075))
		if Jeu.fait("pique"): _colle(); _tient()
		elif Jeu.fait("pique_vue") and not Jeu.fait("affiche"): lache.call_deferred()
	func _colle() -> void:
		var m := MeshInstance3D.new()
		m.mesh = ObjetsH.papier(1.08, 1.44)
		m.material_override = ObjetsH.feuille(load("res://assets/recits/affiche.png"))
		m.transform = pose_
		m.name = "affiche"
		panneau.add_child(m)
	func _tient() -> void:                       # la pointe dans le coin, bien droite
		regarde = false
		position = Vector3(o["pos"][0], o["pos"][1], o["pos"][2])
		tourne.position = panneau.position + Vector3(0.44, 2.14, 0.10)
		tourne.rotation = Vector3(-PI / 2, 0, 0)
		corps.scale = Vector3.ONE * 0.5
		corps.rotation = Vector3(PI, 0, 0)
		get_node("bute").disabled = true
		portee = 3.0
	func lache() -> void:
		if affiche and is_instance_valid(affiche): return
		affiche = Affiche.new(monde, o)
		affiche.pique = self
		monde.lieu.add_child(affiche)
		affiche.global_position = panneau.global_position + Vector3(0, 0.9, 0.3)
	func epingle() -> void:                      # l'affiche revient, et Pique saute dessus
		var h: Heros = monde.heros
		monde.histoire._debut()
		var c := panneau.global_position + Vector3.UP * 1.4
		var av := panneau.global_basis.z.normalized()
		monde.histoire.plan(c + av * 4.2 + Vector3.UP * 0.3 + av.cross(Vector3.UP) * 1.2, c)
		h.modele.geste = "salue"
		_colle()
		var m: Node3D = panneau.get_node("affiche")
		m.scale = Vector3.ONE * 0.05
		create_tween().tween_property(m, "transform", pose_, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Jeu.son("papier")
		await monde.histoire.attend(0.8)
		var a := tourne.position
		var b := panneau.position + Vector3(0.44, 2.14, 0.10)
		regarde = false
		var tw := create_tween()
		tw.tween_method(func(k: float): tourne.position = a.lerp(b, k) + Vector3(0, 1.0 * sin(k * PI), 0.8 * sin(k * PI)); tourne.rotation.x = -PI / 2 * k; corps.rotation.x = PI * k; corps.scale = Vector3.ONE * lerpf(0.95, 0.5, k), 0.0, 1.0, 0.05 if Jeu.vite else 0.6)
		await tw.finished
		Jeu.son("punaise" if false else "pilon", 1.9, 0.7)
		Formes.particules(monde.lieu, panneau.to_global(Vector3(0.44, 2.14, 0.2)), Color("ffd84a"), 16, 3.0, 0.08)
		_tient()
		Jeu.faire("pique")
		await monde.histoire.attend(0.7)
		await Recits.pique_finie(monde.histoire)
		monde.histoire._fin()
	func joue(_dt: float) -> void:
		var fait := Jeu.fait("pique")
		corps.mine("humeur", 0.0 if fait else -0.7)
		corps.mine("sourire", 1.0 if fait else 0.0)
		if not fait: corps.scale = Vector3(1.0, 1.0 + 0.03 * sin(age * 3.0), 1.0) * 0.95
		if propose(): Recits.pique(monde.histoire, self)

class Affiche extends Node3D:                # elle se pose, elle repart ; à chaque envol elle fatigue
	const SOUFFLE := 5
	var monde
	var o: Dictionary
	var pique
	var m: MeshInstance3D
	var etapes := []
	var i := 0
	var souffle := SOUFFLE
	var vol := -1.0
	var de := Vector3.ZERO; var vers := Vector3.ZERO
	var duree := 1.6
	var age := 0.0
	var t := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("affiche")
		m = MeshInstance3D.new()
		m.mesh = ObjetsH.papier(1.08, 1.44)
		m.material_override = ObjetsH.feuille(load("res://assets/recits/affiche.png"), 1.0)
		m.position.y = 0.05
		add_child(m)
		for q in o["vent"]: etapes.append(Vector3(q[0], q[1], q[2]))
		_part(false)
	func _part(fatigue := true) -> void:
		if fatigue: souffle -= 1
		de = global_position if vol < 0.0 else de
		var h: Vector3 = monde.heros.global_position
		var c := 0.0                                 # la halte la plus loin d'Ocre, sans traverser toute la fête
		var j := (i + 1) % etapes.size()
		for k in etapes.size():
			if k == i: continue
			var e: Vector3 = etapes[k]
			var s := minf(e.distance_to(h), 26.0) - 0.55 * e.distance_to(global_position)
			if s > c or c == 0.0: c = s; j = k
		i = j
		vers = etapes[i]
		var s_ := ObjetsH.sol(monde, vers, 3.0, 8.0)
		if s_ != Vector3.INF: vers = s_
		duree = clampf(de.distance_to(vers) / lerpf(8.0, 13.0, float(souffle) / SOUFFLE), 1.2, 3.6)
		vol = 0.0; t = 0.0
		Jeu.son("feuille", 1.1); Jeu.son("vent", 1.4, 0.4)
	func _physics_process(dt: float) -> void:
		age += dt; t += dt
		var h: Heros = monde.heros
		if vol >= 0.0:
			vol = minf(1.0, vol + dt / duree)
			var k := smoothstep(0.0, 1.0, vol)
			global_position = de.lerp(vers, k) + Vector3.UP * (lerpf(1.6, 5.0, float(souffle) / SOUFFLE) * sin(k * PI) + 0.4 * sin(age * 5.0) * sin(k * PI))
			rotation = Vector3(1.2 * sin(k * PI) + 0.5 * sin(age * 4.0) * sin(k * PI), rotation.y + 2.4 * dt * (1.0 - vol), 0.6 * sin(age * 3.1) * sin(k * PI))
			if vol >= 1.0: vol = -1.0; t = 0.0; rotation = Vector3(-0.22, rotation.y, 0); Jeu.son("papier", 1.2, 0.5)
			return
		m.position.y = 0.05 + (0.03 * absf(sin(age * 3.0)) if souffle > 0 else 0.0)
		if monde.occupe or monde.histoire.scene: return
		var d := h.global_position.distance_to(global_position)
		if souffle > 0:
			if d < 3.4 and t > 0.25: _part()
			elif t > 9.0 and souffle < SOUFFLE and d > 14.0: souffle += 1; t = 0.0        # (on l'a laissée souffler)
		else:
			if t < 0.1: Jeu.message.emit("Elle n'en peut plus !", 1.8)
			rotation.x = lerpf(rotation.x, -1.35, 0.05)
			if d < 1.5: _prise()
	func _prise() -> void:
		Jeu.faire("affiche")
		Jeu.son("cadeau"); Jeu.son("papier")
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.6, Color("fbeecb"), 24, 5.0, 0.12)
		Jeu.message.emit("L'affiche de la Fête ! Rapporte-la à Pique.", 3.2)
		Jeu.sauver()
		queue_free()

# --------------------------------------------------------------------------- Huit-Plis (le Livre animé)
class HuitPlis extends Quidam:
	var pli: Node3D
	func bati() -> void:
		qui = "huitplis"
		pli = Formes.noeud(tourne)
		Formes.pose(pli, ObjetsL.Cocotte.pliage(), Formes.matiere(Color("fbf3dc")), Vector3.ZERO, Vector3.ONE * 1.05)
		var noir := Formes.matiere(Color("3b3357"), 0.0, false)
		for q in [-1.0, 1.0]: Formes.pose(pli, Formes.boule(0.062, 10), noir, Vector3(q * 0.043, 1.05, 0.51), Vector3(0.6, 1, 1))
		for k in 4:                                 # une ligne d'écriture qui dépasse d'un pli
			for s in [-1.0, 1.0]: Formes.pose(pli, Formes.boite(Vector3(0.012, 0.018, 0.16 - 0.02 * k)), noir, Vector3(s * (0.245 - 0.045 * k), 0.56 + 0.05 * k, 0.04), Vector3.ONE, Vector3(0, 0, s * 0.7))
		var c := CollisionShape3D.new()
		var k_ := CylinderShape3D.new()
		k_.radius = 0.36; k_.height = 1.0
		c.shape = k_; c.position.y = 0.5
		add_child(c)
	func joue(dt: float) -> void:
		if plat().length() < 9.0: tourne.rotation.y = rotate_toward(tourne.rotation.y, wrapf(vise(), -PI, PI), 4.0 * dt)
		pli.position.y = 0.06 * maxf(0.0, sin(age * 6.0)) * float(fmod(age, 5.0) < 1.6)
		pli.rotation.x = 0.35 * maxf(0.0, sin(age * 8.0)) * float(fmod(age, 7.0) > 5.6)      # (elle picore)
		if propose(): Recits.huitplis(monde.histoire, self)

# --------------------------------------------------------------------------- le petit doute (le Rêve, une fois le cauchemar passé)
class Doute extends Quidam:
	func bati() -> void:
		qui = "doute"
		habille("gomme", 0.46, 0.24, 0.6)
	func joue(_dt: float) -> void:
		corps.os["haut"].rotation = Vector3(0.10 + 0.04 * sin(age * 1.3), 0, 0.07 * sin(age * 0.9))
		for q in [["brasG", 1.0], ["brasD", -1.0]]: corps.os[q[0]].rotation = Vector3(-0.5, 0, 0.25 * q[1])
		corps.mine("humeur", -0.6 if not Jeu.fait("doute") else -0.1)
		corps.mine("sourire", 0.8 if Jeu.fait("doute") else 0.0)
		if propose(): Recits.doute(monde.histoire, self)

# --------------------------------------------------------------------------- la colline de Pistache : quatre repères, et elle pousse (les Collines)
class Colline extends Node3D:
	const TOURS := 2.2
	const LARGE := 1.15                      # la demi-largeur du chemin
	var monde
	var o: Dictionary
	var r_bas := 14.0
	var r_haut := 7.6
	var y0 := 0.0
	var y1 := 30.0
	var a0 := 0.0                            # d'où part le chemin
	var reperes := []
	var butte: MeshInstance3D
	var solide: StaticBody3D
	var _pret := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func delai() -> float: return [16.0, 13.0, 10.5][Jeu.niveau()]
	func _ready() -> void:
		y0 = float(o["y0"]) - position.y; y1 = float(o["y1"]) - position.y; a0 = deg_to_rad(float(o["depart"]))
		r_bas = float(o.get("r_bas", 14.0)); r_haut = float(o.get("r_haut", 7.6))
		if Jeu.fait("colline"): _pousse(true)
	func _physics_process(_dt: float) -> void:
		if _pret or not Jeu.fait("colline_vue") or Jeu.fait("colline"): set_physics_process(not _pret and not Jeu.fait("colline")); return
		if ObjetsH.sol(monde, global_position + Vector3(r_bas, y0, 0), 8.0, 20.0) == Vector3.INF: return
		_pret = true
		# le trait d'origine : un grand rond au crayon, en pointillés
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Formes.boite(Vector3(0.95, 0.05, 0.15))
		var tr := []
		for i in 44:
			var a := TAU * i / 44
			var p := ObjetsH.sol(monde, global_position + Vector3(cos(a) * r_bas, y0, sin(a) * r_bas), 6.0, 14.0)
			if p != Vector3.INF: tr.append(Transform3D(Basis(Vector3.UP, -a + PI / 2), to_local(p) + Vector3.UP * 0.07))
		mm.instance_count = tr.size()
		for i in tr.size(): mm.set_instance_transform(i, tr[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Formes.matiere(Color("5a5564"), 0.0, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "trait"
		add_child(mi)
		for i in o["reperes"].size():
			var r := Repere.new(monde, {"genre": "repere", "id": i})
			r.colline = self
			var a := deg_to_rad(float(o["reperes"][i]))
			var p := ObjetsH.sol(monde, global_position + Vector3(cos(a) * r_bas, y0, sin(a) * r_bas), 6.0, 14.0)
			r.position = to_local(p); r.rotation.y = -a + PI / 2
			add_child(r)
			reperes.append(r)
	func peint(r: Repere) -> void:
		var n := reperes.filter(func(x): return x.vif).size()
		Jeu.son("ping", 0.7 + 0.15 * n)
		if n < 4: Jeu.message.emit("%d / 4 : la colline se souvient !" % n, 1.6); return
		for x in reperes: x.reste = INF
		_pousse(false)
		Recits.colline_finie(monde.histoire)
	func retombe() -> void:                      # le premier s'est effacé : tout est à refaire
		for x in reperes: x.eteint()
		Jeu.son("nuage", 0.6)
		Jeu.message.emit("Le premier trait s'est effacé. « Encore une fois ! »", 2.6)
	func hauteur(r: float, a: float) -> Vector2:   # la hauteur de la colline ici, et 1 si c'est le chemin
		var f := fposmod(a - a0, TAU)
		var fin := TAU * TOURS
		var av_r := INF; var av_y := 0.0
		for k in 4:
			var ph := f + TAU * k
			if ph > fin: break
			var u := ph / fin
			var c := lerpf(r_bas - LARGE - 0.1, r_haut + LARGE, u); var y := lerpf(y0, y1, u)
			if r > c + LARGE:
				if k == 0: return Vector2(y - (r - c - LARGE) * 3.2 - 0.05, 0)               # dehors : ça plonge sous l'herbe
				return Vector2(lerpf(av_y, y, smoothstep(av_r - LARGE, c + LARGE, r)), 0)
			if r > c - LARGE: return Vector2(y - 0.10 * absf(r - c) / LARGE, 1)
			av_r = c; av_y = y
		return Vector2(lerpf(av_y, y1, smoothstep(av_r - LARGE, av_r - LARGE - 1.3, r)), 0)     # le dessus, au ras du verger
	func _pousse(vite: bool) -> void:
		var t := get_node_or_null("trait")
		if t: t.queue_free()
		var na := 132; var nr := 74
		var g := FastNoiseLite.new()
		g.seed = 7; g.frequency = 0.16
		var pts := PackedVector3Array(); var cols := PackedColorArray()
		var rmax := r_bas + 2.2; var rmin := r_haut - 2.8
		for j in nr + 1:
			for i in na + 1:
				var a := TAU * i / na; var r := lerpf(rmax, rmin, float(j) / nr)
				var h := hauteur(r, a)
				var p := Vector3(cos(a) * r, h.x, sin(a) * r)
				var b := g.get_noise_3dv(p)
				if h.y < 0.5: p += Vector3(cos(a), 0, sin(a)) * b * 0.55
				pts.append(p)
				var c := Color("6fb04a").lerp(Color("a5cf5c"), clampf(0.5 + b, 0.0, 1.0)).lerp(Color("4c8a3c"), clampf(0.28 - (h.x - y0) * 0.004, 0.0, 0.3))
				if h.y > 0.5: c = Color("ecd3a0").lerp(Color("d9b87f"), clampf(0.5 + b * 1.4, 0.0, 1.0))
				cols.append(c)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in nr:
			for i in na:
				for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var k: int = (j + q[1]) * (na + 1) + i + q[0]
					st.set_color(cols[k]); st.set_smooth_group(0); st.add_vertex(pts[k])
		st.index()
		st.generate_normals()
		butte = MeshInstance3D.new()
		butte.mesh = st.commit()
		var mat := Formes.matiere(Color.WHITE)
		mat.set_shader_parameter("par_sommet", true)
		butte.material_override = mat
		add_child(butte)
		_fleurs(g)
		if vite: _solide(); return
		butte.scale.y = 0.01
		monde.cam.secoue(0.5)
		Jeu.son("pousse"); Jeu.son("avalanche" if false else "pilon", 0.5)
		var h_: Heros = monde.heros
		var d := (h_.global_position - global_position) * Vector3(1, 0, 1)
		h_.placer(global_position + Vector3(cos(a0 - 0.25), 0, sin(a0 - 0.25)) * (r_bas + 7.0) + Vector3.UP * (y0 + 1.6), atan2(-cos(a0), -sin(a0)))
		var s := ObjetsH.sol(monde, h_.global_position, 6.0, 14.0)
		if s != Vector3.INF: h_.placer(s + Vector3.UP * 0.1, h_.cap)
		var loin := global_position + Vector3(cos(a0 - 0.5), 0, sin(a0 - 0.5)) * 46.0 + Vector3.UP * (y0 + 15.0)
		monde.histoire.plan.call_deferred(loin, global_position + Vector3.UP * 15.0)
		var tw := create_tween()
		tw.tween_property(butte, "scale:y", 1.0, 0.05 if Jeu.vite else 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for k in 10: Formes.particules(monde.lieu, global_position + Vector3(cos(k * 0.63) * r_bas, y0 + 0.5, sin(k * 0.63) * r_bas), Color("7fb850"), 16, 7.0, 0.18)
		await tw.finished
		if is_inside_tree(): _solide()
	func _fleurs(g: FastNoiseLite) -> void:
		var al := RandomNumberGenerator.new()
		al.seed = 12
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Formes.boule(0.16, 8)
		var tr := []
		for k in 900:
			var a := al.randf() * TAU; var r := al.randf_range(r_haut - 1.0, r_bas - 0.3)
			var h := hauteur(r, a); var h2 := hauteur(r + 0.4, a)
			if h.y > 0.5 or h2.y > 0.5 or absf(h.x - h2.x) > 3.4 or h.x < y0 + 0.8: continue
			tr.append(Vector3(cos(a) * r, h.x, sin(a) * r) + Vector3(cos(a), 0, sin(a)) * (g.get_noise_3d(cos(a) * r, h.x, sin(a) * r) * 0.55 + 0.05))
		mm.instance_count = tr.size()
		for k in tr.size():
			mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * al.randf_range(0.7, 1.3)), tr[k]))
			mm.set_instance_color(k, [Color("ffffff"), Color("ffd34d"), Color("f29bb0"), Color("5a9a3e"), Color("5a9a3e"), Color("8cc061")][al.randi() % 6])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var mat := Formes.matiere(Color.WHITE, 0.0, false)
		mat.set_shader_parameter("par_sommet", true)
		mi.material_override = mat
		butte.add_child(mi)
	func _solide() -> void:
		solide = StaticBody3D.new()
		solide.collision_layer = 1; solide.collision_mask = 0
		var c := CollisionShape3D.new()
		c.shape = butte.mesh.create_trimesh_shape()
		solide.add_child(c)
		add_child(solide)
	func chemin(n := 24) -> Array:                # le milieu du chemin, de bas en haut (essais, pièces)
		var l := []
		for i in n + 1:
			var u := float(i) / n; var a := a0 + TAU * TOURS * u; var r := lerpf(r_bas - LARGE - 0.1, r_haut + LARGE, u)
			l.append(global_position + Vector3(cos(a) * r, lerpf(y0, y1, u), sin(a) * r))
		return l

class Repere extends ObjetsC.Peignable:      # un trait de la colline : peint, il se soulève, et il retombe
	var colline
	var reste := 0.0
	var bosse: MeshInstance3D
	var croix: Node3D
	func construit() -> void:
		couleur = "vert"
		portee = 2.4
		croix = Formes.noeud(self)
		var gris := Formes.matiere(Color("5a5564"), 0.0, false)
		for a in [0.8, -0.8]: Formes.pose(croix, Formes.boite(Vector3(2.3, 0.07, 0.24)), gris, Vector3(0, 0.10, 0), Vector3.ONE, Vector3(0, a, 0))
		var piquet := Formes.matiere(Color("e8c48c"))
		Formes.pose(croix, Formes.cylindre(0.07, 0.05, 1.5, 8), piquet, Vector3(0, 0.75, -0.9))
		var f := Formes.pose(croix, ObjetsH.papier(0.62, 0.42, 5), Formes.matiere(Color("8cc061"), 0.0, false), Vector3(0.34, 1.02, -0.9))
		f.name = "fanion"
		bosse = Formes.pose(self, Formes.boule(1.0, 24), Formes.matiere(Color("7fb850")), Vector3(0, -0.4, 0), Vector3(3.6, 0.01, 1.8))
	func cle() -> String: return "repere_jamais_%d" % int(o["id"])
	func consigne() -> String: return "peindre le trait"
	func peint_en(_c: String, _p: Vector3) -> void:
		remove_from_group("peignables")
		vif = true
		reste = colline.delai()
		colline.peint(self)
	func eteint() -> void:
		vif = false; reste = 0.0
		if not is_in_group("peignables"): add_to_group("peignables")
	func _physics_process(dt: float) -> void:
		if Jeu.fait("colline"): queue_free(); return
		if vif and reste != INF:
			reste -= dt
			if reste <= 0.0: colline.retombe()
			elif reste < 4.0 and fmod(reste, 1.0) < dt: Jeu.son("tic", 1.2, 0.7)
		var but := 0.0 if not vif else clampf(reste / colline.delai(), 0.15, 1.0) * 1.5
		bosse.scale.y = lerpf(bosse.scale.y, maxf(0.01, but), 1.0 - exp(-7.0 * dt))
		bosse.visible = bosse.scale.y > 0.03

# --------------------------------------------------------------------------- l'ombre décousue de Lilas (le bourg)
class OmbreLilas extends Node3D:
	var monde
	var o: Dictionary
	var mode := "file"                       # file, assise (elle est restée libre), cousue
	var f: MeshInstance3D
	var pts := []
	var i := 0
	var prises := 0
	var peur := 0.0
	var age := 0.0
	var v := 0.0
	var cap := 0.0
	var _dit := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("ombre_lilas")
		f = ObjetsH.flaque(2.4)
		add_child(f)
		f.position.y = 0.07
		for q in o["pts"]: pts.append(Vector3(q[0], q[1], q[2]))
		if Jeu.fait("ombre_lilas"): mode = "cousue" if Jeu.fait("ombre_rentree") else "assise"
	func _physics_process(dt: float) -> void:
		age += dt
		var h: Heros = monde.heros
		if mode != "file":
			var l: Node3D = monde.trouve("lilas")
			if l == null or l.fige: visible = false; return
			visible = true
			var but := l.global_position + (l.global_basis.z * -0.55 if mode == "cousue" else l.global_basis.x * 1.5 + l.global_basis.z * 0.3)
			global_position = but
			var d := (h.global_position - but) * Vector3(1, 0, 1)
			cap = (l.global_rotation.y + PI) if mode == "cousue" else rotate_toward(cap, atan2(d.x, d.z), 2.0 * dt)
			rotation.y = cap
			f.material_override.set_shader_parameter("allonge", 1.0 if mode == "cousue" else 0.0)
			f.scale = Vector3.ONE * (1.0 + 0.03 * sin(age * 1.6))
			return
		var d := (h.global_position - global_position) * Vector3(1, 0, 1)
		peur = maxf(0.0, peur - dt)
		var but: Vector3 = pts[i]
		var e := (but - global_position) * Vector3(1, 0, 1)
		var ombre := h.etat == Heros.E.OMBRE
		# elle se promène ; quand une ombre la suit, elle file un peu moins vite qu'Ocre
		var vise := 9.4 if peur > 0.0 else 6.5 if ombre and d.length() < 14.0 else 4.4 if d.length() < 5.0 else 2.4
		v = move_toward(v, vise, 14.0 * dt)
		if e.length() < 0.6: i = (i + 1) % pts.size()
		else:
			cap = rotate_toward(cap, atan2(e.x, e.z), 7.0 * dt)
			global_position += e.normalized() * minf(e.length(), v * dt)
		var s := ObjetsH.sol(monde, global_position, 1.6, 3.5)
		if s != Vector3.INF: global_position.y = lerpf(global_position.y, s.y, 0.5)
		rotation.y = cap
		f.material_override.set_shader_parameter("allonge", clampf((v - 2.0) / 5.0, 0.0, 1.0))
		if monde.occupe or monde.histoire.scene: return
		if ombre and d.length() < 1.15 and absf(h.global_position.y - global_position.y) < 1.5 and peur <= 0.0:
			prises += 1
			peur = 2.6
			Jeu.son("ombre", 1.3); Jeu.son("vermillon", 0.8 + 0.2 * prises)
			Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, Color("8a63d2"), 26, 5.0, 0.12)
			if prises >= 3: mode = "prise"; set_physics_process(false)
			Recits.ombre_rattrapee(monde.histoire, prises)
		elif not ombre and d.length() < 3.2:
			_dit -= dt
			if _dit <= 0.0: _dit = 7.0; Jeu.message.emit("Elle ne t'entend pas. Il faut être une ombre, toi aussi (accroupi, avec du violet)", 3.0)
static func ombre_lilas_range(monde) -> void:
	for x in monde.get_tree().get_nodes_in_group("ombre_lilas"): x.remove_from_group("ombre_lilas"); x.queue_free()
	monde.poser_genre("ombre_lilas")

# --------------------------------------------------------------------------- la cachette de Fusain (le bourg)
class Accroupi extends Rival:
	func joue(dt: float) -> void:
		if etat != E.BAS: va(E.BAS)
		v = 0.0
		var d: Vector3 = niveau.heros.global_position - global_position
		if Vector2(d.x, d.z).length() < 6.0: cap = rotate_toward(cap, atan2(-d.x, -d.z), 3.0 * dt)       # (il tourne le dos : si je ne te vois pas, tu ne me vois pas)
class Cachette extends Node3D:
	var monde
	var o: Dictionary
	var f: Accroupi
	var _mains := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("cachette")
		f = Accroupi.new(monde)
		add_child(f)
		f.cap = rotation.y
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		if not _mains:
			_mains = ObjetsH.sol(monde, global_position) != Vector3.INF
			if _mains: _traces()
		var d := h.global_position.distance_to(global_position)
		if d > 2.3 or monde.occupe or monde.histoire.scene or h.etat != Heros.E.SOL: return
		monde.ui.invite(f, "dire « trouvé ! »")
		if h.controle and Input.is_action_just_pressed("parler"):
			set_physics_process(false)
			f.va(Heros.E.SOL)
			await Recits.sixieme_trouve(monde.histoire)
			if not is_inside_tree(): return
			Formes.particules(monde.lieu, global_position + Vector3.UP, Color("33313d"), 26, 4.0, 0.14)
			monde.poser_genre("fusain_ami")
			queue_free()
	func _traces() -> void:                       # des mains de charbon, par terre, de plus en plus serrées
		var img: Texture2D = load("res://assets/recits/main_noire.png")
		for k in o["traces"].size():
			var q: Array = o["traces"][k]
			var r: Dictionary = monde.heros._rayon(Vector3(q[0], q[1] + 3.0, q[2]), Vector3(q[0], q[1] - 4.0, q[2]))
			if r.is_empty(): continue
			var m := MeshInstance3D.new()
			var p := PlaneMesh.new()
			p.size = Vector2(0.62, 0.62)
			m.mesh = p
			var s := StandardMaterial3D.new()
			s.albedo_texture = img; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.render_priority = 90
			m.material_override = s
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			var n: Vector3 = r.normal
			var av := Vector3(sin(deg_to_rad(q[3])), 0, cos(deg_to_rad(q[3])))
			var x := av.cross(n).normalized()
			m.global_transform = Transform3D(Basis(x * (-1.0 if k % 2 else 1.0), n, x.cross(n)), r.position + n * 0.06)
static func cache_fusain(monde) -> void:
	for x in monde.lieu.get_children(): if x is Poursuite.Ami: x.queue_free()
	monde.poser_genre("cachette")

# --------------------------------------------------------------------------- le ciel de la Fête : des lanternes, ou des fusées
class Ciel extends Node3D:
	var monde
	var lanternes := []
	var _t := 0.0
	var _fete := 0.0
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void: add_to_group("ciel_fete")
	func fete() -> void: _fete = 7.0; _t = 0.0
	func _lanterne(p: Vector3) -> void:
		var n := Formes.noeud(self)
		n.global_position = p
		var c: Color = [Color("ffc65a"), Color("ff9a5a"), Color("ffd98a"), Color("ff8f86")][randi() % 4]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c; m.disable_fog = true
		Formes.pose(n, Formes.tour([Vector2(0.20, 0.0), Vector2(0.36, 0.20), Vector2(0.40, 0.55), Vector2(0.30, 0.85), Vector2(0.0, 0.95)], 12), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := StandardMaterial3D.new()
		b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.albedo_color = Color("a8573a")
		Formes.pose(n, Formes.cylindre(0.21, 0.21, 0.06, 12), b)
		lanternes.append([n, randf() * TAU, randf_range(1.1, 1.9), 0.0])
	func _process(dt: float) -> void:
		_t -= dt
		_fete = maxf(0.0, _fete - dt)
		var h: Vector3 = monde.heros.global_position
		if Jeu.fait("bouquet_doux"):
			if _t <= 0.0 and lanternes.size() < (60 if _fete > 0.0 else 16):
				_t = 0.13 if _fete > 0.0 else 2.2
				var a := randf() * TAU; var r := randf_range(6.0, 20.0) if _fete > 0.0 else randf_range(14.0, 38.0)
				_lanterne(Vector3(h.x + cos(a) * r, h.y + randf_range(-0.5, 1.5), h.z + sin(a) * r - (9.0 if _fete > 0.0 else 0.0)))
			for q in lanternes:
				q[3] += dt
				var n: Node3D = q[0]
				n.position += Vector3(0.35 * sin(q[1] + q[3] * 0.7), q[2] * minf(1.0, q[3] * 0.6), 0.25 * cos(q[1] + q[3] * 0.5)) * dt
				n.scale = Vector3.ONE * minf(1.0, q[3] * 1.4) * clampf((46.0 - q[3] * q[2]) / 8.0, 0.0, 1.0)
			for q in lanternes.filter(func(x): return x[3] * x[2] > 45.5): q[0].queue_free(); lanternes.erase(q)
		elif _t <= 0.0:
			_t = 0.42 if _fete > 0.0 else randf_range(5.0, 9.0)
			var p := h + Vector3(randf_range(-16, 16), randf_range(15, 24), randf_range(-34, -20)) if _fete > 0.0 else Vector3(randf_range(-40, 40), randf_range(30, 40), randf_range(-60, -20))
			Formes.fusee(self, p, [Color("ffcf5a"), Color("ff7a5a"), Color("7fd0ff"), Color("b8f07a"), Color("e8a0ff")][randi() % 5])
			Jeu.son("fusee", 1.0 if _fete > 0.0 else 1.5, 0.8 if _fete > 0.0 else 0.18)
static func ciel(monde) -> Node3D:
	var l: Array = monde.get_tree().get_nodes_in_group("ciel_fete")
	if l.size(): return l[0]
	var c := Ciel.new(monde, {})
	monde.lieu.add_child(c)
	return c

# --------------------------------------------------------------------------- Indigo au lac de la Vallée, son bateau, et la régate
class Mouillage extends Node3D:
	var monde
	var o: Dictionary
	var pantin: Node3D
	var bateau: Node3D
	var age := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("mouillage")
		pantin = Objets.Pantin.new(monde, {"qui": "indigo", "genre": "pantin"})
		pantin.position = position; pantin.rotation.y = deg_to_rad(float(o.get("angle", 0.0)))
		monde.lieu.add_child.call_deferred(pantin)
		bateau = Formes.noeud(self)
		bateau.top_level = true
		bateau.add_child(Corps.new("bateau", true))
		bateau.global_position = Vector3(o["bateau"][0], monde.eaux[0][4], o["bateau"][1])
		bateau.rotation.y = deg_to_rad(float(o["bateau"][2]))
	func _process(dt: float) -> void:
		age += dt
		bateau.position.y = float(monde.eaux[0][4]) + 0.05 * sin(age * 1.3)
		bateau.rotation = Vector3(0.03 * sin(age * 1.1), bateau.rotation.y, 0.05 * sin(age * 0.9))
static func regate(monde) -> void:
	var m: Array = monde.get_tree().get_nodes_in_group("mouillage")
	if m.is_empty() or Regate.en_cours: return
	var r := Regate.new()
	r.monde = monde; r.quai = m[0]
	monde.lieu.add_child(r)

class Regate extends Node3D:
	const R := 27.5                          # le tour du lac, à mi-chemin de l'île et du bord
	const BORD := 3.4                        # de combien on peut s'écarter
	const PAS := 9                           # les portes d'un tour
	static var en_cours: Regate
	var monde
	var quai: Mouillage
	var bateau: Porte_
	var poisson: Node3D
	var peau: Corps
	var indigo: Corps
	var fil: MeshInstance3D
	var portes := []
	var a := 0.0                             # l'angle parcouru
	var a0 := 0.0
	var v := 0.0
	var x := 0.0                             # l'écart : - vers l'île, + vers le bord
	var vx := 0.0
	var prises := 0
	var k := 0
	var saut := 0.0                          # le bateau en l'air
	var plonge := -1.0
	var age := 0.0
	var fini := false
	var _cam := Transform3D()
	var _pl := 0.0
	class Porte_ extends ObjetsC.Porteur:    # la coque : on se tient debout dedans
		func bati() -> void:
			add_child(Corps.new("bateau", true))
			var b := BoxShape3D.new()
			b.size = Vector3(1.5, 0.12, 3.2)
			forme(b, Vector3(0, 0.0, 0))
	func eau() -> float: return monde.eaux[0][4]
	func ou(b: float, e: float) -> Vector3: return Vector3(cos(a0 + b) * (R + e), eau(), sin(a0 + b) * (R + e))
	func ecart(i: int) -> float:                # un slalom : doux au premier tour, plus serré au second
		var s := 1.0 if i % 2 == 0 else -1.0
		return s * (1.3 + 0.5 * float(i % 3)) if i < PAS else s * (2.0 + 0.45 * float((i * 2) % 3))
	func large() -> float: return [1.9, 1.55, 1.25][Jeu.niveau()]
	func _ready() -> void:
		en_cours = self
		a0 = atan2(quai.bateau.global_position.z, quai.bateau.global_position.x)
		quai.bateau.visible = false; quai.pantin.visible = false
		for q in monde.get_tree().get_nodes_in_group("outremer"): q.visible = false; q.process_mode = Node.PROCESS_MODE_DISABLED; q.collision_layer = 0
		bateau = Porte_.new()
		add_child(bateau)
		indigo = Corps.new("pantin_indigo", true)
		bateau.add_child(indigo)
		indigo.position = Vector3(0, 0.04, 0.55); indigo.scale = Vector3(1.10, 0.98, 1.10)
		poisson = Formes.noeud(self)
		peau = Corps.new("outremer", true)
		peau.scale = Vector3.ONE * ObjetsU.Outremer.E
		var p := Formes.noeud(poisson)
		p.rotation.x = PI / 2
		p.add_child(peau)
		peau.regle("doux", 0.35)
		for q in peau.find_children("*", "MeshInstance3D", true, false): q.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.3), Vector3(3.2, 3.6, 2.6))
		fil = MeshInstance3D.new()
		var c := Formes.cylindre(0.035, 0.035, 1.0, 6)
		fil.mesh = c
		fil.material_override = Formes.matiere(Color("4a3a78"), 0.0, false)
		add_child(fil)
		for i in BOUEES: portes.append(_porte(i))
		var h: Heros = monde.heros
		monde.histoire.scene = true
		h.controle = false
		h.liberer()
		_place(0.0)
		_cam = _camera()
		monde.cam.fixe = _cam
		Jeu.son("outremer")
		Jeu.message.emit("À gauche, à droite : passe entre les bouées !", 3.4)
	func _exit_tree() -> void: if en_cours == self: en_cours = null
	func _porte(i: int) -> Node3D:              # deux bouées et une guirlande au-dessus
		var n := Formes.noeud(self)
		var b := (i + 1.4) * TAU / PAS
		n.position = ou(b, ecart(i))
		n.rotation.y = -(a0 + b)
		var l := large()
		for s in [-1.0, 1.0]:
			var q := Formes.noeud(n, Vector3(s * (l + 0.35), 0, 0))
			Formes.pose(q, Formes.boule(0.44, 16), Formes.matiere(Color("e2503f")), Vector3(0, 0.12, 0))
			Formes.pose(q, Formes.cylindre(0.455, 0.455, 0.20, 18), Formes.matiere(Color("fff3df")), Vector3(0, 0.14, 0))
			Formes.pose(q, Formes.cylindre(0.05, 0.04, 1.7, 8), Formes.matiere(Color("b9774a")), Vector3(0, 1.1, 0))
		var m := Formes.matiere(Color("ffcb3d"), 0.2, false)
		for j in 7:
			var u := j / 6.0 * 2.0 - 1.0
			var f := Formes.pose(n, ObjetsH.papier(0.34, -0.36, 3), Formes.matiere(Color(["f2553d", "ffcb3d", "4fa3e0", "8cc061"][j % 4]), 0.1, false), Vector3(u * (l + 0.2), 1.86 - 0.30 * (1.0 - u * u), 0))
			f.name = "f%d" % j
		n.set_meta("m", m)
		n.visible = i < 4
		return n
	func _tangente(b: float) -> Vector3: return Vector3(-sin(a0 + b), 0, cos(a0 + b))
	func _place(dt: float) -> void:
		var p := ou(a, x)
		var tg := _tangente(a)
		var cap := atan2(tg.x, tg.z) - vx * 0.055
		var haut := 0.05 * sin(age * 3.0) + 1.5 * sin(clampf(saut, 0.0, 1.0) * PI) * float(saut > 0.0)
		bateau.global_position = p + Vector3.UP * haut
		bateau.rotation = Vector3(-0.10 * clampf(v / 12.0, 0.0, 1.0) - 0.30 * cos(clampf(saut, 0.0, 1.0) * PI) * float(saut > 0.0), cap, vx * 0.045)
		var h: Heros = monde.heros
		h.global_position = bateau.to_global(Vector3(0, 0.09, -1.35))
		h.vh = Vector3.ZERO; h.vy = 0.0; h.v = 0.0; h.velocity = Vector3.ZERO
		if h.etat != Heros.E.SOL: h._va(Heros.E.SOL)
		h.cap = cap
		# Outremer, devant, au bout du fil
		var b := a + 9.0 / R
		var q := ou(b, x * 0.45 + 0.5 * sin(age * 0.9)); var tq := _tangente(b)
		var y := -2.15 + 0.22 * sin(age * 1.7)
		var pique := 0.05 * sin(age * 1.7)
		if plonge >= 0.0:                            # il saute hors de l'eau !
			y += 7.2 * sin(plonge * PI)
			pique = -0.62 * cos(plonge * PI)
		poisson.global_position = Vector3(q.x, eau() + y, q.z)
		poisson.rotation = Vector3(pique, atan2(tq.x, tq.z) + 0.05 * sin(age * 2.4), 0.05 * sin(age * 1.2))
		var oe := peau.os
		var f := 1.0 - exp(-7.0 * dt)
		var bat := 0.5 * sin(age * 4.2)
		oe["aileG"].vers(Vector3(0, 0, 0.5 + bat), f); oe["aileD"].vers(Vector3(0, 0, -0.5 - bat), f)
		oe["queue"].vers(Vector3(0.30 * sin(age * 4.2), 0, 0), f); oe["bout"].vers(Vector3(0.42 * sin(age * 4.2 - 0.9), 0, 0), f)
		peau.mine("sourire", 1.2); peau.mine("ouvert", 1.0)
		var u: Vector3 = bateau.to_global(Vector3(0, 0.80, 2.30)); var w: Vector3 = poisson.to_global(Vector3(0, 0.4, 0.6))
		var e := w - u
		fil.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, e.normalized())).scaled(Vector3(1, 1, 1)) * Basis.from_scale(Vector3(1, e.length(), 1)), (u + w) / 2)
	func _camera() -> Transform3D:
		var tg := _tangente(a); var p := ou(a, x * 0.75)
		return monde.histoire.vue(p - tg * 8.6 + Vector3.UP * 4.4, p + tg * 7.0 + Vector3.UP * 0.9)
	func _physics_process(dt: float) -> void:
		if fini: return
		age += dt
		var vise := lerpf(9.5, 12.8, clampf((a - TAU * 0.9) / 2.0, 0.0, 1.0))
		v = move_toward(v, vise, 4.0 * dt)
		var g := Input.get_axis("gauche", "droite")
		if Jeu.vite and has_meta("barre"): g = float(get_meta("barre"))
		vx = move_toward(vx, g * 7.0, 26.0 * dt)
		x = clampf(x + vx * dt, -BORD, BORD)
		if absf(x) >= BORD: vx *= 0.8
		a += v * dt / R
		if saut > 0.0:
			saut += dt / 0.75
			if saut >= 1.0: saut = 0.0; _gicle(1.6); Jeu.son("plouf", 1.2, 0.8)
		if plonge >= 0.0:
			plonge += dt / 1.7
			if plonge >= 1.0: plonge = -1.0; _eclabousse()
		elif a > TAU * 1.05 and a < TAU * 1.05 + 0.1 or a > TAU * 1.72 and a < TAU * 1.72 + 0.1:
			plonge = 0.0
			_eclabousse()
			Jeu.son("outremer", 1.1)
		_place(dt)
		_pl -= dt
		if _pl <= 0.0 and saut <= 0.0: _pl = 0.07; _gicle(0.5)
		indigo.vit(dt)
		var j := 0.9 + 0.5 * sin(age * 6.0) if saut > 0.0 or v > 11.0 else 0.0
		indigo.os["brasG"].rotation = Vector3(-1.5 - j, 0, 0.25); indigo.os["brasD"].rotation = Vector3(-1.5 - j, 0, -0.25)
		indigo.mine("sourire", 1.3)
		if k < portes.size() and a >= (k + 1.4) * TAU / PAS: _passe()
		for i in portes.size():
			var n: Node3D = portes[i]
			n.position.y = eau() + 0.08 * sin(age * 2.0 + i)
			if i == k: n.scale = Vector3.ONE * (1.0 + 0.05 * sin(age * 8.0))
		_cam = _cam.interpolate_with(_camera(), 1.0 - exp(-6.0 * dt))
		monde.cam.fixe = _cam
		if a >= TAU * 2.0 + 0.75: _arrive()
	func _passe() -> void:
		var n: Node3D = portes[k]
		if absf(x - ecart(k)) < large():
			prises += 1
			Jeu.son("ping", 0.75 + 0.045 * prises)
			Formes.particules(monde.lieu, bateau.global_position + Vector3.UP * 1.4, Color("ffcb3d"), 20, 6.0, 0.12)
			Jeu.message.emit("%d" % prises, 0.8)
			if k % 4 == 3: saut = 0.01; Jeu.son("saut2", 0.8)
		else:
			Jeu.son("boing", 0.7, 0.6)
			vx = -signf(x - ecart(k)) * 3.0
		n.visible = false
		if k + 4 < portes.size(): portes[k + 4].visible = true
		k += 1
	func _gicle(f: float) -> void:
		for s in [-1.0, 1.0]: Formes.particules(monde.lieu, bateau.to_global(Vector3(s * 0.7, 0.1, 0.4)), Color("d8f1ff"), int(5 * f + 2), 3.0 + 2.0 * f, 0.10, 0.5)
	func _eclabousse() -> void:
		monde.cam.secoue(0.25)
		Jeu.son("plouf", 0.6)
		var p := Vector3(poisson.global_position.x, eau(), poisson.global_position.z)
		for i in 5: Formes.particules(monde.lieu, p + Vector3(cos(i * 1.26) * 3.0, 0.2, sin(i * 1.26) * 3.0), Color("c9ecff"), 24, 11.0, 0.18, 0.9)
	func _arrive() -> void:
		fini = true
		Jeu.son("eclat")
		await monde.ui.rideau(1.0, 0.35)
		var h: Heros = monde.heros
		for q in monde.get_tree().get_nodes_in_group("outremer"): q.visible = true; q.process_mode = Node.PROCESS_MODE_INHERIT; q.collision_layer = 1
		quai.bateau.visible = true; quai.pantin.visible = true
		var av := quai.pantin.global_basis.z.normalized()
		h.placer(quai.pantin.global_position + av * 1.9 + Vector3.UP * 0.2, atan2(-av.x, -av.z))
		monde.cam.fixe = null
		monde.histoire.scene = false
		h.controle = true
		var n := prises
		var his = monde.histoire
		visible = false
		bateau.collision_layer = 0
		await monde.ui.rideau(0.0, 0.35)
		en_cours = null
		queue_free()
		await Recits.regate_finie(his, n)

# --------------------------------------------------------------------------- le Roi, quand il nous suit : cinq pattes, et du flair
const DEHORS := ["jardin", "bourg", "vallee", "collines", "grandpays", "fete", "iles"]
static func chien(monde) -> void:                        # à l'arrivée dans un lieu, et quand on l'appelle ou le renvoie
	for x in monde.get_tree().get_nodes_in_group("compagnon"): x.remove_from_group("compagnon"); x.queue_free()
	var chez: Node3D = monde.get_tree().get_first_node_in_group("roi")
	var suit: bool = Jeu.fait("roi_suit") and DEHORS.has(monde.nom)
	if chez: chez.visible = not suit; chez.process_mode = Node.PROCESS_MODE_DISABLED if suit else Node.PROCESS_MODE_INHERIT
	if not suit: return
	var c := Compagnon.new(monde)
	monde.lieu.add_child(c)
	c.global_position = chez.global_position if chez and chez.global_position.distance_to(monde.heros.global_position) < 20.0 else monde.heros.global_position - monde.heros.avant() * 1.8
class Compagnon extends Node3D:
	const TAILLE := 1.05
	var monde
	var qui := "roi"
	var corps: Corps
	var fil := PackedVector3Array()          # là où Ocre a posé les pieds
	var mode := "suit"                       # suit, saute, flaque, flaire
	var t := 0.0
	var age := 0.0
	var cap := 0.0
	var v := 0.0
	var _saut := []
	var _cherche := 0.0
	var _piste: Array = []                   # [genre, où]
	var _dits := {}
	var _dy := 0.0
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("compagnon"); add_to_group("parleurs")
		corps = Corps.new("roi", true)
		ObjetsH.couronne(corps)
		corps.scale = Vector3.ONE * TAILLE
		add_child(corps)
	# --- le flair : la chose cachée la plus proche
	func _renifle() -> void:
		_piste = []
		var p: Vector3 = monde.heros.global_position
		var d0 := 15.0
		for q in [["perle", "perles"], ["croquis", "croquis"], ["objet", "trouvailles"], ["coin", "coins"], ["pinceau", "pinceaux_perdus"]]:
			for x in get_tree().get_nodes_in_group(q[1]):
				if not (x is Node3D) or not x.is_visible_in_tree() or x.is_queued_for_deletion(): continue
				var d: Vector3 = x.global_position - p
				var l := Vector2(d.x, d.z).length() + 0.7 * absf(d.y)
				if l < d0: d0 = l; _piste = [q[0], x]
	func piste() -> String:
		if _piste.is_empty() or not is_instance_valid(_piste[1]): return ""
		var d: Vector3 = _piste[1].global_position - monde.heros.global_position
		var ou := "En haut. Très en haut." if d.y > 6.0 else "Plus haut que ma truffe." if d.y > 2.0 else "En dessous. Sous l'eau, ou sous la terre." if d.y < -2.5 else "Tout près, au ras du sol." if Vector2(d.x, d.z).length() < 5.0 else "Droit devant ma truffe."
		return {"perle": "Ça sent la perle. ", "croquis": "Ça sent le vieux papier. Un dessin de Garance. ", "objet": "Ça sent quelqu'un qui a perdu quelque chose. ", "coin": "Ça sent le crayon gris : un coin que personne n'a peint. ", "pinceau": "Ça sent le poil de pinceau ! "}[_piste[0]] + ou
	func _physics_process(dt: float) -> void:
		age += dt; t += dt
		var h: Heros = monde.heros
		var p := h.global_position
		if h.is_on_floor() and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.GLISSE, Heros.E.OMBRE] and (fil.is_empty() or fil[-1].distance_to(p) > 0.55):
			fil.append(p)
			if fil.size() > 90: fil.remove_at(0)
		var d := (p - global_position) * Vector3(1, 0, 1)
		var loin := global_position.distance_to(p)
		_cherche -= dt
		if _cherche <= 0.0: _cherche = 0.6; _renifle()
		var libre: bool = not monde.occupe and not monde.histoire.scene
		var court := 0.0
		match mode:
			"suit", "flaire":
				if loin > 24.0 and fil.size() and h.is_on_floor(): _flaque(); return
				var but := fil[0] if fil.size() else global_position
				while fil.size() > 1 and (but - global_position).length() < 0.6: fil.remove_at(0); but = fil[0]
				var reste := 0.0
				for i in range(1, fil.size()): reste += fil[i - 1].distance_to(fil[i])
				var e := but - global_position
				if reste + e.length() > 2.6 and d.length() > 2.0 or e.length() > 4.0:
					mode = "suit"
					var plat := Vector3(e.x, 0, e.z)
					if absf(e.y) > 0.9 or plat.length() > 1.7:
						if plat.length() > 9.0 or absf(e.y) > 7.0: _flaque()
						else: _bondit(but)
						return
					v = move_toward(v, clampf((reste + e.length() - 1.6) * 2.4, 2.0, 10.0), 26.0 * dt)
					if plat.length() > 0.02:
						cap = rotate_toward(cap, atan2(plat.x, plat.z), 10.0 * dt)
						global_position += plat.normalized() * minf(plat.length(), v * dt)
					var s := ObjetsH.sol(monde, global_position, 0.9, 1.6)
					global_position.y = lerpf(global_position.y, s.y if s != Vector3.INF else but.y, 1.0 - exp(-14.0 * dt))
					court = clampf(v / 6.0, 0.2, 1.4)
				else:
					v = move_toward(v, 0.0, 30.0 * dt)
					if _piste.size() and is_instance_valid(_piste[1]) and v < 0.3:
						var q: Vector3 = _piste[1].global_position - global_position
						cap = rotate_toward(cap, atan2(q.x, q.z), 4.0 * dt)
						if mode != "flaire": mode = "flaire"; t = 0.0
						var k: int = _piste[1].get_instance_id()
						if t > 0.8 and libre and not _dits.has(k):
							_dits[k] = true
							Jeu.son("chien", 1.15, 0.7)
							_dy = 3.2
							if not Jeu.fait("chien_flaire"): Jeu.faire("chien_flaire"); Jeu.message.emit("%s a senti quelque chose. Demande-lui !" % Recits.nom_roi(), 3.6)
					else:
						if mode == "flaire": mode = "suit"
						if d.length() > 0.6: cap = rotate_toward(cap, atan2(d.x, d.z), 3.5 * dt)
				if libre and loin < 2.2 and h.etat == Heros.E.SOL and h.v < 0.6 and not monde.ui.invite_active():
					monde.ui.invite(self)
					if h.controle and Input.is_action_just_pressed("parler"): Recits.compagnon(monde.histoire, self)
			"saute":
				var k := minf(1.0, t / float(_saut[2]))
				var a: Vector3 = _saut[0]; var b: Vector3 = _saut[1]
				global_position = a.lerp(b, k) + Vector3.UP * (float(_saut[3]) * 4.0 * k * (1.0 - k))
				court = 0.3
				if k >= 1.0: mode = "suit"; t = 0.0; Jeu.son("pas_herbe", 0.7, 0.6)
			"flaque":                                       # trop loin : il redevient une tache, et il ressort à côté
				var k := clampf(t / 0.35, 0.0, 1.0)
				if t < 0.35: corps.scale = Vector3(1.0 + k, 1.0 - 0.96 * k, 1.0 + k) * TAILLE; return
				if not _saut.is_empty() and h.is_on_floor():
					global_position = fil[maxi(0, fil.size() - 3)] if fil.size() else p
					fil = PackedVector3Array([p])
					_saut = []
					Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, Color("4a4358"), 16, 4.0, 0.12)
				if _saut.is_empty():
					var q := clampf((t - 0.35) / 0.4, 0.0, 1.0)
					corps.scale = Vector3(2.0 - q, 0.04 + 0.96 * q, 2.0 - q) * TAILLE
					if q >= 1.0: mode = "suit"; t = 0.0
				else: t = 0.35
				return
		rotation.y = cap
		_anime(dt, court, h)
	func _bondit(p: Vector3) -> void:
		mode = "saute"; t = 0.0
		var e := p - global_position
		_saut = [global_position, p, clampf(Vector2(e.x, e.z).length() / 8.0, 0.35, 1.0), maxf(0.5, e.y * 0.5 + 0.7)]
		if Vector2(e.x, e.z).length() > 0.1: cap = atan2(e.x, e.z)
	func _flaque() -> void:
		mode = "flaque"; t = 0.0
		_saut = [1]
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.2, Color("4a4358"), 16, 4.0, 0.12)
	func _anime(dt: float, court: float, h: Heros) -> void:
		ObjetsH.anime_roi(corps, dt, age, court, mode == "flaire")
		_dy = maxf(0.0, _dy - 9.0 * dt)
		corps.position.y = 0.10 * absf(sin(age * 11.0)) * minf(1.0, court) + 0.12 * absf(sin(_dy * 3.0))
		if corps.parle <= 0.0: corps.mine("bouche", 0.8 if _dy > 1.0 else 0.0)
		corps.mine("sourire", 1.1)
		var q := h.global_position - global_position
		corps.mine("regard", Vector2(clampf(Vector3(cos(cap), 0, -sin(cap)).dot(q) * 0.3, -1, 1), clampf(q.y * 0.3, -0.6, 0.8)) if mode != "flaire" else Vector2.ZERO)
static func couronne(c: Corps) -> Node3D:               # posée un peu de travers, entre les deux oreilles
	var n := Node3D.new()
	c.attache("haut", n)
	n.position = Vector3(0, 0.335, 0.0)
	n.rotation = Vector3(-0.10, 0, 0.08)
	var or_ := Formes.matiere(Color("f0b93a"), 0.1)
	or_.set_shader_parameter("vivant", 1.0)
	Formes.pose(n, Formes.cylindre(0.225, 0.255, 0.12, 14), or_)
	for i in 5:
		var a := TAU * i / 5
		Formes.pose(n, Formes.cylindre(0.07, 0.0, 0.16, 6), or_, Vector3(cos(a) * 0.215, 0.12, sin(a) * 0.215))
	return n
# le trot du chien à cinq pattes : la cinquième est toujours en retard d'un temps
static func anime_roi(c: Corps, dt: float, age: float, court: float, flaire: bool) -> void:
	if dt > 0.0: c.vit(dt)
	else: dt = 1.0 / 60.0                                  # (le Roi, dans sa clairière, respire déjà tout seul)
	var os_ := c.os
	var f := 1.0 - exp(-10.0 * dt)
	var q := age * 11.0
	for k in [["piedAG", 0.0], ["piedAD", PI], ["piedG", PI], ["piedD", 0.0], ["piedM", PI * 0.6]]: if os_.has(k[0]): os_[k[0]].vers(Vector3(0.75 * minf(1.0, court) * sin(q + float(k[1])), 0, 0), minf(1.0, f * 2.0))
	if os_.has("queue"): os_["queue"].vers(Vector3(-0.5 if flaire else 0.0, 0.0 if flaire else 0.6 * sin(age * (9.0 + 6.0 * court)), 0), f)
	if os_.has("queue2"): os_["queue2"].vers(Vector3(-0.3 if flaire else 0.0, 0.0 if flaire else 0.5 * sin(age * (9.0 + 6.0 * court) - 0.8), 0), f)
	for k in [["orG", 1.0], ["orD", -1.0]]: if os_.has(k[0]): os_[k[0]].vers(Vector3(0.10 * sin(q), 0, float(k[1]) * (0.35 if flaire else 0.12 * sin(age * 2.0) + 0.5 * court * absf(sin(q)))), f)
	if os_.has("haut"): os_["haut"].vers(Vector3(0.34 + 0.05 * sin(age * 13.0) if flaire else 0.03 * sin(age * 2.2), 0, 0.03 * sin(age * 1.3)), f)
	if os_.has("pointe"): os_["pointe"].rotation = Vector3(0.25 * sin(age * 6.0), 0, 0.2 * sin(age * 4.3))
