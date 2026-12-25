class_name ObjetsW
# La Mine et ses voies (docs/nouvelle_mine.md) : le wagonnet posé sur ses rails, les aiguillages, les barrages, les cloches qui l'appellent, le rond de ciel en haut du puits.
# Le tracé vient de outils/reseau_mine.py (infos["voies"]) ; ce que fait le wagonnet est dans wagonnet.gd.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"wagonnet": return Depart.new(monde, o)
		"barrage": return Barrage.new(monde, o)
		"aiguillage": return Aiguillage.new(monde, o)
		"cloche_voie": return Cloche.new(monde, o)
		"ciel_puits": return Ciel.new(o)
	return null

static func reseau(monde) -> Wagonnet.Reseau:
	if not monde.lieu.has_meta("reseau"): monde.lieu.set_meta("reseau", Wagonnet.Reseau.new(monde.infos.get("voies", [])))
	return monde.lieu.get_meta("reseau")
static func wagon(monde) -> Wagonnet:
	return monde.lieu.get_meta("wagon") if monde.lieu.has_meta("wagon") and is_instance_valid(monde.lieu.get_meta("wagon")) else null

# ce barrage-là est-il déjà ouvert, pour tout le monde ?
static func ouvert(monde, r: Wagonnet.Reseau, b: Array) -> bool:
	match b[1]:
		"papier": return Jeu.a("barrages", monde.nom, int(b[2])) or Jeu.fait("papier_%s_%d" % [monde.nom, int(b[2])])      # (brûlé pour toujours ; ou dans une partie d'avant)
		"feuille": return r.ouverts.has(int(b[2]))                                     # (il repousse derrière nous)
		"forge": return Jeu.pigment("rouge")
	return false

# ---------------------------------------------------------------- là où le wagonnet attend
class Depart extends Node3D:
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _ready() -> void:
		var w := Wagonnet.new(monde, ObjetsW.reseau(monde), o["voie"], float(o["s"]))
		w.top_level = true
		monde.lieu.set_meta("wagon", w)
		add_child(w)

