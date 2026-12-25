class_name ObjetsO
# Ce qui se cache pour ceux qui reviennent : les pinceaux de la collection à trouver, les coins oubliés, les grosses gouttes sèches.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"pinceau_perdu": return Trouvaille.new(monde, o["pinceau"]) if not Pinceaux.a(o["pinceau"]) else null
	return null

# ---------------------------------------------------------------- un pinceau de la collection, planté là, la pointe en l'air
class Trouvaille extends Node3D:
	var monde
	var nom := ""
	var m: Corps
	var halo: MeshInstance3D
	var age := randf() * 5.0
	var saute := Vector3.ZERO                                  # (celui qu'un taille-crayon recrache)
	var _pris := false
	func _init(w, n: String) -> void:
		monde = w
		nom = n
	func _ready() -> void:
		add_to_group("pinceaux_perdus")
		m = Corps.new(Pinceaux.modele(nom), true)
		add_child(m)
		m.scale = Vector3.ONE * 1.5
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.92, 0.7)
		l.light_energy = 1.1
		l.omni_range = 4.0
		add_child(l)
		var a := TorusMesh.new()
		a.inner_radius = 0.50; a.outer_radius = 0.56; a.rings = 32; a.ring_segments = 8
		var o := Formes.matiere(Color("ffe08a"), 0.5)
		o.set_shader_parameter("vivant", 1.0)
		halo = Formes.pose(self, a, o)
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation = Vector3(0.12 * sin(age * 1.4), age * 1.5, 0.22)
		m.position.y = -0.45 + 0.10 * sin(age * 1.9)
		halo.position.y = 0.06 * sin(age * 1.9 + 0.6)
		halo.rotation = Vector3(0.18 * sin(age * 0.8), 0, 0.18 * cos(age * 0.9))
		if saute != Vector3.ZERO:
			saute.y -= 22.0 * dt
			var b := global_position + saute * dt
			var r: Dictionary = monde.heros._rayon(global_position, b + Vector3.DOWN * 0.9)
			if r.is_empty(): global_position = b
			elif r.normal.y > 0.5: global_position.y = r.position.y + 0.95; saute = Vector3.ZERO
			else: saute = Vector3(0, minf(saute.y, 0.0), 0)
			return
		if randf() < 0.05: Formes.particules(monde.lieu, global_position + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5), Color("fff0b8"), 1, 0.8, 0.05, 0.8)
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if not _pris and absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < 1.15 and not monde.occupe and not monde.histoire.scene:
			_pris = true
			_prends()
	func _prends() -> void:
		var h: Heros = monde.heros
		Pinceaux.trouve(nom)
		h.modele.habille()
		visible = false
		Jeu.son("cadeau")
		h.figer()
		h.modele.tenue = 2.6
		Formes.particules(monde.lieu, h.global_position + Vector3.UP * 1.9, Color("ffd84a"), 22, 5.0)
		Formes.particules(monde.lieu, global_position, Color("fbf6ec"), 16, 4.0, 0.12)
		await get_tree().create_timer(1.6).timeout
		h.liberer()
		monde.ui.nouveau("Un pinceau pour la collection", Pinceaux.TOUS[nom]["nom"], "Pour en changer : le carnet, page Affaires", Pinceaux.TOUS[nom]["quoi"])
		Jeu.sauver()
		queue_free()

