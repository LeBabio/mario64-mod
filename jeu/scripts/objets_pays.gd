class_name ObjetsP
# Le Grand Pays : les points de vue de Sienne, les cerfs-volants, et le taille-crayon.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"vue": return Vue.new(monde, o)
		"cerfvolant": return CerfVolant.new(monde, o)
		"taillecrayon": return TailleCrayon.new(monde, o.get("avale", ""))
		"punaise": return Punaise.new(monde)
		"panorama": return Panorama.new(o)
		"verrou": return Verrou.new(monde, o)
		"corbeille": return Corbeille.new(monde, o)
	return null

# ---------------------------------------------------------------- un lointain peint, derrière une porte (outils/peindre_cartes.py)
class Panorama extends Node3D:
	var o: Dictionary
	func _init(d: Dictionary) -> void: o = d
	func _ready() -> void:
		var q := QuadMesh.new()
		q.size = Vector2(o["l"], o["h"])
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/panorama.gdshader")
		mat.set_shader_parameter("image", load("res://assets/textures/%s.webp" % o["image"]))
		mat.set_shader_parameter("plein", o.get("plein", false))
		mat.render_priority = -1
		Formes.pose(self, q, mat)

# ---------------------------------------------------------------- la barre d'une barrière : elle ne se soulève que d'un côté (derrière, -z). Un raccourci qu'on s'ouvre soi-même
class Verrou extends Node3D:
	var monde
	var o: Dictionary
	var barre: Node3D
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		var bois := Formes.matiere(Color("8a5a36")); var fer := Formes.matiere(Color("4a4356"))
		for s in [-1.0, 1.0]:                              # deux crochets, sur les battants
			Formes.pose(self, Formes.gelule(0.05, 0.42), fer, Vector3(s * 1.15, 1.42, -0.14))
		barre = Formes.noeud(self, Vector3(0, 1.5, -0.04))
		Formes.pose(barre, Formes.gelule(0.11, 3.5), bois, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2))
		for s in [-1.0, 1.0]: Formes.pose(barre, Formes.gelule(0.125, 0.34), fer, Vector3(s * 1.5, 0, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		if Jeu.fait(o["cle"]): _pose()
	func _pose() -> void:                                  # à terre, contre le rocher
		get_child(0).hide(); get_child(1).hide()
		barre.position = Vector3(3.5, 0.95, -0.9)
		barre.rotation = Vector3(0.12, 0.35, 1.05)
	func _physics_process(_dt: float) -> void:
		if Jeu.fait(o["cle"]): return
		var h: Heros = monde.heros
		var d := to_local(h.global_position)
		if d.z > 0.3 or d.z < -2.6 or absf(d.x) > 2.4 or absf(d.y) > 1.6 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "soulever la barre")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			Jeu.faire(o["cle"])
			Jeu.son("levier")
			get_child(0).hide(); get_child(1).hide()
			var t := create_tween()
			t.tween_property(barre, "position", Vector3(0.6, 2.0, -0.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(barre, "rotation:z", 0.25, 0.35)
			t.tween_property(barre, "position", Vector3(3.5, 0.95, -0.9), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(barre, "rotation", Vector3(0.12, 0.35, 1.05), 0.45)
			t.tween_callback(func(): Jeu.son("toc"))
			t.tween_callback(func(): Jeu.son("porte", 0.8, 0.8))
			t.tween_callback(func(): monde.ui.dire("Un raccourci ! La barrière reste ouverte des deux côtés.", 4.5)).set_delay(1.4)

# ---------------------------------------------------------------- un point de vue : un petit cadre vide sur un pied. Ce qu'on y regarde se dessine sur la carte
class Vue extends Node3D:
	var monde
	var o: Dictionary
	var id: int
	var fanion: Node3D
	var tissu: MeshInstance3D
	var age := randf() * 6.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
		id = int(d["id"])
	func vu() -> bool: return Jeu.fait("t_sienne_%d" % id)      # (le croquis est retrouvé : scripts/maquette.gd)
	func croquis() -> Texture2D:
		var f := "res://assets/textures/croquis_carte_%d.webp" % id
		return load(f) if ResourceLoader.exists(f) else null
	func zone() -> Array: return monde.infos["vues"][id]
	func _ready() -> void:
		add_to_group("vues")
		var z := zone()
		rotation.y = atan2(float(z[3]) - global_position.x, float(z[4]) - global_position.z)
		var bois := Formes.matiere(Color("8a5a38")); var or_ := Formes.matiere(Color("f0b83c"), 0.12)
		or_.set_shader_parameter("vivant", 1.0)
		for i in 3: Formes.pose(self, Formes.cylindre(0.045, 0.055, 1.25, 8), bois, Vector3(sin(i * TAU / 3) * 0.24, 0.58, cos(i * TAU / 3) * 0.24), Vector3.ONE, Vector3(-cos(i * TAU / 3) * 0.34, 0, sin(i * TAU / 3) * 0.34))
		for s in [-1, 1]:
			Formes.pose(self, Formes.boite(Vector3(0.10, 0.74, 0.09)), or_, Vector3(s * 0.46, 1.52, 0))
			Formes.pose(self, Formes.boite(Vector3(1.02, 0.10, 0.09)), or_, Vector3(0, 1.52 + s * 0.36, 0))
			for q in [-1, 1]: Formes.pose(self, Formes.boule(0.085, 10), or_, Vector3(s * 0.46, 1.52 + q * 0.36, 0))
		var cr := croquis()                                    # le croquis de Garance, punaisé dans le cadre
		if cr:
			var q := QuadMesh.new(); q.size = Vector2(0.88, 0.68)
			var mc := ShaderMaterial.new()
			mc.shader = preload("res://shaders/feuille.gdshader")
			mc.set_shader_parameter("image", cr)
			for s in [0.0, PI]: Formes.pose(self, q, mc, Vector3(0, 1.52, 0.012 if s == 0.0 else -0.012), Vector3.ONE, Vector3(0, s, 0))
		Formes.pose(self, Formes.cylindre(0.05, 0.04, 3.4, 8), bois, Vector3(0.72, 1.7, 0))
		Formes.pose(self, Formes.boule(0.10, 12), or_, Vector3(0.72, 3.44, 0))
		fanion = Formes.noeud(self, Vector3(0.72, 3.05, 0))
		tissu = Formes.pose(fanion, _drapeau(), null, Vector3.ZERO)
		_teinte()
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.34; k.height = 1.9
		c.shape = k; c.position.y = 0.95
		var b := StaticBody3D.new()
		b.collision_layer = 16; b.collision_mask = 0
		b.add_child(c)
		add_child(b)
	func _drapeau() -> ArrayMesh:                          # une flamme de tissu, cousue en huit bandes
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f in [1, -1]:
			for i in 8:
				var a := i / 8.0; var b := (i + 1) / 8.0
				var h := func(u: float) -> float: return 0.30 * (1.0 - u * 0.94)
				var p := [Vector3(a * 1.3, h.call(a), 0), Vector3(b * 1.3, h.call(b), 0), Vector3(b * 1.3, -h.call(b), 0), Vector3(a * 1.3, -h.call(a), 0)]
				for q in ([0, 1, 2, 0, 2, 3] if f > 0 else [0, 2, 1, 0, 3, 2]):
					st.set_normal(Vector3(0, 0, f)); st.add_vertex(p[q])
		return st.commit()
	func _teinte() -> void:
		var m := Formes.matiere(Color("6cc05a") if vu() else Color("ea4a34"), 0.18)
		m.set_shader_parameter("vivant", 1.0)
		tissu.material_override = m
	func _process(dt: float) -> void:
		age += dt
		fanion.rotation = Vector3(0, 0.45 * sin(age * 1.4) + 0.12 * sin(age * 6.0), 0.07 * sin(age * 3.1))
		fanion.scale.x = 1.0 + 0.06 * sin(age * 7.0)
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		if monde.occupe or monde.histoire.scene or h.global_position.distance_to(global_position) > 2.0: return
		monde.ui.invite(self, "regarder le croquis")
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): regarde()
	func regarde() -> void:
		var z := zone()
		var his = monde.histoire
		var neuf := not Jeu.fait("vue_%d" % id)
		var but := Vector3(z[3], global_position.y * 0.35, z[4])
		var a := global_position + Vector3.UP * 1.9
		var d := (but - a).normalized()
		his._debut()
		his.vol(his.vue(a - d * 0.4, but), his.vue(a + d * 9.0 + Vector3.UP * 7.0, but), 4.2)
		Jeu.son("carte")
		monde.ui.lieu(z[6])
		await his.attend(1.4)
		if neuf:
			Jeu.son("vue")
			Jeu.faire("vue_%d" % id)
		await his.attend(2.4)
		if croquis(): await monde.ui.montre_feuille(croquis(), "Le croquis de Garance", z[6])
		his._fin()
		monde.cam.derriere()
		if neuf and not Jeu.fait("carte_peinte"): await his.dit([["plume", "C'est l'écriture de Garance, au dos : « Le pays, comme je le veux. »", "curieux"], ["plume", "Et là, sur la table, il y a le même, en papier mâché. Sauf qu'il ne ressemble pas au croquis. Tu vois ce que je vois ?"]])

# ---------------------------------------------------------------- un cerf-volant, au bout de son fil
class CerfVolant extends Node3D:
	var monde
	var o: Dictionary
	var c: Node3D
	var fil: MeshInstance3D
	var noeuds: Array[MeshInstance3D] = []
	var age := 0.0
	var haut := 12.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
		haut = float(o.get("h", 12.0))
		age = float(o.get("phase", 0.0)) * 3.0
	func _ready() -> void:
		var t := Color(o.get("teinte", "e2503c"))
		var m := Formes.matiere(t, 0.10, false); var m2 := Formes.matiere(t.lerp(Color("fff6e0"), 0.62), 0.10, false); var bois := Formes.matiere(Color("a9743f"))
		Formes.pose(self, Formes.cylindre(0.07, 0.05, 0.7, 8), bois, Vector3(0, 0.3, 0), Vector3.ONE, Vector3(0, 0, 0.14))
		Formes.pose(self, Formes.boule(0.12, 10), m, Vector3(-0.05, 0.68, 0))
		c = Formes.noeud(self)
		# la toile : quatre triangles, un peu pliés sur l'arête
		for q in 4:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var s := 1.0 if q % 2 == 0 else -1.0
			var bout := Vector3(0, 1.05, 0) if q < 2 else Vector3(0, -1.75, 0)
			var p := [Vector3(0, 0, 0.18), Vector3(s * 1.05, 0, -0.08), bout]
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			for f in [[0, 1, 2, n], [0, 2, 1, -n]]:
				for i in 3: st.set_normal(f[3]); st.add_vertex(p[f[i]])
			Formes.pose(c, st.commit(), m if q in [0, 3] else m2)
		Formes.pose(c, Formes.cylindre(0.028, 0.028, 2.8, 6), bois, Vector3(0, -0.35, 0.15))
		for i in 6: noeuds.append(Formes.pose(self, Formes.boule(0.15, 8), m if i % 2 else m2, Vector3.ZERO, Vector3(1.5, 0.55, 0.5)))
		var blanc := StandardMaterial3D.new()
		blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blanc.albedo_color = Color("5a4a48")
		fil = Formes.pose(self, Formes.cylindre(0.014, 0.014, 1.0, 5), blanc)
		fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(dt: float) -> void:
		if monde.heros.global_position.distance_to(global_position) > 160.0: return
		age += dt
		var p := Vector3(1.6 * sin(age * 0.55) + 0.7 * sin(age * 1.3), haut + 1.0 * sin(age * 0.8), -haut * 0.42 + 1.1 * sin(age * 0.42))
		c.position = p
		c.rotation = Vector3(-0.55 + 0.12 * sin(age * 1.1), 0.25 * sin(age * 0.6), 0.28 * cos(age * 0.55) + 0.08 * sin(age * 2.6))
		var base := c.transform * Vector3(0, -1.75, 0)
		for i in noeuds.size():
			var u := (i + 1) * 0.62
			noeuds[i].position = base + Vector3(0.34 * u * sin(age * 2.2 - u * 1.3) * 0.6, -u * 0.8, -u * 0.55)
			noeuds[i].rotation.z = 0.9 * sin(age * 2.2 - u * 1.3)
		var a := Vector3(-0.05, 0.68, 0)
		var d := p - a
		fil.transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1)), a + d * 0.5)