# ---------------------------------------------------------------- un barrage en travers de la voie
class Barrage extends StaticBody3D:
	static var dit := {}
	var monde
	var o: Dictionary
	var id := 0
	var quoi := ""
	var l := 6.6
	var h := 5.8
	var mat: ShaderMaterial
	var toile: Node3D
	var bras: Node3D
	var feu: ShaderMaterial
	var _k := 0.0                          # à quel point il a brûlé
	var _t := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w; o = d
		id = int(d["id"]); quoi = d["quoi"]; l = float(d["l"]); h = float(d["h"])
	func _ready() -> void:
		collision_mask = 0
		if quoi == "grille": _grille(); return
		add_to_group("barrages")
		collision_layer = 1
		if quoi == "forge": _barriere(); return
		add_to_group("frappable")
		_boite(Vector3(l, h, 0.4), Vector3(0, h / 2, 0))
		set_meta("matiere", "papier")
		toile = Formes.noeud(self)
		mat = ShaderMaterial.new(); mat.shader = preload("res://shaders/papier.gdshader")
		mat.set_shader_parameter("taille", Vector2(l, h)); mat.set_shader_parameter("rond", false)
		var q := QuadMesh.new(); q.size = Vector2(l, h); q.subdivide_width = int(l * 2); q.subdivide_depth = int(h * 2)
		Formes.pose(toile, q, mat, Vector3(0, h / 2, 0))
		if quoi == "papier":                                                             # des planches clouées par-dessus : à pied, on ne passe pas
			var bois := Formes.matiere(Color("9a6b42"))
			for x in [[1.3, 0.14], [2.9, -0.10], [4.3, 0.07]]:
				for s in [-1, 1]: Formes.pose(toile, Formes.boite(Vector3(l * 0.96, 0.30, 0.07)), bois, Vector3(0, x[0], s * 0.16), Vector3.ONE, Vector3(0, 0, x[1] * s))
		_regle(true)
	func _boite(t: Vector3, p: Vector3) -> void:
		var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = t; c.shape = b; c.position = p; add_child(c)
	func b() -> Array: return [0.0, quoi, id]
	func _regle(_vite := false) -> void:
		var x := ObjetsW.ouvert(monde, ObjetsW.reseau(monde), b())
		toile.visible = not x
		collision_layer = 0 if x else 1
		_k = 1.3 if x else 0.0
		mat.set_shader_parameter("brule", _k)
	func brule() -> void:
		if quoi == "forge" or collision_layer == 0: return
		collision_layer = 0
		Jeu.son("papier")
		Jeu.son("feu", 1.1, 0.8)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 1.6, Color("ffb45a"), 30, 7.0, 0.12, 0.8, true)
		mat.set_shader_parameter("point", Vector2(0.5, 0.75))
		var t := create_tween()
		t.tween_method(func(k): mat.set_shader_parameter("brule", k), 0.0, 1.3, 0.55)
		t.tween_callback(func(): toile.visible = false)
		_t = 0.0
	func frappe(_genre: String, q) -> void:                                                 # à pied : un gros carton, et des planches
		if collision_layer == 0 or quoi == "forge": return
		Jeu.son("papier", 1.3, 0.5)
		if q.couleur == "rouge" and quoi == "feuille": ObjetsW.reseau(monde).ouverts[id] = true; brule(); return
		if not dit.has(id): dit[id] = 1; Jeu.message.emit("Trop épais pour un pinceau. Il faudrait quelque chose de lourd, de rouge, et de lancé !", 3.4)
	func coeur() -> Vector3: return global_position + Vector3.UP * 1.2
	# une barrière de chemin de fer : elle se lève quand le feu brûle
	func _barriere() -> void:
		var fer := Formes.matiere(Color("5a6a86")); var blanc := Formes.matiere(Color("f6ead0")); var rouge := Formes.matiere(Color("d8432f"))
		Formes.pose(self, Formes.cylindre(0.10, 0.16, 1.5, 12), fer, Vector3(-1.9, 0.75, 0))
		feu = Formes.matiere(Color("ff5a3a"), 1.2)
		Formes.pose(self, Formes.boule(0.17, 14), feu, Vector3(-1.9, 1.66, 0))
		bras = Formes.noeud(self, Vector3(-1.9, 1.15, 0.14))
		for i in 7: Formes.pose(bras, Formes.cylindre(0.075, 0.075, 0.58, 10), rouge if i % 2 else blanc, Vector3(0.12 + 0.56 * i, 0, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		Formes.pose(bras, Formes.boite(Vector3(0.5, 0.34, 0.24)), fer, Vector3(-0.45, 0, 0))
		_boite(Vector3(4.0, 0.22, 0.3), Vector3(0.05, 1.15, 0.14))
		_boite(Vector3(0.4, 1.7, 0.4), Vector3(-1.9, 0.85, 0))
		if Jeu.pigment("rouge"): _leve(true)
	func _leve(vite := false) -> void:
		collision_layer = 0
		feu.set_shader_parameter("teinte", Color("8fe88f"))
		if vite: bras.rotation.z = 1.25; return
		create_tween().tween_property(bras, "rotation:z", 1.25, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Jeu.son("grince", 0.8, 0.7)
	# des barreaux : à pied comme en wagonnet, il faut n'être plus qu'une ombre
	func _grille() -> void:
		collision_layer = 0
		add_child(ObjetsV.Grille.new(monde, {"genre": "grille", "l": l, "h": h}))
	func _physics_process(dt: float) -> void:
		if quoi == "forge":
			if collision_layer != 0 and Jeu.pigment("rouge"): _leve()
			return
		if quoi != "feuille" or collision_layer != 0: return
		_t += dt                                                                         # il repousse, quand on est loin
		if _t < 12.0 or monde.heros.global_position.distance_to(global_position) < 30.0: return
		ObjetsW.reseau(monde).ouverts.erase(id)
		_regle()

# ---------------------------------------------------------------- un aiguillage : une lampe par voie, de sa couleur. Celle qui brille est celle que le wagonnet va prendre
class Aiguillage extends Node3D:
	const LOIN := 7.0
	var monde
	var noeud := ""
	var choix: Array = []                  # [[voie, bout], matière de la lampe, matière des pastilles, halo]
	var _pris = null
	func _init(w, d: Dictionary) -> void: monde = w; noeud = d["noeud"]
	func _ready() -> void:
		add_to_group("aiguillages")
		var r := ObjetsW.reseau(monde)
		var vus := []
		for e in r.noeuds[noeud]:
			var o: Array = r.devant(e[0], e[1])
			if o.size() < 2: continue
			for q in o: if not vus.any(func(x): return x[0] == q[0] and x[1] == q[1]): vus.append(q)
		var ou := func(q: Array, d: float) -> Vector3: return q[0].ou(d if q[1] == 0 else q[0].long - d)
		var milieu := Vector3.ZERO
		for q in vus: milieu += ou.call(q, LOIN) / vus.size()
		for q in vus:
			var p: Vector3 = ou.call(q, LOIN)
			var tg: Vector3 = (ou.call(q, LOIN + 0.6) - ou.call(q, LOIN - 0.6)).normalized()
			var cote := Vector3(tg.z, 0, -tg.x).normalized()
			if cote.dot(p - milieu) < 0.0: cote = -cote
			_poteau(q, p + cote * 1.95, -tg, cote)
	func _poteau(q: Array, p: Vector3, vers: Vector3, cote: Vector3) -> void:
		var c: Color = Color("f6ead0") if q[0].couleur == "" else Histoire.TEINTES[q[0].couleur]
		var n := Node3D.new(); n.top_level = true
		add_child(n)
		n.global_position = p; n.rotation.y = atan2(vers.x, vers.z)
		var bois := Formes.matiere(Color("7a5232")); var fer := Formes.matiere(Color("4d5a78"))
		Formes.pose(n, Formes.boite(Vector3(1.5, 0.16, 0.22)), bois, n.to_local(p - cote * 0.6 - Vector3.UP * 0.02), Vector3.ONE)
		Formes.pose(n, Formes.cylindre(0.07, 0.09, 2.5, 10), bois, Vector3(0, 1.25, 0))
		Formes.pose(n, Formes.boule(0.10, 12), fer, Vector3(0, 2.54, 0))
		Formes.pose(n, Formes.cylindre(0.34, 0.34, 0.14, 26), fer, Vector3(0, 2.05, 0.10), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(n, Formes.tour([Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.40, 0.05), Vector2(0.34, 0.09), Vector2(0.0, 0.10)], 24), fer, Vector3(0, 2.34, 0.20))      # (sa petite casquette)
		var lampe := Formes.matiere(c, 0.2)
		Formes.pose(n, Formes.boule(0.25, 18), lampe, Vector3(0, 2.05, 0.15), Vector3(1, 1, 0.55))
		var halo := MeshInstance3D.new()
		var m := QuadMesh.new(); m.size = Vector2.ONE * 2.2; halo.mesh = m
		var hm := ShaderMaterial.new(); hm.shader = preload("res://shaders/halo.gdshader"); hm.set_shader_parameter("flaque", false); hm.set_shader_parameter("teinte", c)
		halo.material_override = hm; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(halo); halo.position = Vector3(0, 2.05, 0.35)
		# et des pastilles entre les rails, qui s'allument avec
		var past := Formes.matiere(c, 0.1, false)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Formes.cylindre(0.13, 0.13, 0.05, 14)
		var pts := []
		for i in 9:
			var d := 3.0 + 1.6 * i
			if d > q[0].long * 0.5: break
			pts.append(q[0].ou(d if q[1] == 0 else q[0].long - d) + Vector3.UP * 0.13)
		mm.instance_count = pts.size()
		for i in pts.size(): mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = past; mi.top_level = true; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		choix.append([q, lampe, past, halo])
		_montre(choix[-1], false)
	func _montre(x: Array, vif: bool) -> void:
		x[1].set_shader_parameter("lueur", 1.9 if vif else 0.12)
		x[2].set_shader_parameter("lueur", 1.4 if vif else 0.0)
		x[3].visible = vif
	func _physics_process(_dt: float) -> void:
		if (Engine.get_physics_frames() + int(position.x)) % 5: return
		var w := ObjetsW.wagon(monde)
		if w == null or w.global_position.distance_to(global_position) > 60.0: return
		regle(w)
	func regle(w: Wagonnet) -> void:
		var pris = null
		var sg := w.v if absf(w.v) > 0.3 else w.regard
		var b := 1 if sg > 0.0 else 0
		var o: Array = []
		if w.voie.bouts[b] == noeud: o = w.reseau.suite(w.voie, b, w.couleur)
		if not o.is_empty(): pris = o
		else:
			for x in choix: if x[0][0].couleur == w.couleur and w.couleur != "": pris = x[0]
		for x in choix: _montre(x, pris != null and x[0][0] == pris[0] and x[0][1] == pris[1])
		if pris != null and _pris != null and pris[0] != _pris[0] and w.pilote: Jeu.son("tic", 0.7, 0.8)
		_pris = pris

# ---------------------------------------------------------------- une cloche : on tire dessus, et le wagonnet arrive
class Cloche extends StaticBody3D:
	var monde
	var o: Dictionary
	var cloche: Node3D
	var _branle := 0.0
	var age := 0.0
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func _ready() -> void:
		add_to_group("frappable"); add_to_group("cloches_voie")
		collision_layer = 1; collision_mask = 0
		set_meta("matiere", "metal")
		var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.16; s.height = 2.2; c.shape = s; c.position.y = 1.1; add_child(c)
		var bois := Formes.matiere(Color("7a5232")); var fer := Formes.matiere(Color("4d5a78"))
		Formes.pose(self, Formes.cylindre(0.08, 0.12, 2.3, 12), bois, Vector3(0, 1.15, 0))
		Formes.pose(self, Formes.boule(0.12, 12), bois, Vector3(0, 2.32, 0))
		Formes.pose(self, Formes.cylindre(0.045, 0.045, 0.62, 10), fer, Vector3(0, 2.05, 0.28), Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(self, Formes.boite(Vector3(0.56, 0.34, 0.06)), Formes.matiere(Color("f6ead0")), Vector3(0, 1.45, 0.12))         # (un petit wagon peint)
		Formes.pose(self, Formes.boite(Vector3(0.28, 0.12, 0.03)), fer, Vector3(0, 1.48, 0.16))
		for x in [-0.08, 0.08]: Formes.pose(self, Formes.cylindre(0.045, 0.045, 0.03, 10), fer, Vector3(x, 1.38, 0.16), Vector3.ONE, Vector3(PI / 2, 0, 0))
		cloche = Formes.noeud(self, Vector3(0, 2.02, 0.52))
		var or_ := Formes.matiere(Color("f0b84a"))
		Formes.pose(cloche, Formes.tour([Vector2(0.0, 0.0), Vector2(0.10, -0.02), Vector2(0.15, -0.14), Vector2(0.18, -0.28), Vector2(0.26, -0.36), Vector2(0.20, -0.37), Vector2(0.0, -0.30)], 20), or_)
		Formes.pose(cloche, Formes.boule(0.06, 10), or_, Vector3(0, -0.40, 0))
		Formes.pose(cloche, Formes.cylindre(0.018, 0.018, 0.62, 8), Formes.matiere(Color("c65a48")), Vector3(0, -0.72, 0))
		Formes.pose(cloche, Formes.boule(0.07, 10), Formes.matiere(Color("c65a48")), Vector3(0, -1.04, 0))
	func _physics_process(dt: float) -> void:
		age += dt
		_branle = maxf(0.0, _branle - dt * 0.55)
		cloche.rotation.x = 0.55 * _branle * sin(age * 11.0)
		var h: Heros = monde.heros
		if not h.controle or monde.occupe or h.etat != Heros.E.SOL or h.global_position.distance_to(global_position) > 1.9: return
		monde.ui.invite(self, "sonner")
		if Input.is_action_just_pressed("parler"): sonne()
	func frappe(_genre: String, _h) -> void: sonne()
	func coeur() -> Vector3: return global_position + Vector3.UP * 1.4
	func sonne() -> void:
		if _branle > 0.6: return
		_branle = 1.0; age = 0.0
		Jeu.son("carillon", 1.25, 0.8)
		var w := ObjetsW.wagon(monde)
		if w == null or w.pilote: return
		if w.voie.id == o["voie"] and absf(w.s - float(o["s"])) < 5.0: w.vient(float(o["s"])); return
		w.appelle(o["voie"], float(o["s"]), float(o.get("de", o["s"])))

# ---------------------------------------------------------------- en haut du puits : un rond de ciel, et le jour qui en tombe
class Ciel extends Node3D:
	var r := 15.0
	var nuages: Node3D
	func _init(o: Dictionary) -> void: r = float(o["r"])
	func _ready() -> void:
		var bleu := Formes.matiere(Color("a8dcf6"), 1.0, false)
		var blanc := Formes.matiere(Color("ffffff"), 1.0, false)
		Formes.pose(self, Formes.cylindre(r, r, 0.1, 48), bleu, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nuages = Formes.noeud(self, Vector3(0, -0.4, 0))
		for k in 7:
			var a := k * 2.4; var d := r * (0.25 + 0.09 * k)
			for j in 3: Formes.pose(nuages, Formes.cylindre(1.0, 1.0, 0.08, 22), blanc, Vector3(cos(a) * d + (j - 1) * 1.5, 0.01 * j, sin(a) * d + 0.35 * (j % 2)), Vector3(1.5 - 0.35 * absf(j - 1), 1, 1.0 - 0.25 * absf(j - 1))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/jour_puits.gdshader")
		var c := Formes.pose(self, Formes.cylindre(r * 0.55, r * 0.75, 42.0, 32), m, Vector3(0, -21.5, 0)); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for y in [-6.0, -20.0, -33.0]:
			var l := OmniLight3D.new(); l.light_color = Color("cfeaff"); l.omni_range = 24.0; l.light_energy = 2.6; l.shadow_enabled = false; l.position.y = y
			l.distance_fade_enabled = true; l.distance_fade_begin = 70.0; l.distance_fade_length = 20.0
			add_child(l)
	func _process(dt: float) -> void: nuages.rotation.y += 0.012 * dt
