class_name ObjetsL
# Le Livre animé (chapitre 5) : des pages debout qui basculent, des décors en papier qui se dressent, des languettes à tirer, un coloriage,
# des cocottes, et une enseigne sous le blanc. Le décor vient de outils/livre.py ; les clés « page », « pop », « dresse » y sont expliquées.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"pages": x = Pages.new()
		"languette": x = Languette.new()
		"tirette": x = Tirette.new()
		"case": return Case.new(monde, o)
		"cocotte":
			if Jeu.fait("cocotte_livre_%d" % int(o["id"])): return null
			x = Cocotte.new()
		"encre": x = Encre.new()
		"enseigne": x = Enseigne.new()
		"lutrin": x = Lutrin.new()
		"souffle":
			x = Reveils.Geyser.new()
			o["haut"] = o["h"]
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

static func bref(s: float) -> float: return 0.04 if Jeu.vite else s

# ---------------------------------------------------------------- les pages : fermées, elles attendent debout ; ouvertes, leur décor se dresse
class Pages extends Node3D:
	const TITRES := ["", "Il était une fois une forêt", "Derrière la forêt, la mer", "Une ville au crayon", "La roue des saisons", "Le dragon à l'écharpe", "La ville sans nom"]
	var monde
	var o: Dictionary
	var mur: StaticBody3D
	var occupe := false
	func _ready() -> void:
		add_to_group("livre_pages")
		for p in monde.plis: regle(p, 1.0 if ouvert(p) else 0.0)
		_attente(true)
	static func faite(k: int) -> bool: return Jeu.fait("page_livre_%d" % k)
	func prochaine() -> int:
		for k in range(1, 7): if not faite(k): return k
		return 7
	func ouvert(p: Dictionary) -> bool: return faite(int(p["d"]["page"])) and (not p["d"].has("pop") or Jeu.fait(p["d"]["pop"]))
	# k = 0 : replié ; k = 1 : en place
	func regle(p: Dictionary, k: float) -> void:
		var d: Dictionary = p["d"]
		var a := deg_to_rad(float(d["cap"]))
		var av := Vector3(sin(a), 0, cos(a))
		var n: Node3D = p["pli"]
		if d.has("panneau"):
			n.basis = Basis(av.cross(Vector3.UP).normalized(), (1.0 - k) * PI / 2)
			n.visible = k > 0.0 or int(d["page"]) == prochaine()
		else:                                          # comme dans un vrai livre animé : les montants penchent, le reste glisse à plat
			var q := (1.0 - k) * deg_to_rad(89.0)
			n.basis = Basis(Vector3.RIGHT, Vector3.UP * cos(q) + av * sin(q), Vector3.BACK)
			n.visible = k > 0.0
		if p["corps"]: p["corps"].collision_layer = 1 if k == 1.0 and ouvert(p) else 0
	func _feuille(k: int) -> Dictionary:
		for p in monde.plis: if p["d"].has("panneau") and int(p["d"]["page"]) == k: return p
		return {}
	# la page suivante, debout au bout du chemin : on ne passe pas
	func _attente(vite: bool) -> void:
		if mur: mur.queue_free(); mur = null
		var k := prochaine()
		if k > 6: return
		var f := _feuille(k)
		var g: Dictionary = o["pages"][k - 1]
		var b := BoxShape3D.new()
		var a := deg_to_rad(float(g["cap"]))
		b.size = Vector3(float(g["lar"]) * 2.0, 34.0, 0.5)
		mur = monde._solide(b, Vector3(g["pos"][0], 16.6, g["pos"][2]) + Vector3(sin(a), 0, cos(a)) * 0.25)
		mur.rotation.y = a
		if vite: regle(f, 0.0); return
		# elle sort de l'encre, ruisselante
		Jeu.son("plouf", 0.5, 0.7)
		var c := Vector3(g["pos"][0], -5.8, g["pos"][2])
		for i in 5: Formes.particules(monde.lieu, c + Vector3(cos(a), 0, -sin(a)) * (i - 2) * 5.0, Color("4a4a78"), 16, 11.0, 0.2, 0.9)
		create_tween().tween_method(func(q: float): regle(f, q), 2.0, 0.0, ObjetsL.bref(1.7)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	func _v(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])
	func ouvre(k: int) -> void:
		if occupe or faite(k) or k != prochaine(): return
		occupe = true
		var his = monde.histoire
		his._debut()
		var v: Array = monde.infos["vues"]["p%d" % k]
		var a := _v(v[0]); var b := _v(v[1])
		var g: Dictionary = o["pages"][k - 1]
		var pli := _v(g["pos"])
		var c := deg_to_rad(float(g["cap"]))
		var av := Vector3(sin(c), 0, cos(c))
		his.vol(his.vue(a - av * 5.0 + Vector3.UP * 2.0, b.lerp(pli, 0.6) + Vector3.UP * 7.0), his.vue(a, b), 2.6)
		await his.attend(0.5)
		var f := _feuille(k)
		Jeu.son("grande_page")
		var tw := create_tween()
		tw.tween_method(func(q: float): regle(f, minf(q, 0.999)), 0.0, 1.0, ObjetsL.bref(1.5)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		if mur: mur.queue_free(); mur = null
		Jeu.faire("page_livre_%d" % k)
		regle(f, 1.0)
		Jeu.son("pilon", 0.55)
		monde.cam.secoue(0.5)
		var r := Vector3(-av.z, 0, av.x)
		for i in 6: Formes.particules(monde.lieu, pli + av * (3.0 + 5.4 * i) + r * float(g["lar"]) * (1.0 if i % 2 else -1.0), Color("efe2c4"), 14, 7.0, 0.16, 0.8)
		var dernier := 0.0
		for p in monde.plis:
			if int(p["d"]["page"]) != k or p["d"].has("panneau") or p["d"].has("pop") and not Jeu.fait(p["d"]["pop"]): continue
			dernier = maxf(dernier, float(p["d"]["delai"]))
			dresse(p, float(p["d"]["delai"]))
		await his.attend(dernier + 0.9)
		pose_objets("page_livre_%d" % k)
		_attente(false)
		await his.page_lue(k)
		his._fin()
		monde.cam.derriere()
		Jeu.message.emit(TITRES[k], 3.0)
		occupe = false
	func dresse(p: Dictionary, retard := 0.0) -> void:
		var tw := create_tween()
		if retard > 0.0: tw.tween_interval(ObjetsL.bref(retard))
		tw.tween_callback(func(): Jeu.son("depliage", randf_range(0.85, 1.25), 0.7))
		tw.tween_method(func(q: float): regle(p, minf(q, 0.999) if q < 1.0 else 0.999 + (q - 1.0)), 0.02, 1.0, ObjetsL.bref(0.62)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): regle(p, 1.0))
	func pose_objets(cle: String) -> void:
		var neuf := false
		for x in monde.infos["objets"]:
			if not x.has("si") or x["genre"] == "pages": continue
			if cle in x["si"].split("&") and monde.vrai(x["si"]):
				var n: Node3D = monde._poser(x)
				if n and x["genre"] == "goutte": neuf = true
		if neuf: monde.colorer_gouttes()
	# un dessin colorié : il se lève de la page
	func leve(cle: String) -> void:
		for p in monde.plis: if p["d"].get("pop", "") == cle: dresse(p)
		await get_tree().create_timer(ObjetsL.bref(0.7)).timeout
		pose_objets(cle)

