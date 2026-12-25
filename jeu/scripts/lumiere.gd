class_name Eclairage
extends Node
# La fin du jeu : la lumière. Trois verres dans une lanterne : rouge 1, vert 2, bleu 4. Ensemble, ils font du blanc.
# Un vitrail n'existe que si la lumière qu'il reçoit contient toute sa couleur ; sinon il n'en reste que le plomb, et on passe au travers.
# Les lampes gardent le verre qu'on leur donne ; un deuxième coup avec le même verre les éteint. Le plan : docs/dernier_tableau.md
# Ce noeud n'existe que dans les lieux qui ont des vitraux, des lampes ou un phare, une fois la lanterne en main.

const R := 1
const V := 2
const B := 4
const VERRES := {"rouge": R, "vert": V, "bleu": B}
const NOMS := {0: "aucune lumière", 1: "rouge", 2: "verte", 4: "bleue", 3: "jaune", 6: "turquoise", 5: "rose", 7: "blanche"}
const TEINTES := {0: Color("8f8a9e"), 1: Color("ff5748"), 2: Color("4fd15e"), 4: Color("4a86ff"), 3: Color("ffd630"), 6: Color("2fdcd8"), 5: Color("ff68cf"), 7: Color("fffaf0")}
const PORTEE := 15.0
const GENRES := ["vitrail", "lampe", "phare"]
const NB := 8                                             # la lanterne, et les sept lampes les plus proches

static var ici_static := 0

var monde
var verre := 0
var lampes: Array[Node3D] = []
var coups := 0
var mode := 0.5                                           # 0,5 : un lieu en couleurs ; 1 : sur du blanc ; 2 : la nuit
var _objet: Node3D
var _verre_mat: ShaderMaterial
var _t := 0.0

static func utile(infos: Dictionary) -> bool:
	return Jeu.fait("lanterne") and infos["objets"].any(func(o): return o["genre"] in GENRES)
static func a_soi() -> Array: return VERRES.keys().filter(func(k): return Jeu.fait("verre_" + k))

static func creer(o: Dictionary, w) -> Node3D:
	var x: Node3D
	match o["genre"]:
		"vitrail": x = Vitrail.new()
		"lampe": x = Lampe.new()
		"phare": x = Phare.new()
		"verre": x = Verre.new()
		_: return null
	x.monde = w
	x.o = o
	return x

func _ready() -> void:
	mode = float(monde.infos.get("lumiere", 0.5))
	var l := a_soi()
	if not l.is_empty():
		var k: int = int(Jeu.partie["etapes"].get("verre_en_main", 0))
		verre = k if l.any(func(n): return VERRES[n] == k) else VERRES[l[-1]]
	_objet = Node3D.new()                                 # la lanterne : Plume la tient
	add_child(_objet)
	_objet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_verre_mat = lanterne(_objet)
	_teinte()
	_shader()

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("feux", Vector4.ZERO)
	for i in NB: RenderingServer.global_shader_parameter_set("feu%d" % i, Vector4.ZERO)

