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
		"ardoise_mine": return Grenat.Ardoise.new(monde)
		"fissure": return Fissure.new(monde, o)
		"lanternes_voie": return Lanternes.new(monde, o)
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
		Formes.pose(self, Formes.boite(Vector3(0.70, 0.48, 0.06)), Formes.matiere(Color("f6ead0")), Vector3(0, 1.45, 0.12))         # (un petit wagon peint)
		var cuve := Formes.matiere(Color("c65a48"))
		for k in 4: Formes.pose(self, Formes.boite(Vector3(0.30 + 0.05 * k, 0.06, 0.03)), cuve, Vector3(0, 1.42 + 0.05 * k, 0.16))
		Formes.pose(self, Formes.boite(Vector3(0.52, 0.035, 0.035)), fer, Vector3(0, 1.605, 0.16))
		for x in [-0.12, 0.12]: Formes.pose(self, Formes.cylindre(0.068, 0.068, 0.035, 16), fer, Vector3(x, 1.345, 0.17), Vector3.ONE, Vector3(PI / 2, 0, 0))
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

# ================================================================ deux épreuves, jamais obligatoires (docs/nouvelle_mine.md)
static func reussie(monde, etape: String, ou_: Vector3) -> void:
	Jeu.faire(etape); Jeu.sauver()
	Jeu.son("vermillon", 1.1); Jeu.son("miroir", 1.2, 0.7)
	Formes.particules(monde.lieu, ou_ + Vector3.UP, Color("fff0b8"), 30, 6.0, 0.12)
	for x in monde.get_tree().get_nodes_in_group("perles_ici"): if x.apres == etape: x.montre(true)

