class_name Ouverture
# Le début du jeu : les pages du carnet, la veille, la Nuit Blanche, et Plume. Personne ne dit ce qui s'est passé : on ne le sait pas encore (docs/histoire.md).
const CHEVALET := Vector3(-6.5, 2.2, -26.5)
const LIT := Vector3(3.0, 0.15, 3.0)
const CAP := 1.92                                        # couché de profil : la tête à gauche, les pieds à droite

static func veille(his) -> void:
	var monde = his.monde
	his._debut()
	Jeu.musique("jardin")
	await monde.ui.pages([["toile", "Il était une fois une peintre. Ses toiles étaient si grandes qu'on pouvait marcher dedans."],
		["apprenti", "Et comme on ne peint pas bien toute seule, elle avait un apprenti. Un tout petit : toi, Ocre."]])
	his.vol(his.vue(Vector3(28, 15, 30), Vector3(0, 2, -4)), his.vue(Vector3(1.6, 3.4, -14.5), Vector3(-5.6, 1.9, -25)), 4.6)
	await monde.ui.rideau(0.0, 0.8)
	Jeu.message.emit("Le Jardin de l'Atelier", 3.0)
	await his.attend(4.2)
	await his.dit([["garance", "Plus à gauche... Non. Presque. Presque ! ... Ocre ? Ocre ! Viens voir, vite !", "content"]])
	Jeu.faire("accueil")
	his._fin()
	monde.cam.derriere()

# ------------------------------------------------------------------ la nuit
class Lampe extends Node3D:                        # la petite lampe à huile, au pied du chevalet
	var feu: ShaderMaterial
	var l := OmniLight3D.new()
	var force := 1.0
	var age := 0.0
	func _ready() -> void:
		var laiton := Formes.matiere(Color("d9a53a"))
		Formes.pose(self, Formes.cylindre(0.13, 0.17, 0.07, 16), laiton, Vector3(0, 0.035, 0))
		Formes.pose(self, Formes.cylindre(0.10, 0.10, 0.24, 16), Formes.matiere(Color("ffe6a0"), 0.95, false), Vector3(0, 0.19, 0))
		Formes.pose(self, Formes.cylindre(0.05, 0.13, 0.08, 16), laiton, Vector3(0, 0.35, 0))
		feu = ShaderMaterial.new()
		feu.shader = preload("res://shaders/halo.gdshader")
		var q := QuadMesh.new(); q.size = Vector2(3.4, 3.4)
		Formes.pose(self, q, feu, Vector3(0, 0.24, 0))
		l.light_color = Color(1.0, 0.72, 0.36); l.omni_range = 9.0; l.position.y = 0.9
		add_child(l)
	func _process(dt: float) -> void:
		age += dt
		var f := force * (0.92 + 0.05 * sin(age * 9.0) + 0.03 * sin(age * 23.0))
		feu.set_shader_parameter("force", 0.55 * f)
		l.light_energy = 1.5 * f
	func souffle() -> void:
		Jeu.son("lampe_souffle")
		var tw := create_tween()
		tw.tween_property(self, "force", 1.5, 0.12); tw.tween_property(self, "force", 0.0, 0.35)

static func flocons(monde, centre: Vector3, n: int, large: float) -> CPUParticles3D:      # il neige du blanc
	var p := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.17, 0.17)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.disable_fog = true
	var d := GradientTexture2D.new()
	d.gradient = Gradient.new()
	d.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); d.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	d.fill = GradientTexture2D.FILL_RADIAL; d.fill_from = Vector2(0.5, 0.5); d.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = d
	q.material = m
	p.mesh = q
	p.amount = n; p.lifetime = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(large, 0.4, large)
	p.direction = Vector3.DOWN; p.spread = 12.0; p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.1; p.initial_velocity_max = 1.9
	p.tangential_accel_min = -0.25; p.tangential_accel_max = 0.25
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.6
	p.position = centre + Vector3.UP * 9.0
	p.emitting = false
	monde.lieu.add_child(p)
	return p

