class_name Formes
# Petites briques de modelage : tout ce qui bouge dans le jeu est construit ici, sans fichier 3D.

static var _perso: Shader = preload("res://shaders/perso.gdshader")
static var _contour: Shader = preload("res://shaders/contour.gdshader")
static var _trait: ShaderMaterial

static func matiere(c: Color, lueur := 0.0, contour := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _perso
	m.set_shader_parameter("teinte", c)
	m.set_shader_parameter("lueur", lueur)
	if contour:
		if _trait == null:
			_trait = ShaderMaterial.new()
			_trait.shader = _contour
		m.next_pass = _trait
	return m

static func pose(parent: Node3D, forme: Mesh, mat: Material, p := Vector3.ZERO, e := Vector3.ONE, r := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = forme
	n.material_override = mat
	n.position = p
	n.scale = e
	n.rotation = r
	parent.add_child(n)
	return n

static func noeud(parent: Node3D, p := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	return n

static func boule(r: float, seg := 18) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = seg
	s.rings = seg / 2
	return s

static func gelule(r: float, h: float) -> CapsuleMesh:
	var s := CapsuleMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = 12
	s.rings = 4
	return s

static func boite(e: Vector3) -> BoxMesh:
	var s := BoxMesh.new()
	s.size = e
	return s

static func cylindre(r0: float, r1: float, h: float, seg := 12) -> CylinderMesh:
	var s := CylinderMesh.new()
	s.bottom_radius = r0
	s.top_radius = r1
	s.height = h
	s.radial_segments = seg
	return s

# Un solide de révolution, d'après son profil (rayon, hauteur) de bas en haut.
static func tour(profil: Array, seg := 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profil.size():
		for j in seg + 1:
			var a := TAU * j / seg
			st.set_uv(Vector2(float(j) / seg, float(i) / (profil.size() - 1)))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * profil[i].x, profil[i].y, sin(a) * profil[i].x))
	for i in profil.size() - 1:
		for j in seg:
			var k := i * (seg + 1) + j
			for x in [k, k + 1, k + seg + 1, k + 1, k + seg + 2, k + seg + 1]: st.add_index(x)
	st.generate_normals()
	return st.commit()

static func particules(parent: Node, p: Vector3, c: Color, n := 14, vitesse := 5.0, taille := 0.12, duree := 0.6, vraie := false) -> void:      # vraie : la couleur se voit même si le monde ne l'a pas encore (l'encre d'une tache)
	var g := CPUParticles3D.new()
	g.mesh = boule(taille, 8)
	g.mesh.material = matiere(c, 0.25, false)
	if vraie or c.s > 0.45: g.mesh.material.set_shader_parameter("vivant", 2.0 if vraie else 1.0)      # la peinture garde sa couleur, même là où le décor est gris
	g.amount = n
	g.lifetime = duree
	g.one_shot = true
	g.explosiveness = 0.95
	g.direction = Vector3.UP
	g.spread = 75.0
	g.initial_velocity_min = vitesse * 0.5
	g.initial_velocity_max = vitesse
	g.gravity = Vector3(0, -14, 0)
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 1))
	courbe.add_point(Vector2(1, 0))
	g.scale_amount_curve = courbe
	g.position = parent.global_transform.affine_inverse() * p if parent is Node3D else p      # avant d'entrer dans la scène : sinon tout part de l'origine
	parent.add_child(g)
	g.reset_physics_interpolation()
	g.emitting = true
	g.finished.connect(g.queue_free)


# un nuage de gouttelettes très fines, au ras du sol, qui s'arrête à « rayon » mètres (le fixatif)
static func brumise(parent: Node, p: Vector3, c: Color, rayon: float) -> void:
	var g := CPUParticles3D.new()
	g.mesh = boule(0.045, 6)
	g.mesh.material = matiere(c, 0.75, false)
	g.amount = 90
	g.lifetime = 0.95
	g.one_shot = true
	g.explosiveness = 0.72
	g.direction = Vector3.RIGHT
	g.spread = 180.0
	g.flatness = 0.94
	g.initial_velocity_min = rayon * 0.9                       # (l'air les freine : elles meurent là où il n'y a plus rien de fixé)
	g.initial_velocity_max = rayon * 2.5
	g.damping_min = rayon * 1.6
	g.damping_max = rayon * 1.9
	g.gravity = Vector3(0, -0.5, 0)
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.5)); courbe.add_point(Vector2(0.25, 1)); courbe.add_point(Vector2(1, 0))
	g.scale_amount_curve = courbe
	g.position = parent.global_transform.affine_inverse() * p if parent is Node3D else p
	parent.add_child(g)
	g.reset_physics_interpolation()
	g.emitting = true
	g.finished.connect(g.queue_free)

# un petit rond de poussière, au ras du sol (il vient de s'asseoir un peu fort)
static func poussiere(parent: Node, p: Vector3, c := Color(0.97, 0.94, 0.87), n := 11) -> void:
	var g := CPUParticles3D.new()
	g.mesh = boule(0.17, 10)
	g.mesh.material = matiere(c, 0.75, false)
	g.amount = n
	g.lifetime = 0.55
	g.one_shot = true
	g.explosiveness = 1.0
	g.direction = Vector3.RIGHT
	g.spread = 180.0
	g.flatness = 1.0
	g.initial_velocity_min = 2.6
	g.initial_velocity_max = 3.6
	g.damping_min = 5.0
	g.damping_max = 6.0
	g.gravity = Vector3(0, 0.7, 0)
	var courbe := Curve.new()
	for q in [Vector2(0, 0.35), Vector2(0.25, 1), Vector2(1, 0)]: courbe.add_point(q)
	g.scale_amount_curve = courbe
	g.position = parent.global_transform.affine_inverse() * (p + Vector3.UP * 0.10) if parent is Node3D else p
	parent.add_child(g)
	g.reset_physics_interpolation()
	g.emitting = true
	g.finished.connect(g.queue_free)

# une fusée de feu d'artifice : une boule d'étincelles qui s'ouvre, freine et retombe
static func fusee(parent: Node, p: Vector3, c: Color) -> void:
	for k in 2:
		var g := CPUParticles3D.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = (c if k == 0 else c.lerp(Color.WHITE, 0.7)) * 1.5
		m.disable_fog = true
		g.mesh = boule(0.26 if k == 0 else 0.18, 8)
		g.mesh.material = m
		g.amount = 90 if k == 0 else 40
		g.lifetime = 1.9
		g.one_shot = true
		g.explosiveness = 1.0
		g.direction = Vector3.UP
		g.spread = 180.0
		g.initial_velocity_min = 13.0 if k == 0 else 5.0
		g.initial_velocity_max = 15.0 if k == 0 else 9.0
		g.damping_min = 7.0
		g.damping_max = 9.0
		g.gravity = Vector3(0, -2.5, 0)
		var courbe := Curve.new()
		courbe.add_point(Vector2(0, 1)); courbe.add_point(Vector2(0.6, 0.8)); courbe.add_point(Vector2(1, 0))
		g.scale_amount_curve = courbe
		g.position = parent.global_transform.affine_inverse() * p if parent is Node3D else p
		parent.add_child(g)
		g.reset_physics_interpolation()
		g.emitting = true
		g.finished.connect(g.queue_free)