# ---------------------------------------------------------------- le taille-crayon : il fonce tout droit, la bouche ouverte. Il ne sait pas s'arrêter : qu'il se coince donc !
class TailleCrayon extends CharacterBody3D:
	const VITE := 10.0
	var monde
	var rayon := 0.6
	var corps: Node3D
	var peau: Corps
	var etoiles: Node3D
	var mode := "attend"
	var t := 0.0
	var age := randf() * 5.0
	var cap := 0.0
	var vy := 0.0
	var vit := 0.0
	var depart := Vector3.ZERO
	var _penche := 0.0
	var _tasse := 1.0
	var _dit := false
	var sol: Sol
	var _recul := Vector3.ZERO
	var avale := ""                                       # celui qui a avalé un pinceau de la collection : il est plus gros, et ça dépasse
	func _init(w, a := "") -> void:
		monde = w
		avale = a if not Pinceaux.a(a) else ""
	# --- ce que le sol lui fait (Sol) : au bout du bleu, il se plante, la lame coincée
	func expulse(e: Vector3) -> void: _va("coince"); vit = 0.0; _recul = e * 0.6; _tasse = 0.6; Jeu.son("coince", 1.1)
	func recule(e: Vector3) -> void: _va("derape"); vit = 0.0; _recul = e
	func bondit() -> void: if mode in ["fonce", "vu"]: _va("derape"); vit *= 0.5
	func revenu() -> void: _va("coince"); t = 1.4; vit = 0.0; vy = 4.0
	func _ready() -> void:
		sol = Sol.new(self, monde, ["jaune"])
		for g in ["frappable", "ennemis", "taillecrayons"]: add_to_group(g)
		collision_layer = 0
		collision_mask = 1
		floor_max_angle = deg_to_rad(50)
		floor_snap_length = 0.35
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.46
		c.shape = s
		c.position.y = 0.47
		add_child(c)
		cap = randf() * TAU
		corps = Formes.noeud(self)
		peau = Corps.new("taillecrayon", true)
		corps.add_child(peau)
		if avale != "":
			peau.scale = Vector3.ONE * 1.4
			var q := Corps.new(Pinceaux.modele(avale), true)
			corps.add_child(q)
			q.scale = Vector3.ONE * 1.25
			q.transform = Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0.42)).scaled(Vector3.ONE * 1.25), Vector3(0.10, 0.92, -0.10))
		etoiles = Formes.noeud(self, Vector3(0, 1.35, 0))
		var jaune := Formes.matiere(Color("ffd34d"), 0.5)
		jaune.set_shader_parameter("vivant", 1.0)
		for i in 3: Formes.pose(etoiles, Formes.boule(0.09, 6), jaune, Vector3(cos(TAU * i / 3) * 0.55, 0, sin(TAU * i / 3) * 0.55))
		etoiles.visible = false
	func _va(m: String) -> void:
		mode = m
		t = 0.0
	func sonne() -> bool: return mode in ["coince", "derape"]
	func _vide(av: Vector3) -> bool: return monde.heros._rayon(global_position + av + Vector3.UP * 0.6, global_position + av + Vector3.DOWN * 1.7).is_empty() or monde.eau_a(global_position + av) > global_position.y - 0.1
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		t += dt
		age += dt
		if mode == "attend":
			var r: Dictionary = h._rayon(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 12.0)
			if r.is_empty() and t < 1.0: return
			if not r.is_empty(): global_position = r.position + Vector3.UP * 0.02
			depart = global_position
			_va("flane")
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		var vers := atan2(plat.x, plat.z)
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		var hum := 0.2; var penche := 0.0; var tasse := 1.0; var pas := 0.0
		var av := Vector3(sin(cap), 0, cos(cap))
		match mode:
			"flane":
				vit = 1.4 if fmod(age, 6.0) < 4.2 else 0.0
				pas = vit * 5.0
				if t > 2.8:
					t = randf()
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 6.0 else randf() * TAU
				if _vide(av): vit = 0.0; cap += 2.6 * dt
				if libre and plat.length() < 13.0 and absf(d.y) < 3.0 and h.is_on_floor():
					_va("vu")
					vy = 4.5
					Jeu.son("taille_vu", randf_range(0.95, 1.1))
			"vu":                                    # il gratte le sol : c'est le moment de choisir où se mettre
				vit = 0.0
				hum = 0.9
				if t < 0.62: cap = rotate_toward(cap, vers, 7.0 * dt)
				penche = 0.20 * smoothstep(0.15, 0.4, t)
				pas = 26.0 * smoothstep(0.2, 0.5, t)
				corps.position.x = sin(t * 55.0) * 0.03
				if t > 0.30 and fmod(t, 0.16) < dt: Formes.particules(monde.lieu, global_position - av * 0.4 + Vector3.UP * 0.1, Color("e6cfa2"), 3, 2.0, 0.08, 0.4)
				if t > 0.95:
					corps.position.x = 0.0
					_va("fonce")
					Jeu.son("taille", randf_range(0.95, 1.08))
			"fonce":
				hum = 1.0
				vit = move_toward(vit, VITE, 34.0 * dt)
				if t < 0.5: cap = rotate_toward(cap, vers, 0.8 * dt)
				penche = 0.26
				pas = 40.0
				if fmod(t, 0.10) < dt: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.7, Color("f6d9a6"), 2, 2.4, 0.10, 0.6)
				if _vide(av * 1.1) or t > 2.0 or not libre: _va("derape"); Jeu.son("frotte", 0.7)
			"derape":                                 # il s'est arrêté tout seul, un peu essoufflé
				vit = move_toward(vit, 0.0, 26.0 * dt)
				if _vide(av * 0.8): vit = 0.0
				hum = -0.4
				penche = -0.22 * (1.0 - smoothstep(0.0, 0.6, t))
				tasse = 1.0 + 0.07 * sin(age * 11.0)
				if t > 1.3: _va("flane"); t = 1.0
			"coince":
				vit = 0.0
				hum = -1.0
				tasse = 1.0 + 0.04 * sin(age * 20.0)
				penche = 0.16 + 0.05 * sin(age * 17.0)
				if t > 3.0:
					_va("flane")
					vy = 5.0
					cap = wrapf(cap + PI, -PI, PI)
					Jeu.son("boing", 1.2, 0.6)
		av = Vector3(sin(cap), 0, cos(cap))
		vy = maxf(vy - 28.0 * dt, -25.0)
		_recul = _recul.move_toward(Vector3.ZERO, 16.0 * dt)
		velocity = av * vit * Jeu.allure() + _recul + Vector3(0, vy, 0)
		if mode != "coince" or sol.glisse > 0.0: velocity = sol.pas(dt, velocity)
		if sol.glisse > 0.0: cap = atan2(sol.dir.x, sol.dir.z); penche = -0.2
		if process_mode == PROCESS_MODE_DISABLED: return
		move_and_slide()
		if is_on_floor(): vy = maxf(vy, -1.0) if vy < 0 else vy
		if mode == "fonce" and t > 0.10:
			for i in get_slide_collision_count():
				var n := get_slide_collision(i).get_normal()
				if n.y < 0.45 and n.dot(av) < -0.45: _coince(get_slide_collision(i)); break
		rotation.y = cap
		var k := 1.0 - exp(-14.0 * dt)
		_penche = lerpf(_penche, penche, k)
		_tasse = lerpf(_tasse, tasse, k)
		corps.rotation.x = _penche
		corps.scale = Vector3(1.0 / sqrt(_tasse), _tasse, 1.0 / sqrt(_tasse))
		etoiles.visible = mode == "coince"
		etoiles.rotation.y += 5.0 * dt
		peau.vit(dt)
		peau.mine("humeur", hum)
		var w := sin(age * pas)
		peau.os["piedG"].rotation = Vector3(-0.9 * w * float(pas > 0.0), 0, 0)
		peau.os["piedD"].rotation = Vector3(0.9 * w * float(pas > 0.0), 0, 0)
		peau.os["lame"].rotation = Vector3(-0.55 * absf(sin(age * 21.0)) if mode in ["vu", "fonce"] else -0.05 - 0.05 * sin(age * 2.2), 0, 0)
		peau.os["copeau"].rotation = Vector3(0.18 * sin(age * 4.0) - (0.7 if mode == "fonce" else 0.0), 0, 0.22 * sin(age * 3.3))
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.4:
			eclate(false)
			return
		# la rencontre
		if plat.length() < 1.0 and d.y < 1.35 and d.y > -1.3 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE]:
			if h.vy < -0.5 and d.y > 0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
				if sonne() or h.etat == Heros.E.PILON and mode != "fonce": h.rebond(); eclate(true)
				else: h.rebond(); _acier(h)
			elif mode == "fonce" and h.blesser(global_position): _va("derape")
	func _coince(q: KinematicCollision3D) -> void:
		_va("coince")
		vit = 0.0
		_tasse = 0.6
		Jeu.son("coince", randf_range(0.92, 1.05))
		Formes.particules(monde.lieu, q.get_position() + Vector3.UP * 0.3, Color("f6d9a6"), 16, 4.5, 0.12)
		if monde.heros.global_position.distance_to(global_position) < 16.0: monde.cam.secoue(0.16)
	func _acier(h) -> void:                              # tant qu'il n'est pas sonné, on ne lui fait rien
		Jeu.son("coince", 1.7, 0.5)
		_tasse = 0.7
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.9, Color("e8f0ff"), 8, 4.0, 0.08)
		if mode == "flane": _va("vu")
		if not Jeu.fait("vu_taille"):
			Jeu.faire("vu_taille")
			Jeu.message.emit("De l'acier ! Fais-le foncer dans un crayon : il s'y coincera.", 4.0)
	func frappe(_genre: String, h) -> void:
		if sonne(): eclate(true)
		else: _acier(h)
	func eclate(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("copeaux", randf_range(0.95, 1.1))
		for q in [["f7b733", 14], ["f6d9a6", 18], ["f2553d", 6]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(q[0]), q[1], 6.0, 0.15)
		if gagne: Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.8, 4)
		if avale != "" and gagne:                              # il recrache ce qu'il avait avalé
			var x := ObjetsO.Trouvaille.new(monde, avale)
			var v: Vector3 = monde.heros.global_position - global_position
			x.saute = Vector3(v.x, 0, v.z).limit_length(1.0) * -1.5 + Vector3.UP * 9.0
			x.position = global_position + Vector3.UP * 1.1
			monde.lieu.add_child(x)
		queue_free()

