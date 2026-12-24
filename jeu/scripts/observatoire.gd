class_name Observatoire
# Chez Cobalt, astronome de jour (la Vallée) : neuf lampes, trois crochets au plafond, un tableau tourné contre le mur, un télescope.
# Et les trois étoiles tombées, là-bas, au bout des anneaux de cuivre. Les scènes : scripts/nuit.gd ; le plan : docs/nuit.md

const LIEUX := ["mine", "fete", "grandpays"]
static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"lampes_cobalt": return Lampes.new(monde, o)
		"plafond_etoiles": return Plafond.new(monde, o)
		"tableau_tourne": return Tourne.new(monde, o)
		"lit_mouchette": return Lit.new(monde, o)
		"oculaire": return Oculaire.new(monde, o)
		"etoile_tombee": return Tombee.new(monde, o)
	return null

static func trouvees() -> int: return LIEUX.filter(func(l): return Jeu.fait("tombee_" + l)).size()
static func pendues() -> int: return LIEUX.filter(func(l): return Jeu.fait("pendue_" + l)).size()
static func objet(monde, c) -> Node3D:
	for x in monde.lieu.get_children(): if is_instance_of(x, c): return x
	return null

# la lumière de la pièce : k, de 0 (toutes les lampes) à 1 (il fait nuit)
static func lum(k: float) -> Array:
	var a := [Color(1.0, 0.95, 0.82), 0.27, Color(1.0, 0.95, 0.88), 0.72, Color(0.5, 0.45, 0.5), 0.0]
	var b := [Color(0.66, 0.74, 1.0), 0.13, Color(0.46, 0.52, 0.92), 0.50, Color(0.10, 0.12, 0.28), 0.0]
	return range(6).map(func(i): return lerp(a[i], b[i], k))
static func ombre() -> float: return 1.0 if Jeu.fait("nuit_ouverte") else [0.0, 0.26, 0.52, 0.80][pendues()]

# ---------------------------------------------------------------- une étoile tombée : un petit coussin d'or, avec une figure
static var _forme: ArrayMesh
static func forme() -> ArrayMesh:
	if _forme: return _forme
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 60; var m := 9
	var p := func(i: int, j: int, s: float) -> Vector3:
		var a := TAU * i / n
		var bord := 0.70 + 0.30 * pow(0.5 + 0.5 * cos(a * 5.0), 1.35)
		var q := float(j) / m
		return Vector3(sin(a) * bord * q, cos(a) * bord * q, s * 0.36 * pow(maxf(0.0, 1.0 - pow(q, 2.3)), 0.62))
	for s in [1.0, -1.0]:
		for i in n:
			for j in m:
				var c := [p.call(i, j, s), p.call(i + 1, j, s), p.call(i + 1, j + 1, s), p.call(i, j + 1, s)]
				for k in ([0, 3, 2, 0, 2, 1] if s > 0.0 else [0, 2, 3, 0, 1, 2]): st.set_smooth_group(0); st.add_vertex(c[k])
	st.index()
	st.generate_normals()
	_forme = st.commit()
	return _forme

class Poupee extends Node3D:                                     # l'étoile elle-même, qui respire
	var age := randf() * 6.0
	var taille := 0.55
	var dort := false
	var corps: Node3D
	var yeux := []
	func _ready() -> void:
		corps = Formes.noeud(self)
		var d := Formes.matiere(Color("ffd348"), 0.42); var noir := Formes.matiere(Color("4a3626"), 0.0, false); var joue := Formes.matiere(Color("ff9d6a"), 0.3, false)
		Formes.pose(corps, Observatoire.forme(), d, Vector3.ZERO, Vector3.ONE * taille)
		for s in [-1.0, 1.0]:
			yeux.append(Formes.pose(corps, Formes.boule(0.075, 10), noir, Vector3(s * 0.21, 0.05, 0.335) * taille, Vector3(1, 1.35, 0.5) * taille))
			Formes.pose(corps, Formes.boule(0.085, 10), joue, Vector3(s * 0.36, -0.10, 0.275) * taille, Vector3(1.1, 0.7, 0.4) * taille)
		Formes.pose(corps, Formes.boule(0.05, 10), noir, Vector3(0, -0.07, 0.345) * taille, Vector3(1.2, 0.8, 0.4) * taille)
		for x in corps.get_children(): x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(dt: float) -> void:
		age += dt
		corps.scale = Vector3.ONE * (1.0 + 0.035 * sin(age * 2.2))
		corps.rotation.z = 0.10 * sin(age * 1.3)
		var f := 0.12 if dort or fposmod(age, 3.1) < 0.12 else 1.35
		for y in yeux: y.scale.y = f * taille

