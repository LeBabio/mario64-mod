class_name ObjetsV
# Le violet : les ombres, ce qui est caché ; et tout ce qu'on trouve derrière la toile et dans le rêve.

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"rideau": return Rideau.new(monde, o)
		"grille": return Grille.new(monde, o)
		"ombre": return Silhouette.new(monde, o)
		"projecteur": return Projecteur.new(monde, o)
		"levier": return Levier.new(monde, o)
		"cintre": return Cintre.new(monde, o)
		"mot": return Mot.new(monde, o)
		"lit": return Lit.new(monde, o)
		"mouton": return Mouton.new(monde, o)
		"coussin": return Coussin.new(monde, o)
		"constellation": return Constellation.new(monde, o)
		"cauchemar": return Cauchemar.new(monde, o)
		"silhouette": return Garance2.new(monde, o)
		"petite": return Petite.new(monde, o)
	return null

static func violet(monde) -> bool:             # Ocre a-t-il le violet au bout du pinceau ?
	return Jeu.fait("nuit") and Jeu.partie["pigments"].has("violet") and monde.heros.couleur == "violet"

static func _vive(c: Color, lueur := 0.0, contour := true) -> ShaderMaterial:
	var m := Formes.matiere(c, lueur, contour)
	m.set_shader_parameter("vivant", 1.0)
	return m

