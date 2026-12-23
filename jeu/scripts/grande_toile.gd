class_name GrandeToile
extends StaticBody3D
# La fin du jeu : la grande toile vide, posée au sol. On marche dessus et on peint ; sous la peinture apparaît le monde entier.
# À moitié peinte, le reste vient tout seul. La première tache, elle, reste. (Attention, ce fichier raconte la fin.)

static var en_cours: GrandeToile = null              # (le pinceau passe par elle tant qu'on peint : voir heros.gd)
const PX := 0.25                                     # la taille d'une case, en mètres
const LARGE := 1.55
const ASSEZ := 0.50
const PAS := Vector2(6.8, 1.9)                       # la signature, depuis le coin en bas à droite

var monde
var o: Dictionary
var l := 44.0
var p := 33.0
var mode := "vide"                                   # vide (rien encore), peint (on peint), fini
var mat: ShaderMaterial
var t := 0.0
var couvert := 0
var nx := 0
var nz := 0
var _img: Image
var _ages: Image
var _tex: ImageTexture
var _tex_age: ImageTexture
var _sale := false

static func matiere() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grande_toile.gdshader")
	m.set_shader_parameter("monde", load("res://assets/textures/toile_monde.webp"))
	return m

func _ready() -> void:
	add_to_group("grande_toile")
	name = "grande_toile"
	l = float(o["l"]); p = float(o["p"])
	collision_layer = 1
	set_meta("matiere", "papier")
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(l, 0.6, p)
	f.shape = b
	f.position.y = -0.26
	add_child(f)
	nx = int(l / PX); nz = int(p / PX)
	_img = Image.create(nx, nz, false, Image.FORMAT_RGBA8)
	_ages = Image.create(nx, nz, false, Image.FORMAT_RF)
	_ages.fill(Color(-9.0, 0, 0))
	_tex = ImageTexture.create_from_image(_img)
	_tex_age = ImageTexture.create_from_image(_ages)
	mat = matiere()
	mat.set_shader_parameter("masque", _tex)
	mat.set_shader_parameter("age", _tex_age)
	mat.set_shader_parameter("taille", Vector2(l, p))
	var q := PlaneMesh.new()
	q.size = Vector2(l, p)
	Formes.pose(self, q, mat, Vector3(0, 0.045, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Jeu.fait("chapitre6"): remets(self, mat, l, p); mode = "fini"
	elif Jeu.fait("garance_vue"): ouvre()
	if monde.heros.has_signal("impact"): monde.heros.impact.connect(_choc)
func _exit_tree() -> void:
	if en_cours == self: en_cours = null; monde.cam.dessus = null; monde.cam.recul_dessus = 14.6; monde.cam.suivi_dessus = 0.24

# la toile finie, telle qu'on l'a peinte : la tache à sa place, et la signature
static func remets(n: Node3D, m: ShaderMaterial, l_: float, p_: float, debout := false) -> void:
	m.set_shader_parameter("tout", 999.0)
	var c: Dictionary = Jeu.partie["choix"]
	var q: Array = c.get("tache", [-6.0, 4.0, 2.4, 1.0, "ffcb3d"])
	m.set_shader_parameter("tache", Vector4(q[0], q[1], q[2], q[3]))
	m.set_shader_parameter("tache_c", Color(str(q[4])))
	signe(n, m, l_, p_, int(c.get("signature", 0)), debout)

const NOMS := ["Garance", "Garance et Ocre", ""]
static func signe(n: Node3D, m: ShaderMaterial, l_: float, p_: float, qui: int, debout := false) -> Label3D:
	var ou := Vector2(l_ / 2 - PAS.x * l_ / 44.0, p_ / 2 - PAS.y * l_ / 44.0)
	if qui == 2:
		m.set_shader_parameter("tache2", Vector4((ou.x + 3.4 * l_ / 44.0) * 44.0 / l_, (ou.y - 0.3 * l_ / 44.0) * 44.0 / l_, 1.15, 4.0))
		return null
	var x := Label3D.new()
	x.name = "signature"
	x.text = NOMS[qui]
	x.font = load("res://assets/polices/patrick-hand-latin-400-normal.woff2")
	x.font_size = 150; x.outline_size = 0
	x.pixel_size = 0.0125 * l_ / 44.0
	x.modulate = Color("3b2b4a")
	x.shaded = false
	x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_child(x)
	if debout: x.position = Vector3(ou.x, -ou.y, 0.02); x.rotation.z = 0.07
	else: x.position = Vector3(ou.x, 0.09, ou.y); x.rotation = Vector3(-PI / 2, 0.07, 0)
	return x

func ouvre() -> void:                                # Garance a parlé : on peut peindre
	mode = "peint"
	en_cours = self
	monde.cam.recul_dessus = 17.0; monde.cam.suivi_dessus = 0.72

func dedans(q: Vector3) -> bool:
	var d := q - global_position
	return mode == "peint" and absf(d.x) < l / 2 and absf(d.z) < p / 2 and absf(d.y) < 2.5
func part() -> float: return float(couvert) / float(nx * nz)

func peins(q: Vector3, c: String, r := LARGE, vive := Color.BLACK) -> void:
	var d := q - global_position
	var co: Color = vive if vive != Color.BLACK else monde.heros.couleur_vive()
	if not Jeu.fait("tache"):
		monde.finale.premiere_tache(self, Vector2(d.x, d.z), c, co)
		return
	var cx := (d.x + l / 2) / PX; var cz := (d.z + p / 2) / PX
	var k := int(ceilf(r / PX)) + 1
	for j in range(maxi(0, int(cz) - k), mini(nz, int(cz) + k + 1)):
		for i in range(maxi(0, int(cx) - k), mini(nx, int(cx) + k + 1)):
			var e := Vector2(i + 0.5 - cx, j + 0.5 - cz).length() * PX
			var a := clampf((r - e) / 0.55 + 0.35, 0.0, 1.0)
			if a <= 0.0: continue
			var v := _img.get_pixel(i, j)
			if a > v.a or a > 0.8:
				if v.a < 0.45 and maxf(a, v.a) >= 0.45: couvert += 1
				var f := maxf(a, v.a)
				_img.set_pixel(i, j, Color(co.r * f, co.g * f, co.b * f, f))
				if v.a < 0.45: _ages.set_pixel(i, j, Color(t, 0, 0))
	_sale = true
	monde.finale.toile_avance(self)

func _choc(q: Vector3) -> void:                      # une attaque au sol : une grosse éclaboussure
	var c: String = monde.heros.couleur
	if not is_inside_tree() or c == "" or not dedans(q): return
	Jeu.son("splotch", 0.8)
	Formes.particules(monde.lieu, q + Vector3.UP * 0.4, monde.heros.couleur_vive(), 40, 8.0, 0.16)
	peins(q, c, 3.1)

func _physics_process(dt: float) -> void:
	t += dt
	mat.set_shader_parameter("maintenant", t)
	if _sale:
		_sale = false
		_tex.update(_img); _tex_age.update(_ages)
	if mode != "peint" or not Jeu.fait("tache"): return
	var h: Heros = monde.heros
	if monde.histoire.scene or monde.occupe: monde.cam.dessus = null; return
	var ici := dedans(h.global_position)
	if ici and monde.cam.dessus == null: monde.cam.lacet = 0.0
	monde.cam.dessus = global_position if ici else null

func vient(ou: Vector2, d := 4.5) -> void:           # le reste, tout seul
	mode = "fini"
	if en_cours == self: en_cours = null
	monde.cam.dessus = null
	mat.set_shader_parameter("tout_ou", ou)
	create_tween().tween_method(func(k: float): mat.set_shader_parameter("tout", k), 0.0, 62.0, 0.05 if Jeu.vite else d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

# ---------------------------------------------------------------- Garance, assise devant sa toile vide
class Assise extends StaticBody3D:
	var monde
	var o: Dictionary
	var corps := Corps.new("garance", true)
	var debout := 0.0
	var leve := false
	var vers = null                                  # un point à regarder
	var age := 0.0
	var _joie := 0.0
	func _ready() -> void:
		add_to_group("garance_assise")
		collision_layer = 1
		var c := CollisionShape3D.new()
		var k := CylinderShape3D.new()
		k.radius = 0.42; k.height = 1.6
		c.shape = k
		c.position.y = 0.8
		add_child(c)
		add_child(corps)
		if Jeu.fait("tache"): debout = 1.0; leve = true; position.x += 1.2
	func _physics_process(dt: float) -> void:
		age += dt
		_joie = maxf(0.0, _joie - dt)
		corps.vit(dt)
		debout = move_toward(debout, 1.0 if leve else 0.0, dt * 0.8)
		var k := smoothstep(0.0, 1.0, debout)
		corps.position.y = -0.30 * (1.0 - k)
		var os := corps.os
		os["torse"].vers(Vector3(lerpf(0.30, 0.0, k) + 0.02 * sin(age * 1.4), 0, 0), 0.2)
		os["tete"].vers(Vector3(lerpf(0.28, -0.05, k), 0.10 * sin(age * 0.5) * (1.0 - k), 0.05 * sin(age * 0.8)), 0.1)
		for s in [["G", 1.0], ["D", -1.0]]:
			var joie := _joie > 0.0
			os["bras" + s[0]].vers(Vector3(-2.5 + 0.3 * sin(age * 9.0), 0, s[1] * 0.4) if joie else Vector3(lerpf(-0.75, 0.05, k), 0, s[1] * lerpf(0.05, 0.12, k)), 0.15)
			os["avbras" + s[0]].vers(Vector3(-0.4, 0, 0) if joie else Vector3(lerpf(-0.85, -0.25, k), 0, 0), 0.15)
		if vers != null:
			var d: Vector3 = vers - global_position
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-3.0 * dt))
		var e: Vector3 = monde.heros.global_position - global_position
		if Vector2(e.x, e.z).length() < 2.6 and absf(e.y) < 1.5 and not monde.occupe and not monde.histoire.scene and Jeu.fait("garance_vue"):
			monde.ui.invite(self)
			if monde.heros.controle and monde.heros.etat == Heros.E.SOL and Input.is_action_just_pressed("parler"): monde.finale.parle_garance(self)
	func saute() -> void: _joie = 2.0

# ---------------------------------------------------------------- la place vide, dans le dessin d'enfant
class Place extends Node3D:
	var monde
	var o: Dictionary
	func _ready() -> void:
		add_to_group("place_vide")
		if Jeu.fait("chapitre6"):                    # quelqu'un l'a redessiné
			var c := Corps.new("ocre")
			add_child(c)
			c.scale = Vector3(1.1, 1.1, 0.10)
			c.position.z = -0.02
			c.os["brasG"].rotation = Vector3(0, 0, 0.95)
			c.os["brasD"].rotation = Vector3(0, 0, -0.80)
	func _physics_process(_dt: float) -> void:
		if Jeu.fait("place_vue") or Jeu.fait("chapitre6") or monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		if not h.controle or h.etat != Heros.E.SOL or h.global_position.z > global_position.z + 6.5 or h.global_position.z < global_position.z - 9.0: return
		monde.finale.la_place(self)