# ---------------------------------------------------------------- un coin oublié : il reste au crayon, même quand tout le reste a ses couleurs
# On le colorie avec la « couleur juste » (un peu des trois pots). Aux trois quarts, le reste vient tout seul.
class Coin extends Node3D:
	const ASSEZ := 0.72
	var monde
	var i := 0
	var r := 4.4
	var mot := ""
	var pts := PackedVector3Array()
	var part := 0.0
	var montre := 0.0                                        # la force de l'oubli, à l'écran
	var actif := false
	var fini := false
	var _t := randf() * 0.2
	var chez := ""
	func _init(w, k: int, d: Array, ou := "") -> void:
		monde = w; i = k; chez = ou; r = d[1]; mot = d[2]
		position = d[0]
	func _ready() -> void:
		add_to_group("coins")
		_regle(0.0)
		actif = Jeu.a_couleur("violet")
		if actif: montre = 1.0
	func _regle(k: float) -> void: Jeu._g("oubli%d" % i, Vector4(global_position.x, global_position.y, global_position.z, r * k + 0.8 * k))
	func _exit_tree() -> void: _regle(0.0)
	func _points() -> void:                                  # les endroits du sol qui comptent
		var h: Heros = monde.heros
		for k in 90:
			var q := global_position + Vector3(cos(k * 2.399963), 0, sin(k * 2.399963)) * (r - 0.5) * sqrt((k + 0.5) / 90.0)
			var t: Dictionary = h._rayon(q + Vector3.UP * 2.2, q + Vector3.DOWN * 2.5)
			if t.is_empty() or t.normal.y < 0.6 or monde.eau_a(t.position) > t.position.y - 0.1: continue
			if not h._rayon(t.position + Vector3.UP * 0.1, t.position + Vector3.UP * 1.4).is_empty(): continue
			if not h._rayon(global_position + Vector3.UP * 0.9, t.position + Vector3.UP * 0.9).is_empty(): continue      # derrière un mur : il ne compte pas
			pts.append(t.position)
	func _physics_process(dt: float) -> void:
		if fini: return
		_t -= dt
		if actif and montre < 1.0: montre = minf(1.0, montre + dt * 0.5)
		_regle(montre)
		if _t > 0.0: return
		_t = 0.15
		actif = Jeu.a_couleur("violet")
		if not actif: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if absf(d.y) > 4.0 or Vector2(d.x, d.z).length() > r + 1.5: return
		if pts.is_empty(): _points()
		if pts.is_empty(): return
		var n := 0
		for p in pts: if monde.trace.ici(p) == "ocre": n += 1
		part = float(n) / pts.size()
		monde.ui.coin(self)
		if not Jeu.fait("vu_coin") and not Jeu.essais and h.is_on_floor() and h.controle and not monde.occupe and not monde.histoire.scene: monde.histoire.coin_vu.call_deferred(self)
		if part >= ASSEZ: retrouve()
	func retrouve() -> void:
		if fini: return
		fini = true
		var n := chez
		if not Jeu.partie["coins"].has(n): Jeu.partie["coins"][n] = []
		if not Jeu.partie["coins"][n].has(i): Jeu.partie["coins"][n].append(i)
		Jeu.son("eclat", 1.25)
		Jeu.son("pousse", 0.9)
		var tw := create_tween()
		tw.tween_method(_regle, 1.0, 0.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for k in 16:                                            # des fleurs, puis des confettis de toutes les couleurs
			var a := TAU * k / 16.0
			Formes.particules(monde.lieu, global_position + Vector3(cos(a), 0.12, sin(a)) * r * 0.8, Objets.Goutte.TEINTES[Jeu.ROUE[k % 6]], 7, 5.0, 0.10, 1.0)
		if pts.size() > 0: for k in 14: _fleur(pts[(k * 37) % pts.size()], k)
		var faits: int = Jeu.partie["coins"][n].size()
		var tous: int = Oublis.COINS[n].size()
		monde.ui.souvenir(mot, "Coin retrouvé  %d / %d" % [faits, tous])
		Jeu.sauver()
		Jeu.compte_change.emit()
		if faits == tous:
			await get_tree().create_timer(0.1 if Jeu.vite else 5.0).timeout
			monde.rendu(n)
			Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + Oublis.PAR_LIEU
			Jeu.faire("vu_perle")
			Jeu.son("vermillon")
			monde.ui.perle_prise()
			Jeu.message.emit("Il n'y a plus de coin oublié ici. Et sous le dernier : %d perles !" % Oublis.PAR_LIEU, 4.0)
			var x := Oublis.coins_en_tout()
			if x[0] >= x[1] and not Pinceaux.a("or"):              # le tout dernier du monde : son pinceau
				var q := Trouvaille.new(monde, "or")
				q.position = position + Vector3.UP * 1.1
				monde.lieu.add_child(q)
	func _fleur(p: Vector3, k: int) -> void:
		var c: Color = Objets.Goutte.TEINTES[Jeu.ROUE[k % 6]]
		var f := Formes.noeud(monde.lieu, p)
		var m := Formes.matiere(c.lightened(0.25)); m.set_shader_parameter("vivant", 1.0)
		var v := Formes.matiere(Color("5fa53c")); v.set_shader_parameter("vivant", 1.0)
		var j := Formes.matiere(Color("ffd34d")); j.set_shader_parameter("vivant", 1.0)
		Formes.pose(f, Formes.cylindre(0.022, 0.03, 0.42, 6), v, Vector3(0, 0.2, 0))
		for q in 5: Formes.pose(f, Formes.boule(0.085, 8), m, Vector3(cos(TAU * q / 5) * 0.10, 0.44, sin(TAU * q / 5) * 0.10), Vector3(1, 0.55, 1))
		Formes.pose(f, Formes.boule(0.065, 8), j, Vector3(0, 0.47, 0))
		f.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
		f.scale = Vector3.ONE * 0.02
		var tw := f.create_tween()
		tw.tween_interval(0.2 + 0.05 * k)
		tw.tween_property(f, "scale", Vector3.ONE * randf_range(0.8, 1.25), 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

# ---------------------------------------------------------------- une grosse goutte de peinture sèche : deux couleurs mal mélangées. Le couteau les sépare
class Seche extends StaticBody3D:
	var monde
	var i := 0
	var k := "violet"
	var genre := "perles"
	var n := 2
	var haut := 12.0
	var rayon := 1.5
	var corps: Node3D
	var mat: ShaderMaterial
	var dedans: Node3D
	var forme: CollisionShape3D
	var _secoue := 0.0
	var _ouverte := false
	var _gris := 1.0                       # on ne sait pas encore de quelle couleur elle est
	const PROFIL := [[0.0, 0.0], [0.62, 0.02], [1.05, 0.22], [1.26, 0.62], [1.22, 1.06], [0.98, 1.52], [0.66, 1.94], [0.34, 2.32], [0.12, 2.62], [0.0, 2.74]]
	var chez := ""
	func _init(w, j: int, d: Array, r: String) -> void:
		monde = w; i = j; chez = r; position = d[0]; k = d[1]; genre = d[2]; n = d[3]
		if d.size() > 4: haut = d[4]
	func centre() -> Vector3: return global_position + Vector3.UP * 1.1
	func faite() -> bool: return Jeu.partie["seches"].get(chez, []).has(i)
	func _ready() -> void:
		add_to_group("seches")
		collision_layer = 1; collision_mask = 0
		if faite():
			_ouverte = true
			if genre == "souffle": _air(true)
			return
		add_to_group("frappable")
		forme = CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = 1.12; s.height = 2.6
		forme.shape = s; forme.position.y = 1.2
		add_child(forme)
		corps = Formes.noeud(self)
		mat = _matiere(0.0)
		_gris = 0.0 if Jeu.a_couleur(k) else 1.0
		mat.set_shader_parameter("gris", _gris)
		Formes.pose(corps, _tour(0.0, TAU), mat)
		dedans = Formes.noeud(self, Vector3(0, 1.0, 0))
		var p := Formes.matiere(Color("fff6f0"), 0.4); p.set_shader_parameter("vivant", 1.0); p.set_shader_parameter("brillant", 1.0)
		if genre == "perles": for q in n: Formes.pose(dedans, Formes.boule(0.24, 16), p, Vector3(cos(TAU * q / n) * 0.34, 0.12 * (q % 2), sin(TAU * q / n) * 0.34))
		else:                                                     # un tourbillon d'air, qui attend de sortir
			for q in 3: Formes.pose(dedans, _anneau(0.55 - 0.13 * q), p, Vector3(0, 0.34 * q - 0.3, 0), Vector3.ONE, Vector3(0.2 * q, 0, 0.16))
	static func _anneau(r: float) -> TorusMesh:
		var a := TorusMesh.new()
		a.inner_radius = r - 0.045; a.outer_radius = r + 0.045; a.rings = 24; a.ring_segments = 8
		return a
	func _matiere(part: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/seche.gdshader")
		var c := []
		for q in Jeu.RECETTES[k] + [k]: c.append(Objets.Goutte.TEINTES[q])
		for q in 3: m.set_shader_parameter(["a", "b", "m"][q], Vector3(c[q].r, c[q].g, c[q].b))
		m.set_shader_parameter("part", part)
		return m
	static func _tour(de: float, a: float) -> ArrayMesh:       # la goutte (ou une moitié, avec sa tranche)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts := []
		for q in PROFIL.size() - 1:                               # un profil bien lisse
			for s in 4:
				var p0: Array = PROFIL[maxi(q - 1, 0)]; var p1: Array = PROFIL[q]; var p2: Array = PROFIL[q + 1]; var p3: Array = PROFIL[mini(q + 2, PROFIL.size() - 1)]
				pts.append(Vector2(p1[0], p1[1]).cubic_interpolate(Vector2(p2[0], p2[1]), Vector2(p0[0], p0[1]), Vector2(p3[0], p3[1]), s / 4.0))
		pts.append(Vector2(0, 2.74))
		var nb := 36 if a > 4.0 else 18
		st.set_smooth_group(0)
		for x in nb:
			var u := de + a * x / nb; var v := de + a * (x + 1) / nb
			for q in pts.size() - 1:
				var A := Vector3(cos(u) * pts[q].x, pts[q].y, sin(u) * pts[q].x); var B := Vector3(cos(v) * pts[q].x, pts[q].y, sin(v) * pts[q].x)
				var C := Vector3(cos(v) * pts[q + 1].x, pts[q + 1].y, sin(v) * pts[q + 1].x); var D := Vector3(cos(u) * pts[q + 1].x, pts[q + 1].y, sin(u) * pts[q + 1].x)
				for t in [A, B, C, A, C, D]: st.add_vertex(t)
		if a < 4.0:
			st.set_smooth_group(-1)
			for q in pts.size() - 1:
				var A := Vector3(cos(de) * pts[q].x, pts[q].y, sin(de) * pts[q].x); var B := Vector3(cos(de) * pts[q + 1].x, pts[q + 1].y, sin(de) * pts[q + 1].x)
				var C := Vector3(-B.x, B.y, -B.z); var D := Vector3(-A.x, A.y, -A.z)
				for t in [A, B, C, A, C, D]: st.add_vertex(t)
		st.index()
		st.generate_normals()
		return st.commit()
	func _process(dt: float) -> void:
		if _ouverte: return
		dedans.rotation.y += dt * (0.8 if genre == "perles" else 3.0)
		dedans.visible = _gris < 0.95
		if _gris > 0.0 and Jeu.a_couleur(k):               # sa couleur vient d'être trouvée : elle se révèle
			_gris = maxf(0.0, _gris - dt * 0.8)
			mat.set_shader_parameter("gris", smoothstep(0.0, 1.0, _gris))
		_secoue = maxf(0.0, _secoue - dt)
		corps.position.x = 0.05 * sin(_secoue * 70.0) * _secoue
	func frappe(_genre: String, h) -> void:
		if _ouverte or monde.histoire.scene: return
		if not Jeu.fait("don_couteau"):
			_secoue = 0.5
			Jeu.son("seche", randf_range(0.94, 1.06), 0.8)
			Jeu.message.emit("Toc, toc. Une énorme goutte, toute grise, dure comme un caillou. Rien à faire pour l'instant." if not Jeu.a_couleur(k) else "C'est tout sec. Deux couleurs se sont mélangées là-dedans, et elles ne se lâchent plus.", 3.4)
			return
		separe(h)
	func separe(h) -> void:                                     # la lame passe au milieu
		_ouverte = true
		remove_from_group("frappable")
		if not Jeu.partie["seches"].has(chez): Jeu.partie["seches"][chez] = []
		Jeu.partie["seches"][chez].append(i)
		Jeu.son("gratte", 0.8)
		Jeu.son("splotch", 0.7)
		monde.cam.secoue(0.12)
		var v: Vector3 = h.global_position - global_position
		var a := atan2(v.x, v.z)                                 # la coupure va d'Ocre vers le fond
		corps.queue_free()
		forme.set_deferred("disabled", true)
		var r: Array = Jeu.RECETTES[k]
		for q in 2:
			var c := Formes.noeud(self)
			c.rotation.y = a
			var m := Formes.pose(c, _tour(-PI / 2 + PI * q, PI), _matiere(-1.0 if q == 0 else 1.0))
			var s := 1.0 if q == 0 else -1.0
			var tw := c.create_tween()
			tw.tween_property(m, "position", Vector3(s * 0.85, 0, 0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(m, "rotation", Vector3(0, 0, -s * 0.24), 0.32)
			tw.tween_interval(0.16)
			tw.tween_callback(_part.bind(r[q], c, m, s))
		_donne.call_deferred()
	func _part(quoi: String, c: Node3D, m: Node3D, s: float) -> void:      # ce que devient chaque moitié
		var p: Vector3 = c.to_global(Vector3(s * 1.4, 0.9, 0))
		var tw := m.create_tween()
		match quoi:
			"rouge":                                                 # elle brûle, de haut en bas
				Jeu.son("feu", 0.9)
				tw.tween_property(m, "scale", Vector3(0.9, 0.05, 0.9), 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				for q in 7: get_tree().create_timer(0.09 * q).timeout.connect(func():
					if is_inside_tree(): for x in [["ffd34d", 5], ["ff7a2a", 7], ["e2492f", 4]]: Formes.particules(monde.lieu, p + Vector3(randf_range(-0.5, 0.5), 0.9 - 0.2 * q, randf_range(-0.5, 0.5)), Color(x[0]), x[1], 4.0, 0.13, 0.6))
			"bleu":                                                  # elle redevient de l'eau : une vague, puis une flaque
				Jeu.son("plouf", 1.1)
				tw.tween_property(m, "scale", Vector3(1.5, 0.03, 1.5), 0.40).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				for q in 3: Formes.particules(monde.lieu, p, Color(["58ace8", "8fd0ff", "e4f6ff"][q]), 18, 5.0 + 1.5 * q, 0.10, 0.8)
				Jeu.verser("bleu", 6.0)
			_:                                                       # le jaune : de la lumière, d'un coup
				Jeu.son("eclat", 1.6)
				tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
				var l := OmniLight3D.new()
				l.light_color = Color("ffe08a"); l.light_energy = 6.0; l.omni_range = 14.0
				add_child(l)
				l.global_position = p + Vector3.UP
				l.create_tween().tween_property(l, "light_energy", 0.0, 1.6)
				for q in 3: Formes.particules(monde.lieu, p, Color(["ffd34d", "fff0b8", "ffffff"][q]), 16, 6.0 + q, 0.09, 0.9)
				Jeu.verser("jaune", 6.0)
		tw.tween_property(m, "scale", Vector3(0.01, 0.01, 0.01), 1.2 if quoi == "bleu" else 0.1)
		tw.tween_callback(c.queue_free)
	func _donne() -> void:
		if not Jeu.fait("vu_seche"): Jeu.faire("vu_seche"); monde.histoire.premiere_seche.call_deferred(self)
		await get_tree().create_timer(0.05 if Jeu.vite else 0.7).timeout
		if not is_inside_tree(): return
		if is_instance_valid(dedans): dedans.queue_free()
		if genre == "souffle": _air(false)
		for q in n:
			var x := Libre.new(monde)
			var a := TAU * q / n
			if genre == "souffle": x.position = position + Vector3(cos(a) * 0.5, haut - 0.8 + 0.9 * q, sin(a) * 0.5)      # tout en haut du courant d'air
			else: x.position = position + Vector3(0, 1.0, 0); x.saute = Vector3(cos(a) * 2.2, 7.0, sin(a) * 2.2)
			monde.lieu.add_child(x)
		Jeu.sauver()
		Jeu.compte_change.emit()
	func _air(vite: bool) -> void:
		var g := Reveils.Geyser.new()
		g.monde = monde
		g.o = {"haut": haut, "r": 1.7}
		add_child(g)
		if not g.on:
			if g.air == null: g.construit()
			g.eveil(vite)

# une perle sans numéro : elle sort d'une goutte sèche, et va droit dans la bourse
class Libre extends Node3D:
	var monde
	var saute := Vector3.ZERO
	var age := 0.0
	var m: Node3D
	var nacre: ShaderMaterial
	var _partie: Dictionary = Jeu.partie
	func _init(w) -> void: monde = w
	func _ready() -> void:
		add_to_group("perles_libres")
		m = Formes.noeud(self)
		var p := Formes.matiere(Color("fff4ee"), 0.4); p.set_shader_parameter("vivant", 1.0); p.set_shader_parameter("brillant", 1.0)
		var o := Formes.matiere(Color("ffe08a"), 0.4); o.set_shader_parameter("vivant", 1.0)
		Formes.pose(m, Formes.boule(0.27, 20), p)
		nacre = p
		Formes.pose(m, Seche._anneau(0.41), o, Vector3.ZERO, Vector3.ONE, Vector3(0.6, 0, 0.3))
	func _physics_process(dt: float) -> void:
		age += dt
		m.rotation.y += dt * 1.8
		nacre.set_shader_parameter("teinte", Color.from_hsv(fmod(age * 0.12, 1.0), 0.26, 1.0))      # nacrée : toutes les couleurs passent dessus
		if saute != Vector3.ZERO:
			saute.y -= 22.0 * dt
			var b := global_position + saute * dt
			var r: Dictionary = monde.heros._rayon(global_position, b + Vector3.DOWN * 0.6)
			if r.is_empty(): global_position = b
			elif r.normal.y > 0.5 and saute.y < 0.0: global_position.y = r.position.y + 0.75; saute = Vector3.ZERO
			else: saute = Vector3(0, minf(saute.y, 0.0), 0)
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.75 - global_position
		if age > 0.35 and absf(d.y) < 1.3 and Vector2(d.x, d.z).length() < 1.1:
			Formes.particules(monde.lieu, global_position, Color("fff4ee"), 16, 5.0, 0.09, 0.7)
			Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + 1
			Jeu.son("vermillon", 1.2)
			Jeu.faire("vu_perle")
			monde.ui.perle_prise()
			queue_free()
	func _exit_tree() -> void:                                # partie sans la ramasser ? Elle ne se perd pas
		if not is_queued_for_deletion(): _partie["bocal"] = int(_partie["bocal"]) + 1

# ---------------------------------------------------------------- une planche du stylo en relief : la peinture durcit en l'air, et tient une douzaine de secondes
class Relief extends StaticBody3D:
	const TIENT := 12.0
	const TROP := 40
	var c: Color
	var age := 0.0
	var m: Node3D
	var mat: ShaderMaterial
	func _init(p: Vector3, a: float, k: Color) -> void:
		position = p; rotation.y = a; c = k
	func _ready() -> void:
		collision_layer = 1; collision_mask = 0
		add_to_group("reliefs")
		var l := get_tree().get_nodes_in_group("reliefs")
		if l.size() > TROP: l[0].age = maxf(l[0].age, TIENT - 0.6)
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.5, 0.16, 1.2); s.shape = b; s.position.y = -0.08
		add_child(s)
		mat = Formes.matiere(c, 0.35); mat.set_shader_parameter("vivant", 1.0); mat.set_shader_parameter("brillant", 0.8)
		m = Formes.noeud(self)
		for q in 5:                                              # cinq boudins de plastique, côte à côte
			Formes.pose(m, Formes.gelule(0.11, 1.16), mat, Vector3(-0.56 + 0.28 * q, -0.10, 0), Vector3(1.35, 1, 1), Vector3(PI / 2, 0, 0))
		for z in [-0.42, 0.42]: Formes.pose(m, Formes.gelule(0.09, 1.45), mat, Vector3(0, -0.19, z), Vector3.ONE, Vector3(0, 0, PI / 2))
		m.scale = Vector3(1, 1, 0.05)
		m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Formes.particules(get_parent(), position, c, 7, 3.0, 0.07, 0.4)
	func _physics_process(dt: float) -> void:
		age += dt
		var reste := TIENT - age
		if reste < 2.5: mat.set_shader_parameter("clignote", 0.45 * maxf(0.0, sin(age * (10.0 if reste > 1.0 else 22.0))))      # elle prévient avant de fondre
		if reste <= 0.0:
			collision_layer = 0
			set_physics_process(false)
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3(0.05, 1.6, 0.05), 0.22)
			tw.tween_callback(queue_free)