static func lanterne(n: Node3D) -> ShaderMaterial:
	var or_ := Formes.matiere(Color("c9922e"))
	or_.set_shader_parameter("vivant", 1.0)
	var m := Formes.matiere(Color.WHITE, 0.9)
	m.set_shader_parameter("vivant", 1.0)
	var t := TorusMesh.new()
	t.inner_radius = 0.075; t.outer_radius = 0.10
	Formes.pose(n, t, or_, Vector3(0, 0.0, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
	Formes.pose(n, Formes.cylindre(0.13, 0.03, 0.09, 12), or_, Vector3(0, -0.13, 0))
	Formes.pose(n, Formes.cylindre(0.10, 0.10, 0.22, 12), m, Vector3(0, -0.28, 0))
	Formes.pose(n, Formes.cylindre(0.13, 0.13, 0.05, 12), or_, Vector3(0, -0.41, 0))
	for i in 4: Formes.pose(n, Formes.cylindre(0.014, 0.014, 0.24, 6), or_, Vector3(cos(TAU * i / 4), 0, sin(TAU * i / 4)) * 0.112 + Vector3(0, -0.28, 0))
	return m

# ---------------------------------------------------------------- la lumière qui arrive quelque part
func en(p: Vector3) -> int:                               # en un point
	return sur(p, Vector3.ZERO, Basis.IDENTITY)
func sur(p: Vector3, demi: Vector3, b: Basis) -> int:     # sur un volume : il suffit qu'il soit touché
	var l := 0
	var h: Vector3 = monde.heros.global_position + Vector3.UP * 0.8
	if verre and _loin(h, p, demi, b) < PORTEE: l |= verre
	for x in lampes: if x.couleur and _loin(x.foyer(), p, demi, b) < x.portee: l |= x.couleur
	return l
static func _loin(de: Vector3, p: Vector3, demi: Vector3, b: Basis) -> float:
	var q := b.inverse() * (de - p)
	return (q - q.clamp(-demi, demi)).length()

func change(vers := 0) -> void:                           # le verre suivant : rouge, vert, bleu, rouge...
	var l := a_soi()
	if l.is_empty(): return
	var k := l.find_custom(func(n): return VERRES[n] == verre)
	var n: int = vers if vers else VERRES[l[(k + 1) % l.size()]]
	if n == verre:
		Jeu.son("verre", 1.25, 0.4)
		return
	verre = n
	coups += 1
	Jeu.partie["etapes"]["verre_en_main"] = verre
	Jeu.son("verre", {R: 0.84, V: 1.0, B: 1.19}[verre], 0.9)
	_teinte()
	_t = 1.0
	monde.ui.lumiere(verre)
	Formes.particules(monde.lieu, _objet.global_position + Vector3.DOWN * 0.25, TEINTES[verre], 10, 3.0, 0.08)
	if monde.finale: monde.finale.verre_change()

func _teinte() -> void:
	if verre == 0: _verre_mat.set_shader_parameter("teinte", Color("6b6577")); return
	_verre_mat.set_shader_parameter("teinte", TEINTES[verre])

func _process(dt: float) -> void:
	_t = maxf(0.0, _t - dt * 2.6)
	var pl: Node3D = monde.plume
	_objet.visible = pl.visible and pl.corps.visible and not monde.heros.plane
	_objet.global_position = pl.global_position + Vector3(0, -0.12, 0)
	_objet.rotation = Vector3(0.10 * sin(pl.age * 3.1), pl.rotation.y, 0.14 * sin(pl.age * 2.3))
	_objet.scale = Vector3.ONE * (1.0 + 0.5 * _t)
	_shader()

func _shader() -> void:
	var h: Vector3 = monde.heros.get_global_transform_interpolated().origin + Vector3.UP * 0.8
	RenderingServer.global_shader_parameter_set("feux", Vector4(mode, 0, 0, 0))
	RenderingServer.global_shader_parameter_set("feu0", Vector4(h.x, h.y, h.z, 100.0 * verre + PORTEE) if verre else Vector4.ZERO)
	var l: Array = lampes.filter(func(x): return x.couleur != 0)
	if l.size() > NB - 1: l.sort_custom(func(a, b): return a.global_position.distance_squared_to(h) < b.global_position.distance_squared_to(h))
	for i in NB - 1:
		var v := Vector4.ZERO
		if i < l.size():
			var f: Vector3 = l[i].foyer()
			v = Vector4(f.x, f.y, f.z, 100.0 * l[i].couleur + l[i].portee)
		RenderingServer.global_shader_parameter_set("feu%d" % (i + 1), v)

func _physics_process(_dt: float) -> void:
	ici_static = verre
	var h: Heros = monde.heros
	if not h.controle or monde.occupe or monde.histoire.scene or h.etat in [Heros.E.FIGE, Heros.E.BLESSE]: return
	if Input.is_action_just_pressed("gratter") and not Input.is_action_pressed("peindre") or Input.is_action_just_pressed("parler") and not h.is_on_floor() and h.etat != Heros.E.NAGE: change()

# ---------------------------------------------------------------- un vitrail : une dalle ronde, une dalle carrée, un mur
class Vitrail extends AnimatableBody3D:
	var monde
	var o: Dictionary
	var c := 1                                            # ce qu'il lui faut
	var demi := Vector3(1.2, 0.15, 1.2)
	var plein := false
	var k := 0.0
	var mat: ShaderMaterial
	var _a := Vector3.ZERO
	var _age := 0.0
	func _ready() -> void:
		add_to_group("vitraux")
		sync_to_physics = false
		c = int(o["c"])
		var t: Array = o.get("taille", [1.2, 0.15, 1.2])  # demi-dimensions ; « rond » : x est le rayon
		demi = Vector3(t[0], t[1], t[2])
		var rond: bool = o.get("rond", false)
		var s := CollisionShape3D.new()
		if rond:
			var cy := CylinderShape3D.new()
			cy.radius = demi.x; cy.height = demi.y * 2
			s.shape = cy
		else:
			var bo := BoxShape3D.new()
			bo.size = demi * 2
			s.shape = bo
		add_child(s)
		collision_layer = 0
		collision_mask = 0
		set_meta("matiere", "verre")
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/vitrail.gdshader")
		mat.set_shader_parameter("teinte", Eclairage.TEINTES[c])
		mat.set_shader_parameter("demi", demi)
		mat.set_shader_parameter("rond", rond)
		mat.set_shader_parameter("signe", c)
		mat.set_shader_parameter("graine", fposmod(position.x * 3.7 + position.z * 1.3, 17.0))
		mat.set_shader_parameter("sombre", float(monde.infos.get("lumiere", 0.5)) > 1.5 or o.get("sombre", false))
		var maille: Mesh = Formes.cylindre(demi.x, demi.x, demi.y * 2, 40) if rond else Formes.boite(demi * 2)
		var mi := Formes.pose(self, maille, mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_a = position
	func allume() -> bool:
		if monde.lumiere == null: return false
		return (monde.lumiere.sur(global_position, demi, global_basis) & c) == c
	func _dedans() -> bool:                               # il ne se referme pas sur Ocre
		var q: Vector3 = to_local(monde.heros.global_position + Vector3.UP * 0.75)
		var e := demi + Vector3(0.36, 0.70, 0.36)
		return absf(q.x) < e.x and absf(q.y) < e.y and absf(q.z) < e.z
	func _physics_process(dt: float) -> void:
		if o.has("va"):                                   # il va et vient
			_age += dt
			var v := Vector3(o["va"][0], o["va"][1], o["va"][2])
			position = _a + v * (0.5 - 0.5 * cos(TAU * (_age / float(o.get("duree", 5.0)) + float(o.get("phase", 0.0)))))
		var oui := allume()
		if oui and not plein:
			if not _dedans():
				plein = true
				collision_layer = 1
				if k < 0.2 and global_position.distance_to(monde.heros.global_position) < 22.0: Jeu.son("vitrail", 0.9 + 0.05 * (int(absf(_a.x) + absf(_a.z)) % 7), 0.35)
		elif not oui and plein:
			plein = false
			collision_layer = 0
		var but := 1.0 if plein else 0.35 if oui else 0.0
		if k != but:
			k = move_toward(k, but, dt / 0.16)
			mat.set_shader_parameter("allume", k)

# ---------------------------------------------------------------- une lampe : elle garde le verre qu'on lui donne
class Lampe extends StaticBody3D:
	var monde
	var o: Dictionary
	var couleur := 0
	var portee := 9.0
	var rayon := 0.9
	var haut := 2.3
	var mat: ShaderMaterial
	var _t := 0.0
	func cle() -> String: return "lampe_%s_%d" % [monde.nom, int(o["id"])]
	func foyer() -> Vector3: return global_position + Vector3.UP * haut
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("lampes")
		portee = float(o.get("portee", 9.0))
		var fer := Formes.matiere(Color("4a4560")); var or_ := Formes.matiere(Color("d9a23a"))
		mat = Formes.matiere(Color("b9b3c6"), 0.25)
		for m in [fer, or_, mat]: m.set_shader_parameter("vivant", 1.0)
		Formes.pose(self, Formes.tour([Vector2(0, 0), Vector2(0.62, 0), Vector2(0.60, 0.14), Vector2(0.30, 0.24), Vector2(0.13, 0.42), Vector2(0.10, 1.30), Vector2(0.17, 1.42), Vector2(0.10, 1.52), Vector2(0.10, 1.72), Vector2(0.34, 1.86), Vector2(0.30, 1.94), Vector2(0, 1.94)], 18), fer)
		Formes.pose(self, Formes.boule(0.46, 20), mat, Vector3(0, haut, 0))
		for i in 3:
			var n := Formes.noeud(self, Vector3(0, haut, 0))
			n.rotation.y = TAU * i / 3.0
			var t := TorusMesh.new()
			t.inner_radius = 0.455; t.outer_radius = 0.50
			Formes.pose(n, t, or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(self, Formes.tour([Vector2(0.30, 0), Vector2(0.24, 0.10), Vector2(0.06, 0.20), Vector2(0.08, 0.28), Vector2(0, 0.34)], 14), or_, Vector3(0, haut + 0.40, 0))
		var s := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.40; c.height = 2.7
		s.shape = c; s.position.y = 1.35
		add_child(s)
		collision_layer = 1
		couleur = int(o.get("fixe", Jeu.partie["etapes"].get(cle(), int(o.get("c", 0)))))
		if monde.lumiere: monde.lumiere.lampes.append(self)
		_montre()
	func _montre() -> void:
		mat.set_shader_parameter("teinte", Eclairage.TEINTES[couleur] if couleur else Color("b9b3c6"))
		mat.set_shader_parameter("lueur", 1.0 if couleur else 0.1)
	func frappe(_genre: String, _h) -> void:
		if _t > 0.0 or monde.lumiere == null: return
		_t = 0.35
		if o.has("fixe"): Jeu.son("toc", 1.4); Jeu.message.emit("Celle-ci ne change pas de verre.", 1.6); return
		if monde.lumiere.verre == 0: Jeu.son("toc", 1.4); return
		couleur = 0 if couleur == monde.lumiere.verre else monde.lumiere.verre
		Jeu.partie["etapes"][cle()] = couleur
		Jeu.sauver()
		_montre()
		Jeu.son("lampe", {0: 0.7, 1: 0.9, 2: 1.0, 4: 1.12}[couleur], 0.9)
		if couleur: Formes.particules(monde.lieu, foyer(), Eclairage.TEINTES[couleur], 22, 5.0)
		if monde.finale: monde.finale.lampe_changee(self)
	func _physics_process(dt: float) -> void: _t = maxf(0.0, _t - dt)

# ---------------------------------------------------------------- un verre de couleur, au pied de son phare
class Verre extends Node3D:
	var monde
	var o: Dictionary
	var _age := 0.0
	var tourne: Node3D
	func _ready() -> void:
		var k: String = o["couleur"]
		if Jeu.fait("verre_" + k): queue_free(); return
		var m := Formes.matiere(Eclairage.TEINTES[Eclairage.VERRES[k]], 0.8)
		var or_ := Formes.matiere(Color("d9a23a"))
		for x in [m, or_]: x.set_shader_parameter("vivant", 1.0)
		tourne = Formes.noeud(self, Vector3(0, 1.2, 0))
		Formes.pose(tourne, Formes.cylindre(0.42, 0.42, 0.07, 32), m, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		var t := TorusMesh.new()
		t.inner_radius = 0.40; t.outer_radius = 0.50
		Formes.pose(tourne, t, or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		Formes.pose(tourne, Formes.boule(0.08), or_, Vector3(0, 0.55, 0))
	func _physics_process(dt: float) -> void:
		if tourne == null or not is_instance_valid(tourne): return
		_age += dt
		tourne.rotation.y = _age * 1.6
		tourne.position.y = 1.2 + 0.10 * sin(_age * 2.2)
		var h: Heros = monde.heros
		if h.controle and not monde.histoire.scene and h.global_position.distance_to(global_position) < 1.4:
			tourne = null
			monde.finale.verre.call_deferred(o["couleur"], self)

# ---------------------------------------------------------------- un phare : la grosse lampe en haut d'une tour ; son verre, puis un rayon jusqu'au ciel
class Phare extends StaticBody3D:
	var monde
	var o: Dictionary
	var rayon := 1.3
	var couleur := "rouge"
	var mat: ShaderMaterial
	var tete: Node3D
	var jet: Node3D
	var _a := 0.0
	func allume() -> bool: return Jeu.fait("phare_" + couleur)
	func _ready() -> void:
		add_to_group("frappable")
		add_to_group("phares")
		couleur = o["couleur"]
		var or_ := Formes.matiere(Color("d9a23a")); var fer := Formes.matiere(Color("4a4560"))
		mat = Formes.matiere(Color("cfcad8"), 0.15)
		for m in [or_, fer, mat]: m.set_shader_parameter("vivant", 1.0)
		Formes.pose(self, Formes.tour([Vector2(0, 0), Vector2(0.75, 0), Vector2(0.72, 0.22), Vector2(0.40, 0.34), Vector2(0.34, 0.62), Vector2(0, 0.62)], 22), fer)
		tete = Formes.noeud(self, Vector3(0, 1.35, 0))
		Formes.pose(tete, Formes.boule(0.72, 24), mat)
		for i in 4:
			var t := TorusMesh.new()
			t.inner_radius = 0.71; t.outer_radius = 0.77
			var n := Formes.noeud(tete)
			n.rotation.y = PI * i / 4.0
			Formes.pose(n, t, or_, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		var s := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.72; c.height = 2.1
		s.shape = c; s.position.y = 1.05
		add_child(s)
		collision_layer = 1
		if allume(): montre(true)
	func montre(vite: bool) -> void:
		var k: Color = Eclairage.TEINTES[Eclairage.VERRES[couleur]]
		mat.set_shader_parameter("teinte", k)
		mat.set_shader_parameter("lueur", 1.0)
		jet = Eclairage.faisceau(self, k, 260.0)
		jet.position = Vector3(0, 1.35, 0)
		if not vite:
			jet.scale = Vector3(1, 0.01, 1)
			create_tween().tween_property(jet, "scale", Vector3.ONE, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	func frappe(_genre: String, _h) -> void:
		if allume() or monde.histoire.scene: return
		if monde.lumiere == null: Jeu.son("toc", 0.8); Jeu.message.emit("La grosse lampe est éteinte.", 1.8); return
		if monde.lumiere.verre != Eclairage.VERRES[couleur]:
			Jeu.son("toc", 0.8)
			Jeu.message.emit("Il lui faut du %s." % couleur, 1.8)
			return
		Jeu.faire("phare_" + couleur)
		montre(false)
		monde.finale.phare.call_deferred(self)
	func _process(dt: float) -> void:
		if allume(): _a += dt; tete.rotation.y = _a * 0.8

static func faisceau(n: Node3D, c: Color, haut: float, r0 := 0.45, r1 := 3.2) -> Node3D:      # un rayon de lumière, debout
	var x := Formes.noeud(n)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rayon.gdshader")
	m.set_shader_parameter("teinte", c)
	m.render_priority = 101
	var mi := Formes.pose(x, Formes.cylindre(r0, r1, haut, 24), m, Vector3(0, haut / 2, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 500.0
	return x

# les rayons des phares allumés, vus de loin : on les voit de partout dehors
const AZIMUTS := {"bourg": {"rouge": 36.0, "vert": -34.0, "bleu": 172.0}, "grandpays": {"rouge": 80.0, "vert": -84.0, "bleu": 176.0}, "vallee": {"rouge": 40.0, "vert": -40.0},
	"collines": {"rouge": 95.0, "bleu": 150.0}, "fete": {"vert": -100.0, "bleu": 140.0}}      # degrés depuis le nord (-z), vers l'est
static func lointains(w) -> void:
	if not AZIMUTS.has(w.nom): return
	for k in AZIMUTS[w.nom]:
		if not Jeu.fait("phare_" + k): continue
		var a: float = deg_to_rad(AZIMUTS[w.nom][k])
		var x := faisceau(w.lieu, TEINTES[VERRES[k]], 320.0, 2.2, 9.0)
		x.name = "rayon_" + k
		x.position = Vector3(sin(a), 0, -cos(a)) * 230.0 + Vector3(0, -30, 0)