# ---------------------------------------------------------------- la punaise : la pointe en l'air, on ne lui saute pas dessus. Un coup la retourne : elle tourne sur sa pointe, et fait rebondir
class Punaise extends CharacterBody3D:
	const TOUPIE := 5.0
	var monde
	var rayon := 0.55
	var corps: Node3D
	var peau: Corps
	var mode := "rode"
	var t := randf() * 2.0
	var age := randf() * 5.0
	var cap := 0.0
	var vy := 0.0
	var vit := 0.0
	var elan := Vector3.ZERO
	var sol: Sol
	var _recul := Vector3.ZERO
	var depart := Vector3.ZERO
	var _r := 0.0                              # 0 : la pointe en l'air ; 1 : retournée
	var _tour := 0.0
	var _tasse := 1.0
	var detour: Detour
	func _init(w) -> void: monde = w; detour = Detour.new(self, w, 0.5)
	# --- ce que le sol lui fait (Sol) : du vert, ou le bout du bleu, et la voilà sur le dos
	func expulse(e: Vector3) -> void: _retourne(e * 0.5)
	func recule(e: Vector3) -> void: _recul = e
	func bondit() -> void: _retourne(Vector3(velocity.x, 0, velocity.z))
	func revenu() -> void: _va("releve"); vy = 4.0
	func _ready() -> void:
		sol = Sol.new(self, monde, ["jaune"])
		for g in ["frappable", "ennemis", "punaises"]: add_to_group(g)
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
		peau = Corps.new("punaise", true)
		corps.add_child(peau)
	func toupie() -> bool: return mode == "toupie"
	func _va(m: String) -> void:
		mode = m
		t = 0.0
	func _vide(av: Vector3) -> bool: return monde.heros._rayon(global_position + av + Vector3.UP * 0.5, global_position + av + Vector3.DOWN * 1.2).is_empty() or monde.eau_a(global_position + av) > global_position.y + 0.1
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var plat := Vector3(d.x, 0, d.z)
		if plat.length() > 60.0: return
		t += dt
		age += dt
		var libre: bool = h.etat not in [Heros.E.FIGE, Heros.E.OMBRE] and not monde.hors_de_vue()
		var av := Vector3(sin(cap), 0, cos(cap))
		var hum := 0.3
		match mode:
			"rode":                                  # elle fait sa ronde, et s'approche à petits pas quand elle vous voit
				var loin := Vector2(depart.x - global_position.x, depart.z - global_position.z).length()
				var vu := libre and plat.length() < 6.5 and absf(d.y) < 1.2 and h.is_on_floor() and loin < 4.0        # (elle ne quitte pas son coin, et n'attend personne à l'atterrissage)
				vit = 1.9 if vu else 1.1
				hum = 0.9 if vu else 0.2
				if vu: cap = rotate_toward(cap, atan2(plat.x, plat.z), 2.6 * dt)
				elif t > 2.6:
					t = 0.0
					var r := depart - global_position
					cap = atan2(r.x, r.z) if Vector2(r.x, r.z).length() > 4.0 else randf() * TAU
				if _vide(av * 0.7): vit = 0.0; cap += (0.0 if vu else 2.8) * dt
				velocity = av * vit * Jeu.allure()
			"toupie":
				hum = -0.6
				vit = elan.length()
				elan = elan.move_toward(Vector3.ZERO, 2.2 * dt)
				if vit > 0.3 and _vide(elan.normalized() * 0.75): elan = -elan * 0.6                    # (elle ne tombe pas : elle repart dans l'autre sens)
				velocity = elan
				_tour += dt * (24.0 if t < TOUPIE - 1.0 else 24.0 * (TOUPIE - t))
				if t > TOUPIE: _va("releve"); Jeu.son("menu", 1.3, 0.5)
			"releve":
				hum = -0.3
				velocity = Vector3.ZERO
				if t > 0.5: _va("rode")
		vy = maxf(vy - 26.0 * dt, -25.0)
		_recul = _recul.move_toward(Vector3.ZERO, 16.0 * dt)
		velocity += _recul
		velocity.y = vy
		if mode == "rode":
			velocity = sol.pas(dt, velocity)
			if sol.glisse > 0.0: cap = atan2(sol.dir.x, sol.dir.z)
			elif _recul == Vector3.ZERO: velocity = detour.pas(dt, velocity)
			if process_mode == PROCESS_MODE_DISABLED: return
		move_and_slide()
		if is_on_floor(): vy = maxf(vy, -1.0) if vy < 0 else vy
		if toupie() and is_on_wall(): elan = elan.bounce(get_wall_normal()) * 0.8
		_r = move_toward(_r, 1.0 if toupie() else 0.0, dt / 0.16)
		_tasse = lerpf(_tasse, 1.0, 1.0 - exp(-9.0 * dt))
		rotation.y = cap
		# retournée, elle se tient sur sa pointe et penche en tournant
		var penche := 0.16 * _r + (0.35 * clampf(t - TOUPIE + 1.0, 0.0, 1.0) if toupie() else 0.0)
		corps.position.y = 1.18 * _r + 0.35 * sin(PI * _r) + (0.03 * absf(sin(age * 9.0)) if not toupie() else 0.0)
		corps.basis = Basis(Vector3.UP, _tour) * Basis(Vector3.RIGHT, penche) * Basis(Vector3.RIGHT, PI * _r) * Basis.from_scale(Vector3(1.0 / sqrt(_tasse), _tasse, 1.0 / sqrt(_tasse)))
		peau.vit(dt)
		peau.mine("humeur", hum)
		var w := sin(age * 9.0 * maxf(1.0, vit)) * float(mode == "rode" and vit > 0.1)
		peau.os["piedG"].rotation = Vector3(-0.8 * w, 0, 0)
		peau.os["piedD"].rotation = Vector3(0.8 * w, 0, 0)
		peau.os["pique"].rotation = Vector3(0.05 * sin(age * 5.0), 0, 0.08 * sin(age * 3.7))
		if global_position.y < monde.fond or monde.eau_a(global_position) > global_position.y + 0.4: eclate(false); return
		# la rencontre
		if plat.length() < 0.95 and d.y < 1.5 and d.y > -1.2 and h.etat not in [Heros.E.FIGE, Heros.E.CORNICHE, Heros.E.OMBRE]:
			if toupie():
				if h.vy < -0.5 and d.y > 0.35 and h.etat in [Heros.E.AIR, Heros.E.PILON]:
					var pilon := h.etat == Heros.E.PILON
					h.etat = Heros.E.AIR
					h.rebondir(20.5 if h._tenu("saut") or pilon else 16.5, "punaise")
					Jeu.son("boing", 1.25)
					_tasse = 0.6
					if pilon: eclate(true)
			elif _r < 0.2 and h.blesser(global_position): pass                              # (dessus comme de côté : ça pique)
	func frappe(genre: String, h) -> void:
		if toupie() and t > 0.35: eclate(true); return
		if toupie(): return
		var d: Vector3 = global_position - h.global_position
		d.y = 0
		vy = 3.0
		_retourne(d.normalized() * (3.4 if genre != "pilon" else 0.0))
	func _retourne(e: Vector3) -> void:
		_va("toupie")
		elan = e
		Jeu.son("toupie")
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("ffe08a"), 10, 4.0, 0.08)
		if not Jeu.fait("vu_punaise"):
			Jeu.faire("vu_punaise")
			Jeu.message.emit("Retournée, la punaise fait la toupie : saute dessus, elle te renvoie très haut !", 4.0)
	func eclate(gagne: bool) -> void:
		if is_queued_for_deletion(): return
		remove_from_group("frappable")
		Jeu.son("splotch", randf_range(1.1, 1.25))
		for q in [["ea4a5a", 16], ["dfe6f2", 8]]: Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color(q[0]), q[1], 6.0, 0.13)
		if gagne: Objets.jeter_gouttes(monde, global_position + Vector3.UP * 0.7, 3)
		queue_free()
