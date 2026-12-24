class_name Compas
extends Node3D
# Le grand compas de cuivre, celui de Carmin et de Vermeil (docs/nuit.md) : une pointe dans l'anneau, l'autre dans les mains d'Ocre.
# Ici : ce qu'on en voit (deux jambes, une tête, et l'arc que sa mine dessine dans l'air) et les anneaux. Le mouvement est dans heros.gd.

const JAMBE := 1.22                    # une jambe ; à deux, elles portent à 2,44 m, et plus loin quand on le lance
var pointe: Node3D
var mine: Node3D
var tete: MeshInstance3D
var _sorti := 0.0
var _a := Vector3.ZERO
var _arc := MeshInstance3D.new()
var _im := ImmediateMesh.new()
var _pts := []                        # l'arc : [où, l'âge]

static func jambe(p: Node3D, crayon: bool) -> Node3D:
	var n := Formes.noeud(p)
	var cuivre := Formes.matiere(Color("d9824a"), 0.10); var clair := Formes.matiere(Color("f3c27a"), 0.15)
	Formes.pose(n, Formes.cylindre(0.026, 0.044, 0.94, 10), cuivre, Vector3(0, 0.51, 0))                     # y : de la tête (0) vers le bout (1)
	Formes.pose(n, Formes.cylindre(0.055, 0.055, 0.07, 12), clair, Vector3(0, 0.80, 0))
	if crayon:
		Formes.pose(n, Formes.cylindre(0.034, 0.034, 0.16, 6), Formes.matiere(Color("4f86c8")), Vector3(0, 0.95, 0))
		Formes.pose(n, Formes.cylindre(0.034, 0.004, 0.09, 6), Formes.matiere(Color("f2d6a8")), Vector3(0, 1.07, 0))
	else: Formes.pose(n, Formes.cylindre(0.026, 0.002, 0.16, 8), Formes.matiere(Color("eef1f6"), 0.3), Vector3(0, 1.05, 0))
	return n

func _ready() -> void:
	top_level = true
	pointe = jambe(self, false); mine = jambe(self, true)
	tete = Formes.pose(self, Formes.boule(0.085, 14), Formes.matiere(Color("f3c27a"), 0.2))
	Formes.pose(tete, Formes.cylindre(0.026, 0.020, 0.16, 8), Formes.matiere(Color("d9824a")), Vector3(0, 0.13, 0))
	_arc.mesh = _im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 101
	_arc.material_override = m
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arc)
	visible = false

static func _vers(n: Node3D, de: Vector3, a: Vector3) -> void:
	var y := a - de
	var l := maxf(y.length(), 0.01)
	y /= l
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis(x, y * l / 1.12, x.cross(y)), de)

# a : l'anneau ; b : les mains ; dos : de quel côté le coude du compas se plie
func suit(actif: bool, a: Vector3, b: Vector3, dos: Vector3, dt: float) -> void:
	var neuf := actif and _sorti <= 0.0
	if actif:
		if neuf: _a = b
		_sorti = minf(1.0, _sorti + dt / 0.10)
		_a = b.lerp(a, _sorti) if _sorti < 1.0 else a
	else: _sorti = 0.0
	for q in _pts: q[1] += dt
	while not _pts.is_empty() and _pts[-1][1] > 0.75: _pts.pop_back()
	if actif and _sorti >= 1.0 and (_pts.is_empty() or _pts[0][0].distance_to(b) > 0.06): _pts.push_front([b, 0.0])
	visible = actif or not _pts.is_empty()
	for x in [pointe, mine, tete]: x.visible = actif
	if not visible: return
	if actif:
		var d := _a - b
		var n := maxf(d.length(), 0.05)
		var j := maxf(JAMBE, n * 0.502)
		var h := sqrt(maxf(0.0, j * j - n * n * 0.25))
		var u := d / n
		var cote := (dos - u * dos.dot(u))
		cote = cote.normalized() if cote.length() > 0.05 else Vector3.RIGHT
		var c := b + d * 0.5 + cote * h
		_vers(pointe, c, _a); _vers(mine, c, b)
		tete.global_position = c
		if neuf:
			for x in [pointe, mine, tete]: x.reset_physics_interpolation()
	_im.clear_surfaces()
	_arc.global_transform = Transform3D.IDENTITY
	if _pts.size() < 3: return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _pts.size():
		var p: Vector3 = _pts[i][0]
		var s: Vector3 = (_pts[mini(i + 1, _pts.size() - 1)][0] - _pts[maxi(i - 1, 0)][0]).normalized()
		var oeil := get_viewport().get_camera_3d()
		var e := s.cross(oeil.global_position - p).normalized() * 0.045 if oeil else Vector3.UP * 0.04
		var k := 1.0 - float(_pts[i][1]) / 0.75
		for q in [1.0, -1.0]: _im.surface_set_color(Color(1.0, 0.80, 0.32, 0.9 * k)); _im.surface_add_vertex(p + e * q * (0.4 + 0.6 * k))
	_im.surface_end()