class Tombee extends Node3D:                                     # au bout des anneaux : elle attend qu'on vienne la chercher
	var monde
	var id: String
	var p := Poupee.new()
	var age := randf() * 5.0
	var pris := false
	func _init(w, o: Dictionary) -> void:
		monde = w; id = o["id"]
	func _ready() -> void:
		if Jeu.fait("tombee_" + id): queue_free(); return
		p.taille = 0.62
		add_child(p)
		var l := OmniLight3D.new()
		l.light_color = Color("ffd98a"); l.omni_range = 5.0; l.light_energy = 1.3
		l.distance_fade_enabled = true; l.distance_fade_begin = 50.0; l.distance_fade_length = 12.0
		add_child(l)
	func _process(dt: float) -> void:
		age += dt
		if pris: return
		p.position.y = 0.12 * sin(age * 1.8)
		var c: Vector3 = monde.cam.global_position - global_position
		p.rotation.y = lerp_angle(p.rotation.y, atan2(c.x, c.z) - global_rotation.y, 1.0 - exp(-3.0 * dt))
		if fmod(age, 0.5) < dt: Formes.particules(monde.lieu, global_position + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.5), 0), Color("ffe9a8"), 1, 0.8, 0.07, 1.0)
	func _physics_process(_dt: float) -> void:
		if pris or monde.occupe or monde.heros.global_position.distance_to(global_position - Vector3.UP * 0.6) > 1.45: return
		pris = true
		Nuit.tombee(monde, id)
		var h: Heros = monde.heros
		var t := create_tween()
		t.tween_property(self, "global_position", h.global_position + Vector3.UP * 2.3, 0.35).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(p, "rotation:y", p.rotation.y + TAU * 2.0, 0.9)
		t.tween_property(p, "scale", Vector3.ZERO, 0.35).set_ease(Tween.EASE_IN)
		t.tween_callback(queue_free)

# ---------------------------------------------------------------- les neuf lampes : trois s'éteignent pour chaque étoile au plafond
class Lampes extends Node3D:
	var monde
	var pts: Array
	var verres := []                                             # [verre, matière, allumée (0 à 1)]
	var feux := []
	var age := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w; pts = o["pts"]
	func _ready() -> void:
		var pied := Formes.matiere(Color("8a5fb0"))
		for i in pts.size():
			var n := Formes.noeud(self, Vector3(pts[i][0], pts[i][1], pts[i][2]))
			var h: float = [0.34, 1.15, 0.52, 0.86, 0.60, 0.34, 0.30, 0.95, 0.28][i]
			Formes.pose(n, Formes.tour([Vector2(0.20, 0.0), Vector2(0.19, 0.05), Vector2(0.06, 0.09), Vector2(0.042, h * 0.6), Vector2(0.05, h)], 18), pied)
			var m := Formes.matiere(Color([ "ffdf94", "ffd07a", "ffe7ae"][i % 3]), 0.75)
			var v := Formes.pose(n, Formes.boule(0.19, 16), m, Vector3(0, h + 0.15, 0), Vector3(1, 1.12, 1))
			v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			verres.append([v, m, 1.0 if vive(i) else 0.0])
		for k in 3:                                              # une vraie lumière pour chaque groupe de trois
			var c := Vector3.ZERO
			for i in pts.size(): if i % 3 == k: c += Vector3(pts[i][0], pts[i][1] + 0.7, pts[i][2]) / 3.0
			var l := OmniLight3D.new()
			l.light_color = Color("ffd98a"); l.omni_range = 7.5
			l.position = c.lerp(Vector3(0, 1.6, 1.0), 0.25)
			add_child(l)
			feux.append(l)
	func vive(i: int) -> bool: return not Jeu.fait("nuit_ouverte") and i % 3 >= Observatoire.pendues()
	func _process(dt: float) -> void:
		age += dt
		for i in verres.size():
			var x: Array = verres[i]
			var but := 1.0 if vive(i) else 0.0
			if x[2] > 0.5 and but < 0.5 and x[2] == 1.0: Jeu.son("tic", 0.8 + 0.05 * i, 0.8)
			x[2] = move_toward(x[2], but, dt * (1.6 - 0.12 * i))
			x[1].set_shader_parameter("lueur", 0.05 + x[2] * (0.70 + 0.06 * sin(age * 7.0 + i * 2.1)))
			x[0].scale = Vector3(1, 1.12, 1) * (0.94 + 0.06 * x[2])
		for k in 3: feux[k].light_energy = verres[k][2] * 1.5

