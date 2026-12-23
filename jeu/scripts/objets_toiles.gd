class_name ObjetsT
# Les mécanismes des tableaux cachés : la Cuisine géante (plaques, grille-pain, vapeur), et la trappe de la boulangerie.

static func creer(o: Dictionary, monde) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"plaque": x = Plaque.new()
		"grillepain": x = GrillePain.new()
		"vapeur": x = Vapeur.new()
		"trappe": x = Trappe.new()
	if x == null: return null
	x.monde = monde
	x.o = o
	return x

# ---------------------------------------------------------------- une plaque de cuisson : froide, puis elle tremblote, puis elle brûle
class Plaque extends Node3D:
	const PRES := 0.9                          # le temps où elle prévient
	var monde
	var o: Dictionary
	var r := 2.0
	var duree := 5.4
	var age := 0.0
	var mats: Array[ShaderMaterial] = []
	var fonte: ShaderMaterial
	var fumee: CPUParticles3D
	var _avant := 0
	func _ready() -> void:
		add_to_group("plaques")
		r = float(o["r"]); duree = float(o["duree"])
		age = float(o.get("phase", 0.0)) * duree
		fonte = Formes.matiere(Color("4b4754"))
		Formes.pose(self, Formes.tour([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.05), Vector2(r - 0.08, 0.09), Vector2(0.0, 0.09)], 40), fonte)
		for i in 4:
			var q := r * (0.24 + 0.2 * i)
			var m := Formes.matiere(Color("6a6472"), 0.0, false)
			mats.append(m)
			Formes.pose(self, Formes.tour([Vector2(q - 0.11, 0.09), Vector2(q - 0.07, 0.13), Vector2(q + 0.07, 0.13), Vector2(q + 0.11, 0.09)], 40), m)
		fumee = CPUParticles3D.new()
		var b := SphereMesh.new()
		b.radius = 0.09; b.height = 0.18; b.radial_segments = 8; b.rings = 4
		b.material = Formes.matiere(Color("ffd9b0"), 0.6, false)
		fumee.mesh = b
		fumee.amount = 14; fumee.lifetime = 1.0
		fumee.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fumee.emission_sphere_radius = r * 0.7
		fumee.direction = Vector3.UP; fumee.spread = 8.0; fumee.gravity = Vector3.ZERO
		fumee.initial_velocity_min = 0.8; fumee.initial_velocity_max = 1.8
		fumee.scale_amount_min = 0.4; fumee.scale_amount_max = 1.0
		fumee.position.y = 0.1
		fumee.emitting = false
		add_child(fumee)
	func phase() -> int:                        # 0 : froide, 1 : elle va chauffer, 2 : brûlante
		var t := fmod(age, duree)
		return 0 if t < duree * 0.5 else (1 if t < duree * 0.5 + PRES else 2)
	func _physics_process(dt: float) -> void:
		age += dt
		var p := phase()
		var k := 0.0
		match p:
			1: k = 0.28 + 0.22 * sin(age * 26.0)
			2: k = 1.0
		for i in mats.size():
			mats[i].set_shader_parameter("teinte", Color("6a6472").lerp(Color("ff6a2c"), k))
			mats[i].set_shader_parameter("lueur", 0.75 * k)
		fonte.set_shader_parameter("teinte", Color("4b4754").lerp(Color("b2452c"), k * 0.7))
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		var pres := d.length() < 13.0
		if p != _avant:
			_avant = p
			fumee.emitting = p == 2
			if p == 1 and pres: Jeu.son("chauffe", 1.0, 0.8)
		if p == 2 and d.y > -0.3 and d.y < 0.55 and Vector2(d.x, d.z).length() < r and h.controle and not monde.occupe:
			if h.blesser(global_position + Vector3(d.x, 0, d.z) * 0.98 - h.avant() * 0.4): Jeu.son("gresille")