static func _claire(c: Color, additif := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additif else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = true
	m.albedo_color = c
	m.render_priority = 101
	return m

# ---------------------------------------------------------------- ce que l'ombre d'Ocre traverse : les rideaux par-dessous, les grilles entre les barreaux
class Passable extends StaticBody3D:
	static var dit := {}                       # un conseil par lieu
	var monde
	var o: Dictionary
	var mot_sans := ""
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		add_to_group("passables")
		bati()
	func bati() -> void: pass
	func boite(t: Vector3, p: Vector3) -> void:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = t
		c.shape = b
		c.position = p
		add_child(c)
	func pres(_q: Vector3) -> bool: return false
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		if h.etat not in [Heros.E.SOL, Heros.E.BAS] or monde.histoire.scene or not Jeu.fait("nuit"): return
		if not pres(to_local(h.global_position)): return
		if not Jeu.partie["pigments"].has("violet"):
			if not dit.has(monde.nom + mot_sans):
				dit[monde.nom + mot_sans] = 1
				Jeu.message.emit(mot_sans, 3.0)
		elif h.couleur != "violet": monde.ui.invite_mur(global_position + Vector3.UP * 1.4, "passer au violet")
		else: Jeu.message.emit("%s (tenir) : devenir une ombre" % Jeu.touche("bas"), 0.3)

class Rideau extends Passable:
	var l := 4.0
	var h := 4.0
	func bati() -> void:
		l = float(o["l"]); h = float(o["h"])
		mot_sans = "Il y a un jour sous le rideau. Il faudrait être plat comme une ombre..."
		boite(Vector3(l, h, 0.3), Vector3(0, h / 2, 0))
		var c := Color(o.get("teinte", "7a4a9e"))
		Formes.pose(self, _tissu(l, h, 0.30, c), _etoffe())
		var or_ := Formes.matiere(Color("e0a92e"))
		Formes.pose(self, Formes.cylindre(0.08, 0.08, l + 0.5, 10), or_, Vector3(0, h, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		for s in [-1, 1]: Formes.pose(self, Formes.boule(0.17, 12), or_, Vector3(s * (l / 2 + 0.28), h, 0))
	static var _mat: ShaderMaterial
	static func _etoffe() -> ShaderMaterial:
		if _mat == null:
			_mat = Formes.matiere(Color.WHITE, 0.0, false).duplicate()
			_mat.set_shader_parameter("par_sommet", true)
		return _mat
	# une étoffe plissée, vue des deux côtés
	static func _tissu(l_: float, h_: float, bas: float, c: Color) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := maxi(12, int(l_ * 9))
		var ny := 6
		var ks := [0.0, 0.045, 0.046, 0.25, 0.5, 0.75, 1.0]                  # (l'ourlet doré, puis l'étoffe)
		for f in [1.0, -1.0]:
			for j in ny + 1:
				for i in nx + 1:
					var u := float(i) / nx; var k: float = ks[j]
					var x := (u - 0.5) * l_
					var pli := sin(x * 8.0 + 0.7 * sin(x * 1.7)) * (0.07 + 0.09 * (1.0 - k)) + 0.05 * sin(x * 2.1 + 3.0 * k)
					var y := bas + (h_ - bas) * k + (0.05 * sin(x * 8.0) if j == 0 else 0.0)
					st.set_color(c.darkened(0.30 - 0.30 * clampf(0.5 + pli * 4.0 * f, 0.0, 1.0)) if j > 1 else Color("e0a92e"))
					st.set_smooth_group(0)
					st.add_vertex(Vector3(x, y, pli + 0.012 * f))
		for f in 2:
			var d := f * (nx + 1) * (ny + 1)
			for j in ny:
				for i in nx:
					var a := d + j * (nx + 1) + i
					var q := [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]
					if f == 0: q.reverse()
					for z in q: st.add_index(z)
		st.generate_normals()
		return st.commit()
	func pres(q: Vector3) -> bool: return absf(q.x) < l / 2 and absf(q.z) < 1.8 and absf(q.y) < 1.0

class Grille extends Passable:
	var l := 3.0
	var h := 3.0
	func bati() -> void:
		l = float(o["l"]); h = float(o["h"])
		var fer := Formes.matiere(Color("6a6478"))
		if o.get("plat", false):
			mot_sans = "Une grille. On voit le jour, en dessous..."
			boite(Vector3(l, 0.24, h), Vector3(0, -0.12, 0))
			for i in int(l / 0.42) + 1: Formes.pose(self, Formes.cylindre(0.055, 0.055, h, 8), fer, Vector3(-l / 2 + i * l / int(l / 0.42), -0.06, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for i in 4: Formes.pose(self, Formes.boite(Vector3(l, 0.08, 0.13)), fer, Vector3(0, -0.10, -h / 2 + h * i / 3.0))
		else:
			mot_sans = "Des barreaux. Trop serrés pour passer..."
			boite(Vector3(l, h, 0.24), Vector3(0, h / 2, 0))
			for i in int(l / 0.45) + 1: Formes.pose(self, Formes.cylindre(0.06, 0.06, h, 8), fer, Vector3(-l / 2 + i * l / int(l / 0.45), h / 2, 0))
			for y in [0.12, h * 0.5, h - 0.1]: Formes.pose(self, Formes.boite(Vector3(l + 0.1, 0.12, 0.16)), fer, Vector3(0, y, 0))
	func pres(q: Vector3) -> bool:
		if o.get("plat", false): return absf(q.x) < l / 2 and absf(q.z) < h / 2 and absf(q.y) < 0.6
		return absf(q.x) < l / 2 and absf(q.z) < 1.8 and absf(q.y) < 1.0

# ---------------------------------------------------------------- une ombre : solide seulement avec du violet au bout du pinceau
class Silhouette extends StaticBody3D:
	static var _aide := false
	var monde
	var o: Dictionary
	var mat := ShaderMaterial.new()
	var forme := CollisionShape3D.new()
	var k := 0.0
	var a0 := Vector3.ZERO
	var t := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("ombres")
		collision_layer = 1
		collision_mask = 0
		a0 = position
		var r := float(o.get("r", 1.5))
		mat.shader = preload("res://shaders/silhouette.gdshader")
		mat.render_priority = 101
		mat.set_shader_parameter("rayon", r)
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * (r * 2.0 + 0.6)
		Formes.pose(self, q, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dessous := mat.duplicate()
		dessous.set_shader_parameter("dessous", 1.0)
		var n := Formes.pose(self, Formes.tour([Vector2(r * 0.55, -0.34), Vector2(r * 0.86, -0.18), Vector2(r * 0.97, 0.0)], 26), dessous)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		set_meta("dessous", dessous)
		var c := CylinderShape3D.new()
		c.radius = r; c.height = 0.24
		forme.shape = c
		forme.position.y = -0.12
		forme.disabled = true
		add_child(forme)
	func _physics_process(dt: float) -> void:
		var on := ObjetsV.violet(monde)
		if on == forme.disabled: forme.disabled = not on
		k = move_toward(k, 1.0 if on else 0.0, dt * 6.0)
		mat.set_shader_parameter("force", k)
		get_meta("dessous").set_shader_parameter("force", k)
		if not on and not _aide and Jeu.partie["pigments"].has("violet") and not monde.histoire.scene and (monde.heros.global_position - global_position).length() < 7.0:
			_aide = true
			Jeu.message.emit("Une ombre... Avec le violet au bout du pinceau, elle doit porter (%s : changer de couleur)" % Jeu.touche("couleur"), 4.5)

# ---------------------------------------------------------------- le projecteur : du jaune, et il éclaire la scène
class Projecteur extends ObjetsC.Peignable:
	var tete: Node3D
	var rayon: Node3D
	func construit() -> void:
		couleur = "jaune"
		portee = 2.4
		add_to_group("projecteurs")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var b := CylinderShape3D.new()
		b.radius = 0.55; b.height = 1.9
		c.shape = b
		c.position.y = 0.95
		add_child(c)
		var fer := Formes.matiere(Color("5a5470")); var or_ := Formes.matiere(Color("d9a23a"))
		for i in 3:
			var a := TAU * i / 3 + 0.5
			Formes.pose(self, Formes.cylindre(0.06, 0.05, 1.5, 8), fer, Vector3(cos(a) * 0.32, 0.66, sin(a) * 0.32), Vector3.ONE, Vector3(sin(a) * 0.42, 0, -cos(a) * 0.42).rotated(Vector3.UP, 0))
		Formes.pose(self, Formes.cylindre(0.07, 0.07, 0.5, 8), fer, Vector3(0, 1.5, 0))
		tete = Formes.noeud(self, Vector3(0, 1.95, 0))
		Formes.pose(tete, Formes.tour([Vector2(0, -0.62), Vector2(0.34, -0.58), Vector2(0.44, -0.3), Vector2(0.46, 0.35), Vector2(0.60, 0.62), Vector2(0.52, 0.62), Vector2(0.40, 0.34), Vector2(0, 0.30)], 22), or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		var v := Vector3(o["vise"][0], o["vise"][1], o["vise"][2])
		var d := v - (global_position + Vector3(0, 1.95, 0))
		tete.global_basis = Basis.looking_at(-d)                         # (la gueule est vers +z)
		rayon = Formes.noeud(tete)
		var verre := Formes.pose(rayon, Formes.boule(0.40, 16), _vive_(Color("ffe9a0"), 1.4), Vector3(0, 0, 0.36), Vector3(1, 1, 0.35))
		verre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lg := d.length()
		var cone := Formes.pose(rayon, Formes.cylindre(0.45, 2.9, lg, 28), null, Vector3(0, 0, 0.5 + lg / 2), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/faisceau.gdshader")
		m.render_priority = 101
		cone.material_override = m
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = Color("ffe0a0"); l.light_energy = 2.2; l.omni_range = 7.0
		l.position = Vector3(0, 0, 1.2)
		rayon.add_child(l)
		rayon.visible = false
	func allume() -> bool: return vif
	func _vive_(c: Color, l: float) -> ShaderMaterial: return ObjetsV._vive(c, l, false)
	func consigne() -> String: return "allumer"
	func eveil(vite: bool) -> void:
		rayon.visible = true
		if vite: return
		Jeu.son("projecteur")
		monde.histoire.projecteur.call_deferred()

# ---------------------------------------------------------------- les cintres : un levier fait descendre un décor suspendu
class Levier extends Node3D:
	var monde
	var o: Dictionary
	var rayon := 0.8
	var bras: Node3D
	var tire := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func cle() -> String: return "levier_%s_%d" % [monde.chez(o), int(o["id"])]
	func _ready() -> void:
		add_to_group("frappable")
		var bois := Formes.matiere(Color("8a5a36")); var or_ := Formes.matiere(Color("e0a92e"))
		Formes.pose(self, Formes.tour([Vector2(0, 0), Vector2(0.55, 0), Vector2(0.5, 0.18), Vector2(0.24, 0.26), Vector2(0.20, 0.85), Vector2(0, 0.9)], 16), bois)
		bras = Formes.noeud(self, Vector3(0, 0.8, 0))
		Formes.pose(bras, Formes.gelule(0.08, 1.2), or_, Vector3(0, 0.55, 0))
		Formes.pose(bras, Formes.boule(0.20, 14), Formes.matiere(Color(["f2b63c", "a9b8e8", "f7ecd6"][int(o["id"]) % 3])), Vector3(0, 1.2, 0))
		tire = Jeu.fait(cle())
		bras.rotation.z = -0.8 if tire else 0.8
	func frappe(_genre: String, _h) -> void:
		if tire: return
		tire = true
		Jeu.faire(cle())
		Jeu.son("levier")
		create_tween().tween_property(bras, "rotation:z", -0.8, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for c in get_tree().get_nodes_in_group("cintres"): if int(c.o["id"]) == int(o["id"]): c.descend()

class Cintre extends AnimatableBody3D:
	var monde
	var o: Dictionary
	var y0 := 0.0
	var cordes: Node3D
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("cintres")
		sync_to_physics = false
		collision_layer = 1
		collision_mask = 0
		y0 = position.y
		var r: float = o.get("r", 1.7)
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = r; k.height = 0.4
		c.shape = k
		c.position.y = -0.2
		add_child(c)
		var forme: String = o["forme"]
		var t := Formes.matiere(Color({"soleil": "f6bf3a", "lune": "a9b8e8", "nuage": "f7f0e2"}[forme]))
		Formes.pose(self, Formes.tour([Vector2(0, -0.4), Vector2(r * 0.96, -0.38), Vector2(r, -0.2), Vector2(r * 0.96, 0.0), Vector2(0, 0.0)], 30), t)
		if forme == "soleil":
			for i in 10:
				var a := TAU * i / 10
				Formes.pose(self, Formes.cylindre(0.34, 0.0, 0.8, 8), Formes.matiere(Color("ef8f36")), Vector3(cos(a), 0, sin(a)) * (r + 0.35) + Vector3(0, -0.2, 0), Vector3(1, 1, 0.5), Vector3(0, -a, -PI / 2))
		elif forme == "lune":
			for q in [[0.5, 0.4, 0.30], [-0.6, -0.2, 0.42], [0.2, -0.8, 0.22]]: Formes.pose(self, Formes.cylindre(q[2], q[2], 0.03, 16), Formes.matiere(Color("8d9cd4"), 0.0, false), Vector3(q[0], 0.01, q[1]))
		else:
			for i in 7:
				var a := TAU * i / 7
				Formes.pose(self, Formes.boule(r * 0.48, 14), t, Vector3(cos(a) * r * 0.78, -0.30, sin(a) * r * 0.78), Vector3(1, 0.55, 1))
		cordes = Formes.noeud(self)
		for i in 3:
			var a := TAU * i / 3 + 0.4
			Formes.pose(cordes, Formes.cylindre(0.035, 0.035, 26.0, 6), Formes.matiere(Color("d8b98a")), Vector3(cos(a) * r * 0.86, 13.0, sin(a) * r * 0.86))
		position.y = y0 if Jeu.fait("levier_%s_%d" % [monde.nom, int(o["id"])]) else y0 + float(o["haut"])
	func descend() -> void:
		Jeu.son("engrenage", 0.8)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "position:y", y0, 0.05 if Jeu.vite else 2.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		monde.histoire.decor_descendu.call_deferred()

# ---------------------------------------------------------------- les mots cachés : l'écriture de Garance, qu'on ne voit qu'avec le violet
class Mot extends Node3D:
	var monde
	var o: Dictionary
	var mat := ShaderMaterial.new()
	var k := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func cle() -> String: return "mot_%s_%d" % [monde.chez(o), int(o["id"])]
	func _ready() -> void:
		mat.shader = preload("res://shaders/mots.gdshader")
		mat.render_priority = 101
		mat.set_shader_parameter("graine", float(o["id"]) * 3.7)
		var q := QuadMesh.new()
		q.size = Vector2(2.4, 1.6)
		Formes.pose(self, q, mat, Vector3(0, 1.5, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _physics_process(dt: float) -> void:
		var on := ObjetsV.violet(monde)
		k = move_toward(k, 1.0 if on else 0.0, dt * 3.0)
		mat.set_shader_parameter("force", k)
		mat.set_shader_parameter("lu", 1.0 if Jeu.fait(cle()) else 0.0)
		if not on or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var q := to_local(h.global_position)
		if absf(q.x) < 1.7 and q.z > -0.4 and q.z < 2.4 and absf(q.y) < 1.4:
			monde.ui.invite(self, "lire")
			if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.mot(int(o["id"]), cle())

# ---------------------------------------------------------------- un lit : la porte du rêve
class Lit extends Node3D:
	var monde
	var o: Dictionary
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _physics_process(_dt: float) -> void:
		if monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if Vector2(d.x, d.z).length() < float(o.get("portee", 2.6)) and absf(d.y) < 1.6:
			monde.ui.invite(self, o["verbe"])
			if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.lit(o)

# ---------------------------------------------------------------- les moutons du rêve : des nuages sur lesquels on rebondit, et qu'on compte
class Mouton extends Node3D:
	const BUT := 7
	static var suite := []                     # les moutons touchés sans reposer le pied par terre
	var monde
	var o: Dictionary
	var corps: Node3D
	var a0 := Vector3.ZERO
	var t := 0.0
	var tasse := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("moutons")
		a0 = position
		t = float(o["id"]) * 1.7
		corps = Formes.noeud(self)
		var laine := ObjetsV._vive(Color("fbf4ea"), 0.12); var noir := ObjetsV._vive(Color("4a3a66"), 0.0, false)
		Formes.pose(corps, Formes.boule(0.95, 20), laine, Vector3(0, 0, 0), Vector3(1.15, 0.80, 1.35))
		for i in 11:
			var a := TAU * i / 11
			Formes.pose(corps, Formes.boule(0.46, 12), laine, Vector3(cos(a) * 0.86, 0.10 + 0.22 * sin(i * 2.4), sin(a) * 1.06))
		for i in 5:
			var a := TAU * i / 5
			Formes.pose(corps, Formes.boule(0.44, 12), laine, Vector3(cos(a) * 0.45, 0.55, sin(a) * 0.55))
		var tete := Formes.noeud(corps, Vector3(0, 0.25, 1.45))
		Formes.pose(tete, Formes.boule(0.40, 16), ObjetsV._vive(Color("6b5a8c")), Vector3.ZERO, Vector3(0.85, 1.0, 1.0))
		Formes.pose(tete, Formes.boule(0.30, 12), laine, Vector3(0, 0.34, -0.08))
		for s in [-1, 1]:
			Formes.pose(tete, Formes.boule(0.20, 10), ObjetsV._vive(Color("6b5a8c")), Vector3(s * 0.42, 0.10, -0.05), Vector3(1.3, 0.5, 0.7), Vector3(0, 0, -s * 0.5))
			Formes.pose(tete, Formes.gelule(0.022, 0.17), noir, Vector3(s * 0.15, 0.06, 0.38), Vector3.ONE, Vector3(0, 0, PI / 2 - s * 0.2))         # il dort
			for z in [-0.6, 0.6]: Formes.pose(corps, Formes.gelule(0.11, 0.6), noir, Vector3(s * 0.45, -0.78, z))
	func _physics_process(dt: float) -> void:
		t += dt
		var d := Vector3(o.get("vers", [0, 0, 0])[0], o.get("vers", [0, 0, 0])[1], o.get("vers", [0, 0, 0])[2])
		position = a0 + d * (0.5 - 0.5 * cos(t * TAU / float(o.get("duree", 9.0)))) + Vector3(0, 0.18 * sin(t * 1.3), 0)
		tasse = move_toward(tasse, 0.0, dt * 2.4)
		corps.scale = Vector3(1.0 + 0.25 * tasse, 1.0 - 0.45 * tasse * absf(cos(tasse * 8.0)), 1.0 + 0.25 * tasse)
		var h: Heros = monde.heros
		if suite.size() > 0 and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.CORNICHE, Heros.E.NAGE]:
			if suite.size() > 1 and not Jeu.fait("moutons"): Jeu.message.emit("%d moutons... et pied à terre ! On recommence." % suite.size(), 1.8)
			suite.clear()
		var q := h.global_position - global_position
		if Vector2(q.x, q.z).length() < 1.75 and q.y > 0.1 and q.y < 1.25 and h.vy <= 0.5 and h.etat in [Heros.E.AIR, Heros.E.PILON, Heros.E.AVION]:
			h.vh *= 0.55
			h.global_position.y = global_position.y + 1.25
			h.etat = Heros.E.AIR
			h.rebondir(float(o.get("force", 17.0)) * 0.894)
			tasse = 1.0
			Jeu.son("mouton", randf_range(0.9, 1.15))
			var id := int(o["id"])
			if not suite.has(id): suite.append(id)
			if not Jeu.fait("moutons"):
				Jeu.message.emit(["Un mouton", "Deux moutons", "Trois moutons", "Quatre moutons...", "Cinq moutons...", "Six moutons...", "Sept moutons !"][mini(6, suite.size() - 1)], 1.6)
				if suite.size() >= BUT:
					Jeu.faire("moutons")
					Jeu.son("carillon")

class Coussin extends Node3D:                  # un gros oreiller : il renvoie
	var monde
	var o: Dictionary
	var m: MeshInstance3D
	var tasse := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		var r: float = o.get("r", 1.6)
		m = Formes.pose(self, Formes.boule(r, 28), ObjetsV._vive(Color(o.get("teinte", "f2a7c3"))), Vector3(0, 0.35, 0), Vector3(1.0, 0.42, 1.0))
		Formes.pose(m, Formes.boule(0.16, 10), ObjetsV._vive(Color("f4d27a")), Vector3(0, r, 0), Vector3(1, 1.6, 1))
	func _physics_process(dt: float) -> void:
		tasse = move_toward(tasse, 0.0, dt * 2.6)
		m.scale.y = 0.42 * (1.0 - 0.55 * tasse * absf(cos(tasse * 8.0)))
		var h: Heros = monde.heros
		var q := h.global_position - global_position
		if Vector2(q.x, q.z).length() < float(o.get("r", 1.6)) * 0.95 and q.y > -0.1 and q.y < 1.1 and h.vy <= 0.5 and h.etat in [Heros.E.AIR, Heros.E.SOL, Heros.E.PILON, Heros.E.AVION, Heros.E.GLISSE]:
			h.vh *= 0.6
			h.global_position.y = global_position.y + 1.1
			h.etat = Heros.E.AIR
			h.rebondir(float(o.get("force", 22.0)) * 0.894)
			tasse = 1.0
			Jeu.son("mouton", 0.7, 0.6)

# ---------------------------------------------------------------- la constellation : relier les étoiles avant qu'elles ne s'éteignent
class Constellation extends Node3D:
	var monde
	var o: Dictionary
	var pts: Array[Vector3] = []
	var astres: Array[Node3D] = []
	var traits: Array[Node3D] = []
	var n := 0
	var reste := 0.0
	var fini := false
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("constellations")
		fini = Jeu.fait("constellation")
		for p in monde.infos["chemins"]["constellation"]: pts.append(Vector3(p[0], p[1], p[2]))
		for i in pts.size():
			var a := Formes.noeud(self)
			a.global_position = pts[i]
			var st := []
			for k in 11: st.append(Vector2(cos(TAU * k / 10 - PI / 2), sin(TAU * k / 10 - PI / 2)) * (0.62 if k % 2 == 0 else 0.28))
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			for k in 10:
				for z in [0.16, -0.16]:
					for v in ([Vector3(0, 0, z), Vector3(st[k].x, -st[k].y, 0), Vector3(st[k + 1].x, -st[k + 1].y, 0)] if z > 0 else [Vector3(0, 0, z), Vector3(st[k + 1].x, -st[k + 1].y, 0), Vector3(st[k].x, -st[k].y, 0)]): s.add_vertex(v)
			s.generate_normals()
			Formes.pose(a, s.commit(), ObjetsV._vive(Color("ffe48a"), 0.5))
			astres.append(a)
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			var t := Formes.pose(self, Formes.cylindre(0.05, 0.05, d.length(), 6), ObjetsV._claire(Color(1.0, 0.95, 0.7, 0.7)))
			t.global_position = (pts[i] + pts[i + 1]) / 2
			t.global_basis = Basis(Quaternion(Vector3.UP, d.normalized()))
			t.visible = fini
			traits.append(t)
	func _physics_process(dt: float) -> void:
		for i in astres.size():
			astres[i].rotate_y(dt * 1.4)
			var vue := 1.0 if fini or i < n else (1.35 + 0.2 * sin(Time.get_ticks_msec() * 0.008) if i == n else 0.55)
			astres[i].scale = astres[i].scale.lerp(Vector3.ONE * vue, 1.0 - exp(-8.0 * dt))
		if fini or monde.histoire.scene: return
		if n > 0:
			reste -= dt
			if reste <= 0.0:
				n = 0
				for t in traits: t.visible = false
				Jeu.son("menu", 0.5)
				Jeu.message.emit("Les étoiles s'éteignent... Reviens à la première.", 2.5)
				return
		var d: Vector3 = monde.heros.global_position + Vector3.UP * 0.8 - pts[n]
		if d.length() < 2.0:
			if n > 0: traits[n - 1].visible = true
			n += 1
			reste = float(o.get("duree", 7.0)) * Jeu.large()
			Jeu.son("vermillon", 0.9 + 0.09 * n)
			Formes.particules(monde.lieu, pts[n - 1], Color("ffe48a"), 16, 5.0)
			if n == 1: Jeu.message.emit("Relie les étoiles, avant qu'elles ne s'éteignent !", 2.5)
			else: Jeu.message.emit("%d / %d" % [n, pts.size()], 1.0)
			if n == pts.size():
				fini = true
				Jeu.faire("constellation")
				Jeu.son("carillon")

# ---------------------------------------------------------------- le cauchemar : une gomme énorme, qui efface le chemin derrière elle
class Cauchemar extends Node3D:
	var monde
	var o: Dictionary
	var pts: Array[Vector3] = []
	var dalles: Array[StaticBody3D] = []
	var gomme: Node3D
	var peau: Corps
	var s := 0.0
	var mode := "dort"
	var t := 0.0
	var pas_ := 0.0
	func _init(w, d: Dictionary) -> void:
		monde = w
		o = d
	func _ready() -> void:
		add_to_group("cauchemar")
		for p in monde.infos["chemins"]["cauchemar"]: pts.append(Vector3(p[0], p[1], p[2]))
		var mats := [ObjetsV._vive(Color("e8dcf6")), ObjetsV._vive(Color("cdb8ec"))]
		for i in pts.size():
			if i in o["trous"].map(func(x): return int(x)): continue
			var b := StaticBody3D.new()
			b.collision_layer = 1; b.collision_mask = 0
			var c := CollisionShape3D.new()
			var q := BoxShape3D.new()
			q.size = Vector3(4.4, 0.5, 2.15)
			c.shape = q
			c.position.y = -0.25
			b.add_child(c)
			Formes.pose(b, Formes.boite(Vector3(4.4, 0.5, 2.0)), mats[i % 2], Vector3(0, -0.25, 0))
			add_child(b)
			b.global_position = pts[i]
			var d := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(0, i - 1)]
			b.global_rotation.y = atan2(d.x, d.z)
			b.set_meta("i", i)
			dalles.append(b)
		gomme = Formes.noeud(self)
		peau = Corps.new("gomme", true)
		gomme.add_child(peau)
		peau.scale = Vector3.ONE * 2.9
		_range()
	func _range() -> void:
		mode = "dort"
		s = -3.4
		t = 0.0
		for b in dalles:
			b.visible = true
			b.collision_layer = 1
			b.scale = Vector3.ONE
		_place()
	func _place() -> void:
		var i := clampf(s, 0.0, pts.size() - 1.001)
		var a := pts[int(i)]; var b := pts[int(i) + 1]
		var d := (b - a).normalized()
		gomme.global_position = a.lerp(b, i - floorf(i)) + d * minf(0.0, s) * a.distance_to(b)
		gomme.global_rotation.y = lerp_angle(gomme.global_rotation.y, atan2(d.x, d.z), 0.2)
	func avance() -> float:                    # où en est Ocre sur le chemin (en dalles)
		var m := 0; var best := INF
		for i in pts.size():
			var d := pts[i].distance_squared_to(monde.heros.global_position)
			if d < best: best = d; m = i
		return m if best < 30.0 else -1.0
	func _physics_process(dt: float) -> void:
		var h: Heros = monde.heros
		var loin := (h.global_position - gomme.global_position).length()
		if mode == "dort" and (h.global_position - pts[0]).length() > 60.0: return
		t += dt
		peau.vit(dt)
		var ou := avance()
		match mode:
			"dort":
				peau.mine("ouvert", 0.0)
				if ou >= 4 and h.is_on_floor() and not monde.histoire.scene and not Jeu.fait("cauchemar"):
					mode = "chasse"; t = 0.0
					peau.mine("ouvert", 1.0); peau.mine("humeur", 1.0)
					Jeu.son("gomme", 0.6)
					monde.cam.secoue(0.5)
					Jeu.message.emit("COURS !", 1.6)
			"chasse":
				if t < 0.7: return
				var but := float(o.get("vitesse", 7.6)) / 2.0 * minf(1.06, Jeu.allure())                       # en dalles par seconde (une dalle : 2 m)
				if ou >= 0 and ou - s > 9.0: but *= 1.5                             # elle ne se laisse pas distancer
				s += but * dt
				_place()
				gomme.position.y += absf(sin(t * 7.0)) * 0.7
				if t - pas_ > PI / 7.0: pas_ = t; Jeu.son("pilon", 0.7, 0.7); monde.cam.secoue(0.12)
				for b in dalles:
					if b.collision_layer == 1 and int(b.get_meta("i")) < s - 0.8:
						b.collision_layer = 0
						Formes.particules(monde.lieu, b.global_position, Color("fbf6ec"), 8, 4.0, 0.16)
						b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.01, 0.35)
				if loin < 2.4 and h.etat != Heros.E.FIGE:
					h.blesser(gomme.global_position, mini(1, h.vie - 1))      # (on revient au début du chemin : c'est déjà bien assez. Jamais la dernière pastille)
					_rattrape()
				elif ou >= pts.size() - 2 and h.is_on_floor():
					mode = "fini"
					Jeu.faire("cauchemar")
					Jeu.son("splotch", 0.5)
					Formes.particules(monde.lieu, gomme.global_position + Vector3.UP * 2.0, Color("ee8f9d"), 50, 10.0, 0.26)
					create_tween().tween_property(gomme, "scale", Vector3.ONE * 0.01, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
					monde.histoire.cauchemar_fini.call_deferred()
				elif ou < 0 and h.global_position.y < pts[0].y - 7.0: _rattrape()
	func _rattrape() -> void:
		mode = "rate"
		await get_tree().create_timer(0.5).timeout
		var d := pts[1] - pts[0]
		h_placer(pts[0] + Vector3.UP * 0.4 - d.normalized() * 1.0, atan2(d.x, d.z))
		_range()
		Jeu.message.emit("Raté... Elle se rendort. Essaie encore.", 2.4)
	func h_placer(p: Vector3, a: float) -> void:
		monde.heros.placer(p, a)
		monde.cam.derriere()

# ---------------------------------------------------------------- l'ombre de Garance, sur la toile du fond
class Garance2 extends Node3D:
	var monde
	var corps := Corps.new("garance", true)
	var age := 0.0
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void:
		add_to_group("silhouette")
		var n := Formes.noeud(self)
		n.scale = Vector3(4.6, 4.6, 0.02)
		n.add_child(corps)
		corps.rotation.y = 0.9
		var m := ObjetsV._claire(Color(0.13, 0.07, 0.26, 0.93))
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		for x in corps.sk.get_children(): if x is MeshInstance3D: x.material_override = m
		visible = false
	func _process(dt: float) -> void:
		if not visible: return
		age += dt
		corps.vit(dt)
		corps.os["brasD"].rotation = Vector3(-0.5 - 0.2 * sin(age * 1.4), 0, -0.2)
		corps.os["avbrasD"].rotation = Vector3(-1.0, 0, 0)
		corps.os["brasG"].rotation = Vector3(-0.2, 0, 0.18)
		corps.os["tete"].rotation = Vector3(0.18 + 0.04 * sin(age), 0.1 * sin(age * 0.7), 0.06)

# ---------------------------------------------------------------- dans le rêve : Garance, quand elle était petite
class Petite extends StaticBody3D:
	var monde
	var corps := Corps.new("petite", true)
	var qui := "petite"
	var age := 0.0
	func _init(w, _o: Dictionary) -> void: monde = w
	func _ready() -> void:
		add_to_group("petite")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.4; k.height = 1.1
		c.shape = k
		c.position.y = 0.55
		add_child(c)
		add_child(corps)
		var p := Corps.new("pinceau", true)
		p.scale = Vector3.ONE * 0.36
		p.rotation = Vector3(PI * 0.55, 0, 0)
		corps.attache("mainD", p)
	func _physics_process(dt: float) -> void:
		age += dt
		corps.vit(dt)
		var d: Vector3 = monde.heros.global_position - global_position
		var o := corps.os
		o["brasD"].rotation = Vector3(-1.0 + 0.25 * sin(age * 3.1), 0, -0.1)
		o["avbrasD"].rotation = Vector3(-0.7 + 0.2 * sin(age * 4.3), 0, 0)
		o["brasG"].rotation = Vector3(-0.35, 0, 0.2)
		o["tete"].rotation = Vector3(0.30 if corps.parle <= 0.0 else 0.0, 0.1 * sin(age * 0.8), 0.08 * sin(age * 0.7))
		if Vector2(d.x, d.z).length() < 2.6 and absf(d.y) < 1.5 and not monde.occupe and not monde.histoire.scene:
			monde.ui.invite(self)
			if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.histoire.petite(self)