# ---------------------------------------------------------------- la languette dorée, au bout de la page : un coup, et la suivante bascule
class Languette extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.9
	var m: Node3D
	var age := randf() * 5.0
	var t := 0.0
	func ouverte() -> bool: return Pages.faite(int(o["id"]))
	func _ready() -> void:
		var or_ := Formes.matiere(Color("e8b13c"), 0.12); var rouge := Formes.matiere(Color("d8432f")); var creme := Formes.matiere(Color("fbf2dc"), 0.1, false)
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.95, 0.0), Vector2(0.9, 0.08), Vector2(0.0, 0.10)], 26), rouge)
		m = Formes.noeud(self, Vector3(0, 0.08, 0))
		Formes.pose(m, Formes.boite(Vector3(0.82, 0.95, 0.10)), or_, Vector3(0, 0.47, 0))
		Formes.pose(m, Formes.cylindre(0.41, 0.41, 0.10, 28), or_, Vector3(0, 0.95, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for s in [-1.0, 1.0]:                                      # une flèche des deux côtés
			Formes.pose(m, Formes.boite(Vector3(0.13, 0.46, 0.02)), creme, Vector3(0, 0.55, s * 0.056))
			for q in [-1.0, 1.0]: Formes.pose(m, Formes.boite(Vector3(0.13, 0.34, 0.02)), creme, Vector3(q * 0.10, 0.76, s * 0.056), Vector3.ONE, Vector3(0, 0, q * 0.8))
		if ouverte(): m.rotation.x = -1.45; return
		add_to_group("frappable")
	func frappe(_genre: String, _h) -> void:
		if ouverte() or monde.occupe or monde.histoire.scene: return
		var p: Node3D = get_tree().get_first_node_in_group("livre_pages")
		if p == null or p.occupe: return
		remove_from_group("frappable")
		Jeu.son("cadeau", 1.4, 0.5)
		create_tween().tween_property(m, "rotation:x", -1.45, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		p.ouvre(int(o["id"]))
	func _physics_process(dt: float) -> void:
		if ouverte(): set_physics_process(false); return
		age += dt
		m.rotation.z = 0.10 * sin(age * 3.0) * maxf(0.0, sin(age * 0.9))
		m.position.y = 0.08 + 0.05 * absf(sin(age * 2.2))
		if t < 1.0 and monde.heros.global_position.distance_to(global_position) < 5.0 and not monde.histoire.scene:
			t = 2.0
			Jeu.message.emit("%s : un coup de pinceau sur la languette" % Jeu.touche("coup"), 3.0)

# ---------------------------------------------------------------- une tirette : elle sort, quelque chose bouge un moment, puis elle rentre
class Tirette extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.9
	var m: Node3D
	var reste := 0.0
	var _tic := 0.0
	func _ready() -> void:
		add_to_group("frappable")
		var carton := Formes.matiere(Color("e9d6ae")); var rouge := Formes.matiere(Color("d8432f")); var creme := Formes.matiere(Color("fbf2dc"), 0.1, false)
		Formes.pose(self, Formes.boite(Vector3(1.7, 0.14, 0.7)), carton, Vector3(0, 0.07, -0.35))
		m = Formes.noeud(self, Vector3(0, 0.20, 0))
		Formes.pose(m, Formes.boite(Vector3(1.0, 0.10, 1.5)), rouge, Vector3(0, 0, -0.1))
		Formes.pose(m, Formes.cylindre(0.5, 0.5, 0.10, 28), rouge, Vector3(0, 0, 0.65))
		Formes.pose(m, Formes.cylindre(0.20, 0.20, 0.03, 20), creme, Vector3(0, 0.05, 0.72))
		Formes.pose(m, Formes.boite(Vector3(0.13, 0.03, 0.62)), creme, Vector3(0, 0.05, 0.12))
		for q in [-1.0, 1.0]: Formes.pose(m, Formes.boite(Vector3(0.13, 0.03, 0.36)), creme, Vector3(q * 0.10, 0.05, 0.36), Vector3.ONE, Vector3(0, -q * 0.8, 0))
	func liees() -> Array: return get_tree().get_nodes_in_group("tirettes").filter(func(x): return int(x.m.get("id", -1)) == int(o["id"]))
	func frappe(_genre: String, _h) -> void:
		if reste > 0.0 or monde.histoire.scene: return
		for x in liees():
			reste = float(x.m["duree"]) * Jeu.large()
			x.tire = reste
		Jeu.son("pages", 1.3); Jeu.son("levier", 1.2, 0.7)
		monde.histoire.tirette(int(o["id"]))
	func _physics_process(dt: float) -> void:
		m.position.z = move_toward(m.position.z, 0.75 if reste > 0.0 else 0.0, dt * (4.0 if reste > 0.0 else 0.6))
		if reste <= 0.0: return
		reste -= dt
		_tic -= dt
		if _tic <= 0.0 and reste > 0.3:
			_tic = 0.32 if reste < 4.0 else 1.0
			Jeu.son("tic", 1.3 if reste < 4.0 else 1.0, 0.6)

# ---------------------------------------------------------------- une case du grand coloriage : la bonne couleur, et le dessin se lève
class Case extends ObjetsC.Peignable:
	const DESSINS := ["le soleil", "le poisson", "l'arbre", "la maison", "le nuage"]
	var anneau_: MeshInstance3D
	var mat: ShaderMaterial
	var age := randf() * 3.0
	func construit() -> void:
		couleur = o["couleur"]
		portee = 2.4
		add_to_group("cases")
		mat = Formes.matiere(Color("4b4a6e"), 0.2, false)
		var t := TorusMesh.new()
		t.inner_radius = 0.86; t.outer_radius = 0.98
		anneau_ = Formes.pose(self, t, mat, Vector3(0, 0.04, 0), Vector3(1, 0.4, 1))
	func devant(h) -> bool:
		var d: Vector3 = h.global_position - global_position
		return h.couleur != "" and absf(d.y) < 1.4 and Vector2(d.x, d.z).length() < portee
	func touche(p: Vector3) -> bool: return false
	func consigne() -> String: return "colorier %s" % DESSINS[int(o["id"])]
	func refus() -> String:
		if int(o["id"]) in [0, 3]: return "Le numéro %d est encore dans la légende. Regarde au début de la page" % (int(o["id"]) + 1)
		return ["", "Un poisson de cette couleur-là ? Non...", "Un arbre comme ça ? Pas dans cette ville...", "", "Un nuage, le soir. Quelle couleur reste-t-il ?"][int(o["id"])]
	func eveil(vite: bool) -> void:
		mat.set_shader_parameter("teinte", Histoire.TEINTES[couleur]); mat.set_shader_parameter("vivant", 1.0)
		if vite: return
		for q in [Vector2(0, 0.6), Vector2(-1.0, 1.4), Vector2(1.0, 1.4), Vector2(0, 2.4), Vector2(-0.9, 0.3), Vector2(0.9, 0.3)]: monde.trace.poser(global_position + Vector3(q.x, 0, -q.y), couleur, 1.1)
		var n: int = range(5).filter(func(i): return Jeu.fait("case_livre_%d" % i)).size()
		Jeu.message.emit("Le grand coloriage :   %d / 5" % n, 2.4)
		Jeu.son("miroir", 0.8 + 0.1 * n)
		get_tree().get_first_node_in_group("livre_pages").leve(cle())
	func _process(dt: float) -> void:
		age += dt
		if not vif: anneau_.scale = Vector3(1, 0.4, 1) * (1.0 + 0.07 * sin(age * 4.0))

# ---------------------------------------------------------------- une cocotte en papier : elle file dès qu'on court ; accroupi, on l'approche
class Cocotte extends CharacterBody3D:
	const VITE := 6.4
	static var forme: ArrayMesh
	var monde
	var o: Dictionary
	var rayon := 0.7
	var corps: Node3D
	var mode := "picore"
	var t := randf() * 2.0
	var age := randf() * 4.0
	var cap := randf() * TAU
	var vy := 0.0
	var souffle := 2.6                     # combien de temps elle court avant de s'essouffler
	var depart := Vector3.ZERO
	static func pliage() -> ArrayMesh:     # la cocotte de l'école : un corps en losange, une tête à bec, une queue, deux pattes
		if forme: return forme
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1.0, 1.0]:
			var ventre := Vector3(s * 0.30, 0.42, 0.0); var dos := Vector3(0, 0.62, 0.0); var cou := Vector3(s * 0.05, 0.62, 0.34); var tete := Vector3(0, 1.16, 0.44)
			var bec := Vector3(0, 0.98, 0.78); var queue := Vector3(0, 1.12, -0.66); var croupe := Vector3(s * 0.05, 0.56, -0.36); var pa := Vector3(s * 0.20, 0.0, 0.22); var pb := Vector3(s * 0.20, 0.0, -0.24)
			var gorge := Vector3(s * 0.04, 0.80, 0.52); var bas := Vector3(0, 0.30, 0.0)
			for q in [[ventre, cou, dos], [ventre, dos, croupe], [ventre, bas, cou], [ventre, croupe, bas], [cou, gorge, tete], [cou, tete, dos], [gorge, bec, tete], [croupe, dos, queue], [croupe, queue, bas], [ventre, pa, bas], [ventre, bas, pb]]:
				for k in [q, [q[0], q[2], q[1]]]:
					var n: Vector3 = (k[2] - k[0]).cross(k[1] - k[0]).normalized()
					for v in k: st.set_normal(n); st.add_vertex(v + n * 0.007)
		forme = st.commit()
		return forme
	func _ready() -> void:
		add_to_group("frappable"); add_to_group("cocottes")
		collision_layer = 0; collision_mask = 1
		floor_max_angle = deg_to_rad(55)
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.38; c.shape = s; c.position.y = 0.38
		add_child(c)
		corps = Formes.noeud(self)
		var teinte: Color = [Color("e8705a"), Color("5fa9d8"), Color("f0b93c"), Color("8cc061"), Color("c58bd6"), Color("f29bb0"), Color("58b3a4"), Color("e8923c")][int(o["id"]) % 8]
		var m := Formes.matiere(teinte)
		Formes.pose(corps, pliage(), m, Vector3.ZERO, Vector3.ONE * 0.86)
		var noir := Formes.matiere(Color("3b3357"), 0.0, false)
		for q in [-1.0, 1.0]: Formes.pose(corps, Formes.boule(0.055, 10), noir, Vector3(q * 0.035, 0.86, 0.42), Vector3(0.6, 1, 1))
		depart = global_position
	func frappe(_genre: String, h) -> void:
		if h.global_position.distance_to(global_position) < 2.4: prise()
	func prise() -> void:
		if is_queued_for_deletion() or mode == "prise": return
		mode = "prise"
		remove_from_group("frappable"); remove_from_group("cocottes")
		Jeu.son("cadeau", 1.5, 0.5); Jeu.son("pages", 1.6, 0.6)
		Formes.particules(monde.lieu, global_position + Vector3.UP * 0.5, Color("fbf6ea"), 14, 4.5, 0.09)
		monde.histoire.cocotte(int(o["id"]))
		var tw := create_tween()
		tw.tween_property(corps, "scale", Vector3(1.0, 0.05, 1.0), 0.18)
		tw.tween_property(corps, "scale", Vector3.ONE * 0.02, 0.22)
		tw.tween_callback(queue_free)
	func _sol(d: Vector3) -> bool:
		var p := global_position + d
		return not monde.heros._rayon(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.9).is_empty() and monde.heros._rayon(global_position + Vector3.UP * 0.5, p + Vector3.UP * 0.5).is_empty()
	func _physics_process(dt: float) -> void:
		if mode == "prise": return
		age += dt; t += dt
		var h: Heros = monde.heros
		var d := global_position - h.global_position
		var plat := Vector2(d.x, d.z).length()
		if plat > 45.0: return
		var bas: bool = h.etat in [Heros.E.BAS, Heros.E.OMBRE]                       # accroupi, on fait moins de bruit
		var vit := 0.0
		if plat < 0.95 and absf(d.y) < 1.2 and not monde.histoire.scene: prise(); return
		match mode:
			"picore":
				souffle = minf(2.6, souffle + dt * 0.9)
				if t > 2.2: t = 0.0; cap += randf_range(-1.4, 1.4)
				if t < 0.5 and _sol(Vector3(sin(cap), 0, cos(cap)) * 0.9) and global_position.distance_to(depart) < 7.0: vit = 1.2
				corps.rotation.x = 0.55 * maxf(0.0, sin(age * 5.0)) if t > 0.8 else 0.0
				if plat < (2.0 if bas else 6.0) and absf(d.y) < 3.0 and souffle > 1.0:
					mode = "file"; t = 0.0; vy = 4.5
					Jeu.son("grelot", 1.6, 0.4)
			"file":
				corps.rotation.x = -0.12
				souffle -= dt
				vit = VITE
				var a := atan2(d.x, d.z)
				var but := a
				for q in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:      # le plus loin possible de lui, sans tomber ni se cogner
					if _sol(Vector3(sin(a + q), 0, cos(a + q)) * 1.3): but = a + q; break
				cap = lerp_angle(cap, but, 1.0 - exp(-9.0 * dt))
				if not _sol(Vector3(sin(cap), 0, cos(cap)) * 0.7): vit = 0.0
				if souffle <= 0.0 or plat > 11.0: mode = "picore"; t = 0.0; if souffle <= 0.0: souffle = -0.8
		if is_on_floor() and vit > 3.0: vy = 3.2                     # elle sautille
		vy = maxf(vy - 24.0 * dt, -20.0)
		velocity = Vector3(sin(cap) * vit, vy, cos(cap) * vit)
		move_and_slide()
		if is_on_floor() and vy < 0.0: vy = -1.0
		rotation.y = cap
		corps.rotation.z = 0.16 * sin(age * 16.0) if vit > 3.0 else 0.0
		if global_position.y < monde.fond + 1.0: global_position = depart + Vector3.UP * 0.5; vy = 0.0

# ---------------------------------------------------------------- la mer d'encre, sous le livre
class Encre extends MeshInstance3D:
	var monde
	var o: Dictionary
	func _ready() -> void:
		var p := PlaneMesh.new()
		p.size = Vector2.ONE * float(o["l"])
		mesh = p
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/encre_mer.gdshader")
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- une enseigne sous une croûte de blanc : le couteau la gratte, coup après coup
class Enseigne extends StaticBody3D:
	var monde
	var o: Dictionary
	var rayon := 1.5
	var croutes: Array[Node3D] = []
	func centre() -> Vector3: return global_position + Vector3.UP * 1.5
	func _ready() -> void:
		collision_layer = 1; collision_mask = 0
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(3.3, 2.3, 0.3); c.shape = b; c.position.y = 1.15
		add_child(c)
		var bois := Formes.matiere(Color("7a4f30")); var clair := Formes.matiere(Color("c98f58")); var or_ := Formes.matiere(Color("e0a92e"))
		for q in [-1.0, 1.0]:
			Formes.pose(self, Formes.cylindre(0.11, 0.09, 2.5, 14), bois, Vector3(q * 1.42, 1.2, 0))
			Formes.pose(self, Formes.boule(0.15, 14), or_, Vector3(q * 1.42, 2.52, 0))
		Formes.pose(self, Formes.boite(Vector3(3.1, 1.25, 0.14)), clair, Vector3(0, 1.62, 0))
		for y in [0.98, 2.26]: Formes.pose(self, Formes.boite(Vector3(3.2, 0.12, 0.22)), bois, Vector3(0, y, 0))
		var mot: String = o["texte"]
		var police: Font = load("res://assets/polices/grandstander-latin-700-normal.woff2")
		for i in mot.length():
			var l := Label3D.new()
			l.text = mot[i]
			l.font = police
			l.font_size = 190
			l.pixel_size = 0.0052
			l.modulate = Color("4a2a18")
			l.outline_modulate = Color("f3d9a8"); l.outline_size = 18
			l.position = Vector3((i - (mot.length() - 1) / 2.0) * 0.58, 1.60, 0.085)
			add_child(l)
		if Jeu.fait(o["cle"]): return
		add_to_group("frappable")
		var blanc := Formes.matiere(Color("fffdf6"), 0.12)
		for i in mot.length():
			var n := Formes.noeud(self, Vector3((i - (mot.length() - 1) / 2.0) * 0.58, 1.62, 0.07))
			for q in [Vector3(0, 0.05, 0.40), Vector3(-0.12, 0.38, 0.30), Vector3(0.14, -0.34, 0.34), Vector3(-0.14, -0.30, 0.26), Vector3(0.16, 0.34, 0.26)]:
				Formes.pose(n, Formes.boule(q.z, 14), blanc, Vector3(q.x, q.y, 0), Vector3(1, 1, 0.42))
			for k in 1 + i % 2: Formes.pose(n, Formes.gelule(0.10, 0.62), blanc, Vector3(-0.1 + 0.22 * k, -0.62 - 0.1 * k, 0.05))      # des coulures
			croutes.append(n)
	func frappe(genre: String, h) -> void:
		if croutes.is_empty() or monde.histoire.scene or genre == "pilon": return
		if to_local(h.global_position).z < 0.0: return                        # par-derrière, il n'y a que du bois
		var x := to_local(h.global_position + h.avant() * 0.8).x
		croutes.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
		var n: Node3D = croutes.pop_front()
		Jeu.son("gratte", randf_range(0.9, 1.1))
		Formes.particules(monde.lieu, n.global_position + Vector3(0, 0, 0.2), Color("fffdf6"), 22, 5.0, 0.12)
		var tw := n.create_tween()
		tw.set_parallel()
		tw.tween_property(n, "position", n.position + Vector3(0.0, -1.4, 0.5), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.35)
		tw.chain().tween_callback(n.queue_free)
		if croutes.is_empty():
			remove_from_group("frappable")
			monde.histoire.enseigne.call_deferred(self)
		elif croutes.size() == o["texte"].length() - 1: monde.histoire.premier_coup_de_couteau.call_deferred()

# ---------------------------------------------------------------- le grand livre de la Galerie : on saute sur ses pages
class Lutrin extends Node3D:
	var monde
	var o: Dictionary
	func _ready() -> void:
		add_to_group("lutrins")
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.6); l.light_energy = 1.4; l.omni_range = 5.0
		l.position = Vector3(0, 3.0, 0.4)
		add_child(l)
		var a := CPUParticles3D.new()                       # de la poussière d'or au-dessus des pages
		var q := SphereMesh.new()
		q.radius = 0.028; q.height = 0.056; q.radial_segments = 8; q.rings = 4
		var m := Formes.matiere(Color("ffd977"), 0.8, false)
		m.set_shader_parameter("vivant", 1.0)
		q.material = m
		a.mesh = q
		a.amount = 22; a.lifetime = 3.2; a.preprocess = 3.0
		a.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; a.emission_box_extents = Vector3(1.2, 0.1, 0.8)
		a.direction = Vector3.UP; a.spread = 20.0; a.gravity = Vector3(0, 0.12, 0)
		a.initial_velocity_min = 0.15; a.initial_velocity_max = 0.45
		a.position.y = 1.7
		add_child(a)
	func _physics_process(_dt: float) -> void:
		if monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var p := to_local(h.global_position)
		if absf(p.x) < 1.75 and p.z > -1.3 and p.z < 1.55 and p.y > 0.95 and p.y < 2.4 and (h.is_on_floor() or h.vy < 0.0):
			Formes.particules(monde.lieu, h.global_position, Color("ffd977"), 30, 6.0, 0.09)
			h.visible = false
			monde.aller(o["vers"])
			return
		if Vector2(p.x, p.z).length() < 3.2 and p.y < 1.0: monde.ui.invite(self, "regarder")
		else: return
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.lutrin()