# ---------------------------------------------------------------- les trois crochets, et ce qu'on y pend
class Plafond extends Node3D:
	var monde
	var pts: Array
	var n := []
	var age := 0.0
	func _init(w, o: Dictionary) -> void:
		monde = w; pts = o["pts"]
	func _ready() -> void:
		for i in 3:
			var c := Formes.noeud(self, Vector3(pts[i][0], pts[i][1], pts[i][2]))
			var haut := Observatoire.sous_la_coupole(c.position) - c.position.y
			Formes.pose(c, Formes.cylindre(0.012, 0.012, haut - 0.35, 6), Formes.matiere(Color("f7ecd0")), Vector3(0, 0.35 + (haut - 0.35) / 2.0, 0))
			Formes.pose(c, Formes.boule(0.05, 10), Formes.matiere(Color("e6b23c"), 0.1), Vector3(0, 0.36, 0))
			n.append(c)
			if Jeu.fait("pendue_" + LIEUX[i]): met(i)
	func ou(i: int) -> Vector3: return n[i].global_position
	func met(i: int) -> void:
		var p := Poupee.new()
		p.taille = 0.46
		n[i].add_child(p)
		p.position.y = -0.02
		p.dort = Jeu.fait("mouchette_part") and Jeu.fait("nuit_ouverte") and i > 0      # (une seule reste éveillée)
		var l := OmniLight3D.new()
		l.light_color = Color("ffe3a0"); l.omni_range = 6.5; l.light_energy = 0.35 if p.dort else 1.15
		p.add_child(l)
	func _process(dt: float) -> void:
		age += dt
		for i in 3:
			var p: Vector3 = n[i].position
			n[i].rotation.y = 0.5 * sin(age * 0.35 + i * 2.0) + atan2(-p.x, 5.0 - p.z)
			n[i].position.y = float(pts[i][1]) + 0.04 * sin(age * 0.9 + i)

static func sous_la_coupole(p: Vector3) -> float: return 4.4 + 4.6 * sqrt(maxf(0.0, 1.0 - (p.x * p.x + p.z * p.z) / (6.4 * 6.4)))