# ---------------------------------------------------------------- le grille-pain : les tartines descendent, il chauffe... et ping ! tout ce qui est dessus s'envole
class GrillePain extends ObjetsC.Porteur:
	const CYCLE := 4.2
	const PRET := 3.1                          # (le moment où ça saute)
	var monde
	var o: Dictionary
	var age := 0.0
	var pains: Array[Node3D] = []
	var levier: Node3D
	var lueur: ShaderMaterial
	var haut := 2.9
	var _saute := false
	func bati() -> void:
		add_to_group("grillepains")
		set_meta("matiere", "pierre")
		var email := Formes.matiere(Color("e2564a")); var acier := Formes.matiere(Color("dcd8e2")); var noir := Formes.matiere(Color("3a3440"))
		var corps := Formes.noeud(self)
		var g := CapsuleMesh.new()                                      # un pain de métal, tout rond, posé sur le flanc
		g.radius = 1.5; g.height = 5.2; g.radial_segments = 28; g.rings = 8
		Formes.pose(corps, g, email, Vector3(0, 1.45, 0), Vector3(0.98, 1.0, 1.0), Vector3(0, 0, PI / 2))
		Formes.pose(corps, Formes.boite(Vector3(4.0, 0.5, 2.5)), noir, Vector3(0, 0.25, 0))
		Formes.pose(corps, Formes.boite(Vector3(4.2, 0.32, 2.3)), acier, Vector3(0, haut - 0.15, 0))
		lueur = Formes.matiere(Color("3a3440"), 0.0, false)
		for s in [-1, 1]:
			Formes.pose(corps, Formes.boite(Vector3(3.3, 0.05, 0.62)), lueur, Vector3(0, haut + 0.005, s * 0.55))
			var n := Formes.noeud(self, Vector3(0, haut, s * 0.55))
			Formes.pose(n, Formes.boite(Vector3(2.7, 1.5, 0.34)), Formes.matiere(Color("e8b468")), Vector3(0, -0.72, 0))
			Formes.pose(n, Formes.gelule(0.24, 2.9), Formes.matiere(Color("a8672e")), Vector3(0, 0.02, 0), Vector3(1, 1, 0.85), Vector3(0, 0, PI / 2))
			pains.append(n)
		levier = Formes.noeud(self, Vector3(2.62, 1.9, 0))
		Formes.pose(levier, Formes.boite(Vector3(0.55, 0.24, 0.7)), noir)
		for s in [-1, 1]: Formes.pose(corps, Formes.cylindre(0.2, 0.2, 0.1, 14), acier, Vector3(s * 0.7, 0.9, 1.5), Vector3.ONE, Vector3(PI / 2, 0, 0))
		var b := BoxShape3D.new()
		b.size = Vector3(4.2, haut, 2.3)
		forme(b, Vector3(0, haut / 2, 0))
		var c := CapsuleShape3D.new()
		c.radius = 1.42; c.height = 5.0
		var cs := CollisionShape3D.new()
		cs.shape = c; cs.position.y = 1.42; cs.rotation.z = PI / 2
		add_child(cs)
	func _physics_process(dt: float) -> void:
		age += dt
		var t := fmod(age, CYCLE)
		var bas := smoothstep(0.55, 1.0, t) * (1.0 - smoothstep(PRET - 0.02, PRET + 0.06, t))
		var y := haut + 0.42 - 0.40 * bas
		if t > PRET and t < PRET + 0.5: y += 0.9 * sin((t - PRET) / 0.5 * PI)
		for n in pains: n.position.y = y
		levier.position.y = 2.0 - 1.1 * bas
		var k := bas * clampf((t - 1.0) / (PRET - 1.0), 0.0, 1.0)
		lueur.set_shader_parameter("teinte", Color("3a3440").lerp(Color("ff7a34"), k))
		lueur.set_shader_parameter("lueur", 0.8 * k)
		var h: Heros = monde.heros
		var d: Vector3 = h.global_position - global_position
		var pres := d.length() < 14.0
		if t < PRET: _saute = false
		if pres and t > PRET - 0.85 and fmod(t, 0.28) < dt: Jeu.son("tic", 1.5, 0.6)                # (il tictaque avant de sauter)
		if t >= PRET and not _saute:
			_saute = true
			if pres: Jeu.son("ping")
			for n in pains: Formes.particules(monde.lieu, n.global_position + Vector3.UP * 0.4, Color("c98a4c"), 5, 3.0, 0.08)
			if absf(d.x) < 2.2 and absf(d.z) < 1.35 and d.y > haut - 0.4 and d.y < haut + 1.2 and h.etat in [Heros.E.SOL, Heros.E.BAS, Heros.E.AIR, Heros.E.PILON, Heros.E.GLISSE]:
				h.etat = Heros.E.AIR
				h.vh = Vector3.ZERO
				h.rebondir(float(o.get("force", 23.0)), "ping")