static func nuit(his) -> void:
	var monde = his.monde
	var h = monde.heros
	his._debut()
	var g: Node3D = monde.trouve("garance")
	h.placer(Vector3(-3.5, 0.35, -23.0), -1.0)
	h.modele.tenue = 90.0
	if g: g.tourne = 1.25
	his.vol(his.vue(Vector3(-2.7, 1.5, -18.0), Vector3(-4.7, 1.62, -25.5)), his.vue(Vector3(-3.5, 1.4, -19.2), Vector3(-4.75, 1.62, -25.5)), 14.0)
	await his.dit([["garance", "Regarde-les. Ce matin, c'étaient des feuilles de papier. Il suffisait d'un peu de couleur." if Veille.reveilles() > 0 else "Ils dormiront encore un peu, mes croquis. Tu les réveilleras un autre jour.", "content"],
		["garance", "Tu vois la petite lumière, là, en haut du clocher ? La Lanterne du bourg. Je l'ai peinte la première. Tant qu'elle brille, tout le monde dort tranquille, là-dedans.", "content"]])
	await his.dit([["garance", "Il ne manque presque rien, sur cette toile. Un tout petit rien. C'est toujours le plus long.", "curieux"],
		["garance", "File te coucher. Demain, tu verras le plus beau tableau du monde. Je te le promets.", "emerveille"]])
	await monde.ui.rideau(1.0, 0.9)
	Jeu.musique("nuit")
	monde.heure("nuit")
	if g: g.tourne = PI + 0.25
	_couche(monde, h)
	Veille.se_couchent(monde)
	var lampe := Lampe.new()
	monde.lieu.add_child(lampe)
	lampe.global_position = Vector3(-4.35, 0.42, -24.9)
	# tout le jardin dort, sauf une petite lampe
	his.vol(his.vue(Vector3(12, 15, 4), Vector3(-3.5, 2.0, -23)), his.vue(Vector3(1.2, 4.4, -13.5), Vector3(-5.6, 1.7, -25.2)), 8.5)
	await monde.ui.rideau(0.0, 1.8)
	await his.attend(7.2)
	# Ocre dort à la belle étoile ; là-bas, tout au fond, la lampe
	his.vol(his.vue(LIT + Vector3(1.2, 0.85, 4.0), LIT + Vector3(-1.3, 1.35, -5.0)), his.vue(LIT + Vector3(0.6, 0.62, 2.9), LIT + Vector3(-1.1, 1.05, -5.0)), 9.0)
	await his.attend(2.8)
	lampe.souffle()                                       # quelqu'un l'a soufflée
	var ch: Node3D = null
	for x in monde.lieu.get_children(): if x is Objets.Chevalet: ch = x
	if ch: ch.create_tween().tween_method(func(k): ch.mat.set_shader_parameter("jour", k), 0.85, 0.0, 0.45)
	if g: g.visible = false
	Jeu.couper_musique(1.2)
	Jeu.ambiance("")
	await his.attend(1.1)
	if is_instance_valid(Veille.LanternePeinte.ici): Veille.LanternePeinte.ici.s_eteint()      # dans la toile, la Lanterne du bourg brillait encore
	await his.attend(1.6)
	# un flocon, tout seul
	Jeu.son("neige")
	var seul := flocons(monde, LIT, 1, 0.01)
	seul.queue_free()
	var un := MeshInstance3D.new()
	un.mesh = (seul.mesh as QuadMesh).duplicate()
	(un.mesh as QuadMesh).size = Vector2(0.10, 0.10)
	var mm: StandardMaterial3D = (un.mesh as QuadMesh).material.duplicate()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	(un.mesh as QuadMesh).material = mm
	monde.lieu.add_child(un)
	var nez: Vector3 = _nez(h)
	var tw: Tween = un.create_tween()
	tw.tween_method(func(k: float): un.global_position = nez + Vector3(0.28 * sin(k * 9.0) * (1.0 - k), 2.3 * (1.0 - k) + 0.03, 0.20 * cos(k * 7.0) * (1.0 - k)), 0.0, 1.0, 0.05 if Jeu.vite else 3.4)
	await tw.finished
	await his.attend(0.35)
	un.queue_free()
	_reveille(h)
	h.modele.peau.clin = 0.0
	# et puis des milliers : la couleur s'en va, d'en haut jusqu'en bas
	var neige := flocons(monde, LIT, 700, 26.0)
	neige.emitting = true
	Jeu.son("vent", 0.6, 0.45)
	Veille.s_eteignent(monde)
	Jeu.partie["etapes"]["nuit"] = 1
	Veille.bonne_nuit(monde)
	Jeu.onde(Vector3(4.0, 74.0, -30.0), [0.0, 0.0, 0.0, 0.0, 0.0], 8.5)
	monde.jour_doux(8.0)
	_tourne(his, h, 8.4)
	await his.attend(5.6)
	Jeu.son("neige", 0.8)
	h.modele.geste = ""
	await his.attend(1.4)
	h.modele.geste = "surpris"
	await his.attend(1.0)
	await monde.ui.blanc(1.0, 1.6)
	Jeu.sauver()
	await matin(his)