# ---------------------------------------------------------------- le tableau tourné contre le mur
class Tourne extends Node3D:
	var monde
	var o: Dictionary
	var pivot: Node3D
	var toile: Node3D
	func _init(w, d: Dictionary) -> void:
		monde = w; o = d
	func _ready() -> void:
		var l: float = o["l"]; var h: float = o["h"]; var y: float = o["centre"]
		pivot = Formes.noeud(self, Vector3(0, y, 0.05))
		var bois := Formes.matiere(Color("b98a5e")); var toile_ := Formes.matiere(Color("e8d8b8")); var or_ := Formes.matiere(Color("e0a92e"))
		Formes.pose(pivot, Formes.boite(Vector3(l, h, 0.03)), toile_, Vector3(0, 0, 0.0))
		for s in [-1, 1]:                                        # l'envers : le châssis, une croix de bois, et une étiquette
			Formes.pose(pivot, Formes.boite(Vector3(0.13, h + 0.10, 0.09)), or_, Vector3(s * (l / 2 + 0.03), 0, -0.01))
			Formes.pose(pivot, Formes.boite(Vector3(l + 0.16, 0.13, 0.09)), or_, Vector3(0, s * (h / 2 + 0.03), -0.01))
			Formes.pose(pivot, Formes.boite(Vector3(0.10, h - 0.10, 0.05)), bois, Vector3(s * (l / 2 - 0.09), 0, 0.03))
			Formes.pose(pivot, Formes.boite(Vector3(l - 0.10, 0.10, 0.05)), bois, Vector3(0, s * (h / 2 - 0.09), 0.03))
		Formes.pose(pivot, Formes.boite(Vector3(0.09, h - 0.1, 0.045)), bois, Vector3(0, 0, 0.03))
		Formes.pose(pivot, Formes.boite(Vector3(l - 0.1, 0.09, 0.045)), bois, Vector3(0, 0, 0.032))
		Formes.pose(pivot, Formes.boite(Vector3(0.42, 0.24, 0.012)), Formes.matiere(Color("fffaf0")), Vector3(-l * 0.25, h * 0.22, 0.02), Vector3.ONE, Vector3(0, 0, 0.06))
		if Jeu.fait("nuit_ouverte"): ouvre()
	func ouvre() -> void:                                        # à l'endroit : une vraie toile, où l'on peut sauter
		pivot.rotation.y = PI
		toile = Objets.Toile.new(monde, o)
		add_child(toile)
	func retourne() -> void:
		Jeu.son("retourne")
		var t := create_tween()
		var d := 0.05 if Jeu.vite else 1.0
		t.tween_property(pivot, "position:z", 1.05, 0.5 * d).set_trans(Tween.TRANS_SINE)
		t.tween_property(pivot, "rotation:y", PI, 1.5 * d).set_trans(Tween.TRANS_SINE)
		var m := Objets.Toile._toile(pivot, o["vers"], o["l"], o["h"])
		m.set_shader_parameter("rides", 0.0)
		pivot.get_child(pivot.get_child_count() - 1).rotation.y = PI
		pivot.get_child(pivot.get_child_count() - 1).position.z = -0.03
		t.tween_property(pivot, "position:z", 0.05, 0.5 * d).set_trans(Tween.TRANS_SINE)
		await t.finished
		ouvre()
	func _physics_process(_dt: float) -> void:
		if toile or monde.occupe or monde.histoire.scene: return
		var d := to_local(monde.heros.global_position)
		if absf(d.x) > 1.4 or d.z > 1.9 or d.z < 0.0: return
		monde.ui.invite(self, "regarder")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): Nuit.tableau(monde)

# ---------------------------------------------------------------- là où dort Mouchette : un tiroir, un coussin
class Lit extends Node3D:
	var monde
	var ou_: Vector3
	func _init(w, o: Dictionary) -> void:
		monde = w; ou_ = Vector3(o["pos_"][0], o["pos_"][1], o["pos_"][2])
	func _ready() -> void:
		if not Jeu.fait("mouchette_part") or not Jeu.fait("nuit_ouverte"): return
		var n := Formes.noeud(self, ou_)
		n.rotation.y = atan2(-ou_.x, -ou_.z)
		Formes.pose(n, Formes.boule(0.40, 20), Formes.matiere(Color("f4a3c0")), Vector3(0, 0.08, 0), Vector3(1.25, 0.32, 1.0))
		Formes.pose(n, Formes.boule(0.30, 18), Formes.matiere(Color("ffd9e6")), Vector3(0, 0.16, 0), Vector3(1.1, 0.24, 0.95))
		var m := ObjetsN.Mouchette.new()
		m.monde = monde; m.etat = "dort"; m.humeur = "dort"
		m.position = Vector3(0, 0.26, 0)
		m.scale = Vector3.ONE * 0.72
		n.add_child(m)
	func _physics_process(_dt: float) -> void:
		if get_child_count() == 0 or monde.occupe or monde.histoire.scene: return
		var d: Vector3 = monde.heros.global_position - ou_
		if Vector2(d.x, d.z).length() > 1.9: return
		monde.ui.invite(get_child(0), "regarder")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): Nuit.dodo(monde)

class Oculaire extends Node3D:                                   # le télescope
	var monde
	func _init(w, _o: Dictionary) -> void: monde = w
	func _physics_process(_dt: float) -> void:
		var d := to_local(monde.heros.global_position)
		if absf(d.x) > 1.1 or absf(d.z) > 1.0 or absf(d.y) > 1.2 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, "regarder dans le télescope")
		if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): Nuit.telescope(monde)