# ---------------------------------------------------------------- la vapeur de la bouilloire : quand on l'a mise à chauffer, elle porte, un moment
class Vapeur extends Reveils.Geyser:
	var reste := 0.0
	var attend := 0.0
	var fini := false                          # (pour toujours)
	func construit() -> void:
		super()
		add_to_group("nuages")                  # (le même bouton que les nuages)
		add_to_group("poussees")
		air.lifetime = haut / 9.0
	func cle() -> String: return o.get("toujours", "")
	func eveil(vite: bool) -> void:
		super(vite)
		fini = true
	func viens(d: float, _retard: float) -> void:
		if fini: return
		attend = 1.3
		reste = d
		Jeu.son("bouilloire")
	func _physics_process(dt: float) -> void:
		if not fini and reste > 0.0:
			reste -= dt
			attend -= dt
			var va := attend <= 0.0 and reste > 0.0
			if va != on:
				on = va
				air.visible = true
				air.emitting = va
				Jeu.son("vent" if va else "nuage", 1.0, 0.7)
		super(dt)
	func pousse(p: Vector3) -> float: return super(p) if on else 0.0

# ---------------------------------------------------------------- une trappe dans le plancher : on la soulève, et on descend
class Trappe extends Node3D:
	var monde
	var o: Dictionary
	var volet: Node3D
	var va := false
	func _ready() -> void:
		var bois := Formes.matiere(Color("a8703c")); var clair := Formes.matiere(Color("c98a4c")); var fer := Formes.matiere(Color("5a5a68"))
		Formes.pose(self, Formes.boite(Vector3(1.9, 0.05, 1.6)), Formes.matiere(Color("8a5233")), Vector3(0, 0.02, 0))
		Formes.pose(self, Formes.boite(Vector3(1.62, 0.012, 1.32)), Formes.matiere(Color("2c2430"), 0.0, false), Vector3(0, 0.05, 0))
		for k in 3: Formes.pose(self, Formes.boite(Vector3(1.2, 0.01, 0.2)), Formes.matiere(Color("8a5233").darkened(0.25 * k), 0.0, false), Vector3(0, 0.058, 0.44 - 0.36 * k))      # (les premières marches)
		volet = Formes.noeud(self, Vector3(0, 0.07, -0.68))
		for k in 4: Formes.pose(volet, Formes.boite(Vector3(0.39, 0.07, 1.34)), clair if k % 2 else bois, Vector3(-0.6 + 0.4 * k, 0.03, 0.68))
		for z in [0.24, 1.1]: Formes.pose(volet, Formes.boite(Vector3(1.56, 0.04, 0.13)), fer, Vector3(0, 0.08, z))
		Formes.pose(volet, _anneau(), fer, Vector3(0, 0.13, 0.95))
	func _anneau() -> TorusMesh:
		var t := TorusMesh.new()
		t.inner_radius = 0.09; t.outer_radius = 0.14; t.rings = 18; t.ring_segments = 8
		return t
	func _physics_process(_dt: float) -> void:
		var h: Heros = monde.heros
		var d := h.global_position - global_position
		if va or absf(d.y) > 0.8 or Vector2(d.x, d.z).length() > 1.5 or monde.occupe or monde.histoire.scene: return
		monde.ui.invite(self, o.get("invite", "descendre"))
		if h.controle and h.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"):
			va = true
			Jeu.son("trappe")
			create_tween().tween_property(volet, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			monde.aller(o["vers"])