# ---------------------------------------------------------------- un anneau de cuivre. o : support (chaine, potence, ballon, mur, "" : rien), haut, plan ([x, z] : l'axe du balancement), va ([x, y, z], duree)
class Anneau extends Node3D:
	var monde
	var o := {}
	var rond: MeshInstance3D
	var mat: ShaderMaterial
	var plan := Vector3.ZERO             # (une constellation est à plat, comme un dessin : on ne s'y balance que dans ce plan)
	var age := randf() * 5.0
	var tenu := false
	var _vu := 0.0
	var _choc := 0.0
	var _porte: Node3D
	var _toile: Node3D                   # (le cerf-volant)
	func _ready() -> void:
		add_to_group("anneaux")
		if o.has("plan"): plan = Vector3(o["plan"][0], 0, o["plan"][1]).normalized()
		_porte = Formes.noeud(self)
		mat = Formes.matiere(Color("d9824a"), 0.08)
		mat.set_shader_parameter("vivant", 1.0)
		var t := TorusMesh.new()
		t.inner_radius = 0.26; t.outer_radius = 0.40; t.rings = 28; t.ring_segments = 12
		rond = Formes.pose(_porte, t, mat, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		var cuivre := Formes.matiere(Color("c4703c"))
		var haut := float(o.get("haut", 3.0))
		match str(o.get("support", "chaine")):
			"chaine":
				var n := maxi(2, int(haut / 0.24))
				var c := TorusMesh.new()
				c.inner_radius = 0.045; c.outer_radius = 0.095; c.rings = 10; c.ring_segments = 6
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = c
				mm.instance_count = n
				for i in n: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 1, 1.55)), Vector3(0, 0.44 + i * 0.235, 0)))
				var x := MultiMeshInstance3D.new()
				x.multimesh = mm
				x.material_override = cuivre
				_porte.add_child(x)
				Formes.pose(self, Formes.boule(0.16, 12), cuivre, Vector3(0, haut + 0.36, 0), Vector3(1, 0.6, 1))
			"potence":                    # un bâton de berger, planté dans le sol
				var st := [Vector3(1.5, -haut, 0), Vector3(1.5, 0.35, 0), Vector3(1.32, 0.95, 0), Vector3(0.85, 1.28, 0), Vector3(0.32, 1.16, 0), Vector3(0.02, 0.80, 0), Vector3(0.0, 0.42, 0)]
				for i in st.size() - 1: _barre(self, st[i], st[i + 1], 0.085 - 0.007 * i, cuivre)
				Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.30, 0.10), Vector2(0.15, 0.22), Vector2(0.11, 0.55), Vector2(0.0, 0.56)], 14), cuivre, Vector3(1.5, -haut, 0))
				var b := StaticBody3D.new()
				b.collision_layer = 16; b.collision_mask = 0
				var f := CollisionShape3D.new()
				var cy := CylinderShape3D.new()
				cy.radius = 0.13; cy.height = haut + 0.3
				f.shape = cy; f.position = Vector3(1.5, 0.15 - haut / 2, 0)
				b.add_child(f); add_child(b)
			"mur":                        # un bras scellé dans un mur, du côté de -z
				var l := float(o.get("long", 1.4))
				_barre(self, Vector3(0, 0.42, 0), Vector3(0, 0.62, 0), 0.05, cuivre)
				_barre(self, Vector3(0, 0.62, 0), Vector3(0, 0.62, -l), 0.075, cuivre)
				_barre(self, Vector3(0, 0.62, -l * 0.55), Vector3(0, -0.05, -l), 0.05, cuivre)
				Formes.pose(self, Formes.cylindre(0.26, 0.26, 0.10, 14), cuivre, Vector3(0, 0.45, -l + 0.03), Vector3(0.8, 1, 1.5), Vector3(PI / 2, 0, 0))
			"ballon":                     # un ballon perdu de Vermeil, qui n'est pas redescendu
				_barre(_porte, Vector3(0, 0.40, 0), Vector3(0, 1.5, 0), 0.02, Formes.matiere(Color("fff6e4")))
				var c := Color(str(o.get("couleur", "ec4a3c")))
				Formes.pose(_porte, Formes.tour([Vector2(0.0, 0.0), Vector2(0.10, 0.02), Vector2(0.07, 0.10), Vector2(0.30, 0.34), Vector2(0.62, 0.78), Vector2(0.80, 1.28), Vector2(0.72, 1.74), Vector2(0.42, 2.08), Vector2(0.0, 2.20)], 22), Formes.matiere(c, 0.12), Vector3(0, 1.45, 0))
				Formes.pose(_porte, Formes.boule(0.11, 10), Formes.matiere(Color("fffaf0"), 0.4, false), Vector3(-0.34, 3.05, 0.60), Vector3(1.0, 1.6, 0.5))
			"cerfvolant":                 # il tire sur son fil, face au vent du large
				var c := Color(str(o.get("couleur", "e2503c")))
				_barre(_porte, Vector3(0, 0.40, 0), Vector3(0, 3.2, 0), 0.016, Formes.matiere(Color("fff6e4")))
				_toile = Formes.noeud(_porte, Vector3(0, 4.6, 0))
				var clair := Formes.matiere(c.lerp(Color("fff6e0"), 0.62), 0.10, false); var vif := Formes.matiere(c, 0.10, false); var bois := Formes.matiere(Color("a9743f"))
				for q in 4:
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					var s := 1.0 if q % 2 == 0 else -1.0
					var p := [Vector3(0, 0, 0.16), Vector3(s * 0.95, 0, -0.08), Vector3(0, 0.95 if q < 2 else -1.45, 0)]
					var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
					for f in [[0, 1, 2, n], [0, 2, 1, -n]]:
						for i in 3: st.set_normal(f[3]); st.add_vertex(p[f[i]])
					Formes.pose(_toile, st.commit(), vif if q in [0, 3] else clair)
				_barre(_toile, Vector3(0, 0.95, 0.10), Vector3(0, -1.45, 0.10), 0.022, bois)
				_barre(_toile, Vector3(-0.95, 0, 0.0), Vector3(0.95, 0, 0.0), 0.018, bois)
				for i in 5: _barre(_toile, Vector3(0.10 * sin(i * 2.0), -1.45 - 0.42 * i, -0.24 * i), Vector3(0.10 * sin(i * 2.0 + 2.0), -1.45 - 0.42 * (i + 1), -0.24 * (i + 1)), 0.012, Formes.matiere(Color("fff6e4"))); Formes.pose(_toile, Formes.boule(0.12, 8), vif if i % 2 else clair, Vector3(0.10 * sin(i * 2.0 + 2.0), -1.45 - 0.42 * (i + 1), -0.24 * (i + 1)), Vector3(1.5, 0.55, 0.5))
	static func _barre(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
		var d := b - a
		var n := Formes.pose(p, Formes.gelule(r, d.length() + 2.0 * r), m, (a + b) / 2)
		var x := d.normalized().cross(Vector3.FORWARD if absf(d.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
		n.basis = Basis(x, d.normalized(), x.cross(d.normalized()))
	func point() -> Vector3: return global_position + _porte.position
	func libre() -> bool: return visible and is_inside_tree()
	func prend(_h) -> void:
		tenu = true; _choc = 1.0
		Formes.particules(monde.lieu, point(), Color("ffd98a"), 10, 3.0, 0.07, 0.4)
	func lache(_h) -> void: tenu = false; _choc = 0.6
	func _physics_process(dt: float) -> void:
		age += dt
		if o.has("va"):
			var v := Vector3(o["va"][0], o["va"][1], o["va"][2])
			_porte.position = v * (0.5 - 0.5 * cos(age * TAU / float(o.get("duree", 6.0))))
	func _process(dt: float) -> void:
		var h: Heros = monde.heros
		var vise: bool = h.cible_anneau == self
		_vu = move_toward(_vu, 1.0 if vise or tenu else 0.0, dt * 7.0)
		_choc = maxf(0.0, _choc - dt * 2.2)
		mat.set_shader_parameter("lueur", 0.08 + 0.55 * _vu + 0.15 * _vu * sin(age * 9.0))
		rond.scale = Vector3.ONE * (1.0 + 0.16 * _vu + 0.05 * _vu * sin(age * 9.0))
		var bal := 0.05 * sin(age * 1.7)
		if _toile: _toile.rotation = Vector3(-0.42 + 0.10 * sin(age * 1.1), 0.22 * sin(age * 0.6), 0.20 * cos(age * 0.75) + 0.06 * sin(age * 2.6)); _toile.position = Vector3(0.25 * sin(age * 0.6), 4.6, 0)
		rond.rotation = Vector3(PI / 2 + bal + 0.5 * _choc * sin(_choc * 22.0), rond.rotation.y, 0)
		if vise and not tenu and Jeu.geste("compas") and int(Jeu.partie["etapes"].get("n_compas", 0)) < 12: monde.ui.invite_geste(point() + Vector3.UP * 0.75, "coup", "le compas")

static func creer(o: Dictionary, monde) -> Node3D:
	if o["genre"] != "anneau": return null
	var a := Anneau.new()
	a.monde = monde; a.o = o
	return a