# --- la fissure qui boit : la terre sèche avale la peinture par les bords. Un trait fin a disparu avant qu'on arrive au bout ; un trait large tient jusqu'au cristal.
class Fissure extends Node3D:
	const PAS := 0.5                       # (on suit la fissure morceau par morceau)
	const SOIF := 0.46                     # (m/s) ce qu'elle mange, de chaque côté : le trait du début (0,57) n'arrive pas au bout, celui d'après le rouge (0,72) tout juste
	const BORD := 0.10                     # sous cette demi-largeur, il ne reste rien
	var monde
	var long := 11.0
	var large := 1.7
	var bouts: Array = []                  # par morceau : [couleur, demi-largeur qui reste, vers où (à gauche ou à droite de l'axe)]
	var cristal: ShaderMaterial
	var feu: OmniLight3D
	var _dit := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w; long = float(o.get("long", 11.0))
	func fini() -> bool: return Jeu.fait("fissure_mine")
	func _ready() -> void:
		var n := int(long / PAS)
		for i in n: bouts.append(["", 0.0, 0.0])
		# la terre sèche : une longue flaque sombre et craquelée, un peu en creux
		var g := RandomNumberGenerator.new(); g.seed = 5
		var terre := Formes.matiere(Color("4a4266"), 0.0, false); var fente := Formes.matiere(Color("2c2744"), 0.0, false)
		var bords: PackedVector2Array = []
		for k in 40:
			var a := TAU * k / 40.0
			bords.append(Vector2(sin(a) * large * (1.0 + 0.10 * sin(a * 5.0 + 1.0)), (cos(a) * 0.5 + 0.5) * (long + 1.6) - 0.8))
		Formes.pose(self, _dalle(bords, 0.0), terre, Vector3(0, 0.018, 0))
		for k in 26:                              # les craquelures
			var p := Vector3(g.randf_range(-1.0, 1.0) * large * 0.62, 0.026, g.randf_range(0.2, long - 0.2))
			Formes.pose(self, Formes.boite(Vector3(0.05 + 0.03 * g.randf(), 0.012, g.randf_range(0.5, 1.3))), fente, p, Vector3.ONE, Vector3(0, g.randf_range(-0.9, 0.9), 0))
		Formes.pose(self, Formes.boite(Vector3(0.13, 0.014, long)), fente, Vector3(0, 0.030, long / 2))
		# le cristal assoiffé, tout au bout
		cristal = Formes.matiere(Color("6e7490")); cristal.set_shader_parameter("brillant", 1.0)
		for k in 5:
			var a := TAU * k / 5.0
			var h := [2.3, 1.5, 1.2, 1.6, 1.1][k] as float
			Formes.pose(self, Formes.cylindre(0.05, 0.26, h, 6), cristal, Vector3(sin(a) * 0.30 * (1 if k else 0), h * 0.46, long + 1.1 + cos(a) * 0.30 * (1 if k else 0)), Vector3.ONE, Vector3(cos(a), 0, -sin(a)) * (0.34 if k else 0.0))
		var corps := StaticBody3D.new(); var c := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.62; cy.height = 2.2; c.shape = cy
		corps.position = Vector3(0, 1.0, long + 1.1); corps.collision_layer = 1; corps.set_meta("matiere", "verre"); corps.add_child(c); add_child(corps)
		feu = OmniLight3D.new(); feu.position = Vector3(0, 1.8, long + 0.6); feu.omni_range = 11.0; feu.light_energy = 0.0; feu.light_color = Color("9fe8ff"); add_child(feu)
		if fini(): _allume()
	func _dalle(b: PackedVector2Array, y: float) -> ArrayMesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var t := Geometry2D.triangulate_polygon(b)
		for i in range(0, t.size(), 3):
			var o := [b[t[i]], b[t[i + 1]], b[t[i + 2]]]
			if (o[1] - o[0]).cross(o[2] - o[0]) < 0.0: o.reverse()
			for q in o: st.set_normal(Vector3.UP); st.add_vertex(Vector3(q.x, y, q.y))
		return st.commit()
	func _allume() -> void:
		cristal.set_shader_parameter("lueur", 0.9); cristal.set_shader_parameter("teinte", Color("9fe8ff")); cristal.set_shader_parameter("vivant", 1.0)
		create_tween().tween_property(feu, "light_energy", 5.0, 0.05 if Jeu.vite else 1.0)
	func _physics_process(dt: float) -> void:
		_dit = maxf(0.0, _dit - dt)
		var h: Heros = monde.heros
		var q := to_local(h.global_position)
		if q.length() > 40.0: return
		var peint: bool = h.peint and h.couleur not in ["", "eau", "ocre"] and absf(q.y) < 1.2 and absf(q.x) < large + 0.6 and q.z > -0.8 and q.z < long + 0.8
		if peint:
			var r := 0.95 * Pinceaux.large()
			for i in bouts.size():
				var z := (i + 0.5) * PAS
				var d := absf(z - q.z)
				if d >= r: continue
				var w := sqrt(r * r - d * d)
				if h.couleur != bouts[i][0] or w > bouts[i][1]: bouts[i] = [h.couleur, w, q.x]
		# la terre boit : le trait maigrit par les deux bords
		var bu := false
		for i in bouts.size():
			if bouts[i][1] <= 0.0: continue
			bouts[i][1] -= SOIF * dt * (0.0 if fini() else 1.0 / Jeu.large())
			var p := to_global(Vector3(bouts[i][2], 0, (i + 0.5) * PAS))
			if bouts[i][1] < BORD:
				bouts[i] = ["", 0.0, 0.0]; bu = true
				monde.trace.effacer(p, 1.7 * PAS)
				if randf() < 0.5: Formes.particules(monde.lieu, p + Vector3.UP * 0.1, Color("cdbfe6"), 3, 1.4, 0.05, 0.5)
		if bu and _dit <= 0.0:
			_dit = 9.0; Jeu.son("goutte", 0.6, 0.6)
			if not fini(): Jeu.message.emit("La terre boit la peinture par les bords. Un trait plus large tiendrait plus longtemps." + ("     Molette, en peignant : la largeur" if not Jeu.manette else "     Croix, en peignant : la largeur"), 4.5)
		if not fini() and bouts.size() and not bouts.any(func(x): return x[0] == "" or x[0] != bouts[0][0]):
			ObjetsW.reussie(monde, "fissure_mine", to_global(Vector3(0, 0.4, long + 1.1)))
			_allume()