static func _tourne(his, h, d: float) -> void:            # la caméra tourne autour de lui, tout bas ; derrière, le monde pâlit
	if his._vol: his._vol.kill()
	his._vol = his.create_tween()
	his._vol.tween_method(func(k: float):
		var a := lerpf(0.55, 2.9, k)
		var r := lerpf(3.1, 4.6, k)
		var c: Vector3 = h.global_position + Vector3(sin(a) * r, lerpf(0.75, 1.5, k), cos(a) * r)
		his.monde.cam.fixe = his.vue(c, h.global_position + Vector3(0, lerpf(1.5, 1.35, k), 0)), 0.0, 1.0, 0.05 if Jeu.vite else d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

static func _lit() -> Transform3D: return Transform3D(Basis(Vector3.UP, CAP), LIT - Vector3(0, 0.15, 0))
static func _couche(monde, h) -> void:                    # une paillasse, un oreiller, une couverture : il dort dehors, pour voir les étoiles
	var n := Node3D.new()
	monde.lieu.add_child(n)
	n.global_transform = _lit()
	var pin := Corps.new("pinceau", true)                   # son pinceau, posé à côté
	pin.a_ocre = true
	n.add_child(pin)
	pin.add_to_group("pinceau_pose")
	pin.transform = Transform3D(Basis(Vector3(1, 0, 0), PI / 2) * Basis(Vector3(0, 0, 1), 0.2), Vector3(0.98, 0.0, -0.1))
	n.add_child(Corps.new("paillasse"))                     # (outils/personnages.py, lit : sculptés sur Ocre endormi)
	var couv := Corps.new("couverture")
	n.add_child(couv)
	couv.add_to_group("couverture")
	var tw := couv.create_tween().set_loops().set_trans(Tween.TRANS_SINE)      # elle se soulève quand il respire
	tw.tween_property(couv, "scale:y", 1.035, 1.15)
	tw.tween_property(couv, "scale:y", 1.0, 1.15)
	Objets.Toile.planche(n, Vector3(1.24, 0.25, 2.0), Vector3(0, 0.0, 0.05))
	h.placer(LIT + Vector3.UP * 0.06, CAP)
	h.modele.geste = "dort"

static func _reveille(h) -> void:                         # il se lève d'un bond, son pinceau à la main
	for x in h.get_tree().get_nodes_in_group("pinceau_pose"): x.queue_free()
	for c in h.get_tree().get_nodes_in_group("couverture"):      # la couverture vole au pied du lit
		c.remove_from_group("couverture")
		var tas := Corps.new("couverture_tas")
		c.get_parent().add_child(tas)
		Objets.Toile.planche(c.get_parent(), Vector3(0.9, 0.30, 0.42), Vector3(0, 0.10, 0.86))
		tas.scale = Vector3(1.0, 0.1, 1.0)
		var tw: Tween = tas.create_tween()
		tw.tween_property(c, "scale", Vector3(0.9, 0.3, 0.55), 0.16)
		tw.parallel().tween_property(c, "position", Vector3(0, 0.02, 0.45), 0.16)
		tw.tween_callback(c.queue_free)
		tw.tween_property(tas, "scale", Vector3(1.0, 1.15, 1.0), 0.12)
		tw.tween_property(tas, "scale", Vector3.ONE, 0.16)
	h.modele.geste = "surpris"

static func _nez(h) -> Vector3:                           # le bout du nez d'Ocre, où qu'il soit
	var sk: Skeleton3D = h.modele.peau.sk
	return sk.global_transform * sk.get_bone_global_pose(h.modele.peau.os["tete"].i) * Vector3(0, 0.16, 0.34)

static func chemin(fin: Vector3) -> Curve3D:              # la route du bout de papier, du chevalet jusque sur le visage d'Ocre
	var c := Curve3D.new()
	var pts := [Vector3(-5.2, 4.3, -26.6), Vector3(-7.4, 6.6, -21.0), Vector3(-3.4, 5.4, -14.0), Vector3(2.6, 1.7, -9.0), Vector3(5.4, 2.6, -4.6), Vector3(3.6, 4.2, -1.2), Vector3(1.3, 3.4, 0.6), Vector3(3.4, 2.5, 1.6), Vector3(2.35, 2.05, 2.75), fin + Vector3(0.10, 0.42, 0.10), fin]
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
		c.add_point(pts[i], -t, t)
	return c

const LA := Vector3(1.45, 1.45, -0.35)                    # là où elle se plie
static func arc(o: Vector3) -> Curve3D:                   # l'éternuement l'envoie tout droit en l'air ; elle retombe à côté, sans toucher Ocre qui se lève
	var c := Curve3D.new()
	c.add_point(o, Vector3.ZERO, Vector3(-0.55, 0.9, 0.2))
	c.add_point(LIT + Vector3(0.15, 2.95, 0.05), Vector3(-1.0, 0.05, 0.15), Vector3(0.75, -0.05, -0.1))
	c.add_point(LIT + LA, Vector3(0.10, 0.75, 0.0), Vector3.ZERO)
	return c

# ------------------------------------------------------------------ le matin, et un bout de papier dans le vent
static func matin(his) -> void:
	var monde = his.monde
	var h = monde.heros
	monde.charger("jardin")
	_couche(monde, h)
	await monde.ui.pages([["apprenti", "Au matin, il n'y avait plus une seule couleur.", "Sauf toi."]])
	Jeu.musique("gris")
	var gens: Array = monde.get_tree().get_nodes_in_group("ennemis")      # (personne ne se promène derrière)
	for x in gens: x.visible = false
	var f := Feuillet.new()
	monde.lieu.add_child(f)
	f.global_position = Vector3(-5.2, 4.3, -26.6)
	var a: Transform3D = his.vue(LIT + Vector3(1.9, 1.25, 4.3), LIT + Vector3(-2.2, 1.9, -9.0))
	his.plan(a.origin, a.origin - a.basis.z)
	await monde.ui.blanc(0.0, 2.2)
	await his.attend(0.8)
	# il se décroche du chevalet, là-bas, il fait le tour du jardin, et il finit sur le nez d'Ocre
	Jeu.son("papier_vole")
	var nez := _nez(h)
	f.fin = Feuillet.pose(0.0)
	var c := chemin(f.fin.origin)
	var L := c.get_baked_length()
	var d := 7.6
	his._vol = his.create_tween()
	his._vol.tween_method(func(k: float):                       # un seul plan : la caméra le suit des yeux, puis descend vers Ocre
		var q := smoothstep(0.40, 1.0, k)
		var de := a.origin.lerp(LIT + Vector3(0.75, 1.75, 1.55), q)
		var au := (a.origin - a.basis.z * 14.0).lerp(f.global_position, 0.55 * smoothstep(0.0, 0.25, k)).lerp(nez + Vector3(0, 0.12, 0), smoothstep(0.62, 0.95, k))
		monde.cam.fixe = his.vue(de, au), 0.0, 1.0, 0.05 if Jeu.vite else d)
	var tw: Tween = f.create_tween()
	tw.tween_method(func(k: float): f.vole(c.sample_baked(k * L), k), 0.0, 1.0, 0.05 if Jeu.vite else d - 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	# il ronfle : la feuille monte, la feuille descend
	f.se_pose()
	for i in 2:
		Jeu.son("froisse", 1.3, 0.5)
		await his.attend(1.15)
	Jeu.son("atchoum", 1.25)
	await his.attend(0.55)
	f.lache()
	_reveille(h)
	h.modele.montre("aie", 0.45); h.modele.humeur_scene = "surpris"
	monde.cam.secoue(0.15)
	var la := LIT + LA
	var ca := arc(f.global_position)
	tw = f.create_tween()
	tw.tween_method(func(k: float): f.saute(ca.sample_baked(k * ca.get_baked_length()), k), 0.0, 1.0, 0.05 if Jeu.vite else 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	his.vol(monde.cam.fixe, his.vue(LIT + Vector3(3.3, 1.55, 2.2), LIT + Vector3(0.62, 1.22, -0.1)), 1.6)
	await tw.finished
	await his.attend(0.5)
	# un pli, deux plis... et un oiseau
	his.mine("curieux")
	await f.plie()
	Jeu.faire("plume")
	monde.plume.visible = true
	monde.plume.saute_a(f.global_position)
	monde.plume.but = la + Vector3(0, 0.25, 0)
	monde.plume.corps.scale = Vector3.ONE * 0.35
	monde.plume.rotation.y = f.rotation.y
	Formes.particules(monde.lieu, la, Color("fbf6ea"), 16, 3.4, 0.07, 0.6)
	Jeu.son("pli", 1.25)
	f.queue_free()
	his.mine("emerveille")
	await his.attend(0.9)
	h.modele.geste = ""
	await his.dit([["plume", "Hé ! On n'éternue pas sur les gens ! J'en ai plein les plis !", "oh"], ["plume", "Oh ! Tu bouges ! Et tu as des COULEURS ! Tourne-toi, pour voir ? Il n'y a que toi. J'ai fait tout le tour du jardin, il n'y a que toi !", "surpris"],
		["plume", "Moi, c'est Plume. Hier, j'étais un coin de tableau. J'ai entendu quelqu'un souffler la lampe. Et puis plus rien. Un silence... comme quand il neige.", "content"],
		["plume", "Quand j'ai voulu crier, j'étais tout seul, tout déchiré. Alors je me suis plié en oiseau. C'est ce qui m'est venu.", "triste"],
		["plume", "Garance ? Je l'ai appelée toute la matinée. Il n'y a personne. Rien que la toile du bourg, sur le chevalet.", "inquiet"],
		["plume", "On y va ? On saute dedans, tête la première : c'est comme ça qu'on voyage, ici. Quelqu'un, là-bas, a peut-être vu quelque chose !", "decide"]])
	his._fin()
	for x in gens: if is_instance_valid(x): x.visible = true
	monde.cam.derriere()
	Jeu.message.emit("%s sans personne devant toi : demander à Plume" % Jeu.touche("parler"), 4.0)

# un coin de papier déchiré : il vole, il se pose, et il se plie, avec de vrais plis
class Feuillet extends Node3D:
	const A := Vector3(0, 0, 0.62)                          # le coin de la feuille : ce sera le bec
	const BORD := [Vector3(0, 0, -0.50), Vector3(0.10, 0, -0.38), Vector3(0.19, 0, -0.45), Vector3(0.33, 0, -0.28), Vector3(0.45, 0, -0.33), Vector3(0.70, 0, -0.08)]      # la déchirure, du milieu au bout
	var im := ImmediateMesh.new()
	var un := 0.25                                          # premier pli : en deux
	var deux := 0.0                                         # deuxième pli : les ailes
	var libre := true
	var age := 0.0
	var fin := Transform3D.IDENTITY                         # la place où elle va se poser
	var _pose := false
	var _q := Quaternion.IDENTITY
	func _init() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var m := MeshInstance3D.new()
		m.mesh = im
		m.material_override = Formes.matiere(Color("fffaf0"), 0.8)
		m.material_override.set_shader_parameter("vivant", 1.0)
		add_child(m)
		scale = Vector3.ONE * 0.85
	func _ready() -> void: _trace()
	func _trace() -> void:
		im.clear_surfaces()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1.0, 1.0]:
			var p := []
			var b1 := Basis(Vector3.BACK, s * un)
			for q in BORD: p.append(b1 * Vector3(q.x * s, q.y, q.z))
			var axe: Vector3 = (p[2] - A).normalized()             # la charnière de l'aile
			var b2 := Basis(axe, -s * deux) if deux > 0.0 else Basis.IDENTITY
			for i in range(3, 6): p[i] = A + b2 * (p[i] - A)
			for i in 5:
				for t in [[A, p[i], p[i + 1]], [A, p[i + 1], p[i]]]:
					var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
					for v in t: im.surface_set_normal(n); im.surface_add_vertex(v + n * 0.006)
		im.surface_end()
	func _process(dt: float) -> void:
		age += dt
		if _pose:                                            # posée sur le visage : elle suit son souffle
			var r := 0.5 + 0.5 * sin(age * 5.4)
			var x := pose(r)
			global_position = x.origin
			quaternion = x.basis.get_rotation_quaternion()
			un = 0.06 - 0.16 * r
			_trace()
	static func pose(r: float) -> Transform3D:               # appuyée sur la frange, elle penche vers le menton ; à chaque souffle (r), le bas se soulève
		var a := 0.40 - 0.42 * r
		var b := Basis(Vector3.UP, 0.22) * Basis(Vector3.RIGHT, a)
		return Ouverture._lit() * Transform3D(b, Vector3(0.06, 0.945, -0.42) + b * Vector3(0, 0, 0.30))
	func vole(p: Vector3, k: float) -> void:                 # elle plane, elle bascule, elle repart
		var bout := smoothstep(0.78, 0.99, k)
		global_position = p
		var q := Quaternion.from_euler(Vector3(0.9 * sin(age * 2.7), age * 1.5, 1.0 * sin(age * 2.1 + 1.0)))
		quaternion = q.slerp(fin.basis.get_rotation_quaternion(), bout)
		scale = Vector3.ONE * lerpf(0.85, 0.60, bout)
		un = lerpf(0.25 + 0.35 * sin(age * 7.0), 0.06, bout)
		_trace()
	func se_pose() -> void: _pose = true; age = -PI / 10.8
	func lache() -> void: _pose = false; _q = quaternion
	func saute(p: Vector3, k: float) -> void:                # l'éternuement : elle part en tournant sur elle-même
		global_position = p
		quaternion = (_q * Quaternion(Vector3(0.75, 0.2, 0.63).normalized(), TAU * k)).slerp(Quaternion.from_euler(Vector3(-0.15, 0.9, 0)), smoothstep(0.55, 1.0, k))
		un = 0.10 + 0.40 * sin(k * 15.0) * (1.0 - k)
		_trace()
	func plie() -> void:
		var v := 0.05 if Jeu.vite else 1.0
		var tw := create_tween()
		tw.tween_property(self, "rotation", Vector3(-0.15, 0.9, 0), 0.4 * v)
		tw.parallel().tween_method(_un, un, 0.0, 0.3 * v)
		for i in 3: tw.tween_property(self, "rotation:z", [0.22, -0.22, 0.0][i], 0.10 * v)      # elle se secoue
		tw.tween_callback(func(): Jeu.son("pli", 0.9))
		create_tween().tween_property(self, "scale", Vector3.ONE * 0.62, 1.2 * v)
		tw.tween_method(_un, 0.0, 1.45, 0.34 * v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.16 * v)
		tw.tween_callback(func(): Jeu.son("pli", 1.1))
		tw.tween_method(_deux, 0.0, 1.62, 0.34 * v).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.12 * v)
		for i in 4: tw.tween_method(_deux, [1.62, 1.0, 1.9, 1.0][i], [1.0, 1.9, 1.0, 1.7][i], 0.09 * v)      # un coup d'aile, pour voir
		await tw.finished
	func _un(x: float) -> void: un = x; _trace()
	func _deux(x: float) -> void: deux = x; _trace()