# --- les lanternes éteintes, droit devant dans les virages de la montée : une étincelle au bon moment, et la suivante avant que la première s'éteigne
class Lanternes extends Node3D:
	const TIENT := 15.0
	var monde
	var o: Dictionary
	var feux: Array = []                   # [matière, lumière, le temps qui lui reste, sa place]
	func _init(w, d: Dictionary) -> void: monde = w; o = d
	func fini() -> bool: return Jeu.fait("lanternes_mine")
	func _ready() -> void:
		top_level = true; global_transform = Transform3D.IDENTITY
		var fer := Formes.matiere(Color("4d4560"))
		var maillon := TorusMesh.new(); maillon.inner_radius = 0.075; maillon.outer_radius = 0.125; maillon.rings = 12; maillon.ring_segments = 6
		for p in o["ou"]:
			var n := Cible.new(self, feux.size())
			add_child(n); n.position = Vector3(p[0], p[1], p[2])
			for k in int(float(p[3]) / 0.34): Formes.pose(n, maillon, fer, Vector3(0, 0.86 + 0.17 + 0.34 * k, 0), Vector3.ONE, Vector3(PI / 2, PI / 2 * (k % 2), 0))
			Formes.pose(n, Formes.tour([Vector2(0.0, 0.82), Vector2(0.12, 0.78), Vector2(0.50, 0.50), Vector2(0.52, 0.44), Vector2(0.0, 0.44)]), fer)
			Formes.pose(n, Formes.tour([Vector2(0.0, -0.62), Vector2(0.30, -0.60), Vector2(0.44, -0.46), Vector2(0.44, -0.40), Vector2(0.0, -0.40)]), fer)
			var m := Formes.matiere(Color("8a86a0")); m.set_shader_parameter("brillant", 1.0)
			Formes.pose(n, Formes.boule(0.46, 18), m, Vector3(0, 0.02, 0))
			var l := OmniLight3D.new(); l.light_color = Color("ffb45a"); l.omni_range = 13.0; l.light_energy = 0.0; n.add_child(l)
			feux.append([m, l, 0.0, n])
			if fini(): _regle(feux.size() - 1, 1.0)
	func _regle(i: int, k: float) -> void:
		var f: Array = feux[i]
		f[0].set_shader_parameter("teinte", Color("8a86a0").lerp(Color("ffb648"), k)); f[0].set_shader_parameter("vivant", 1.0 if k > 0.01 else 0.0); f[0].set_shader_parameter("lueur", 1.4 * k)
		f[1].light_energy = 5.0 * k
	func allume(i: int) -> void:
		if fini(): return
		if feux[i][2] <= 0.0: Jeu.son("feu", 1.2, 0.7); Jeu.son("carillon", 0.9 + 0.12 * feux.filter(func(f): return f[2] > 0.0).size(), 0.6)
		feux[i][2] = TIENT * Jeu.large()
		_regle(i, 1.0)
		if feux.all(func(f): return f[2] > 0.0):
			ObjetsW.reussie(monde, "lanternes_mine", feux[i][3].global_position)
			Jeu.message.emit("Toutes les lanternes de la montée ! Elles ne s'éteindront plus.", 3.5)
		elif not Jeu.fait("vu_lanternes_mine"): Jeu.faire("vu_lanternes_mine"); Jeu.message.emit("Une lanterne ! Il y en a %d, tout le long de la montée. Elle ne brûlera pas longtemps toute seule..." % feux.size(), 4.5)
	func _process(dt: float) -> void:
		if fini(): return
		for i in feux.size():
			if feux[i][2] <= 0.0: continue
			feux[i][2] -= dt
			_regle(i, 0.0 if feux[i][2] <= 0.0 else clampf(feux[i][2] / 4.0, 0.25, 1.0) * (1.0 if feux[i][2] > 3.0 else 0.75 + 0.25 * sin(feux[i][2] * 22.0)))
class Cible extends Node3D:                # ce que touche l'étincelle (scripts/objets_couleurs.gd)
	var couleur := "orange"
	var au_sol := false
	var chez: Lanternes
	var i := 0
	func _init(c: Lanternes, k: int) -> void: chez = c; i = k
	func _ready() -> void: add_to_group("peignables")
	func devant(_h) -> bool: return false
	func touche(p: Vector3) -> bool: return p.distance_to(global_position) < 1.75
	func peint_en(_k: String, _b := Vector3.ZERO) -> void: chez.allume(i)
