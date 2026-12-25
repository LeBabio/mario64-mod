class_name Couches
extends Node
# Sépia : trois couches de peinture au même endroit. 3 le blanc (dessus), 2 la peinture, 1 l'esquisse (dessous).
# Un coup de couteau gratte la couche du dessus ; sous l'esquisse il n'y a que la toile, alors le blanc recoule : 3, 2, 1, 3...
# Les bâtis et les objets du lieu portent une clé « couches » : celles où ils existent. Sans clé, ils sont partout.
# « quand » : une étape de la partie ; le bâti n'arrive qu'une fois qu'elle est faite. « avant » : il disparaît quand elle est faite.

const NOMS := ["", "L'esquisse", "La peinture", "Le blanc"]
const BIT := 9                                            # les murs endormis gardent un signe : couche de collision 10, 11 ou 12
const DUREE := 0.42
const PORTEE := 150.0                                     # le cercle s'arrête là : au-delà, la brume

static var ici_static := 0                                # (pour ceux qui n'ont pas le monde sous la main)

var monde
var ici := 3
var avant := 3
var k := 1.0                                              # l'avancée du cercle
var ou := Vector3.ZERO
var murs: Array[Dictionary] = []                          # {n, corps, p, base, quand, avant, faces, cadre}
var objets := []                                          # {x, p} : les objets qui ne vivent pas dans toutes les couches
var coups := 0                                            # (essais)
var refus := 0
var _refus_t := 0.0
var _a_revoir := false
static var _mats := {}

static func bits(l) -> int: return int(l.reduce(func(a, c): return int(a) | (1 << (int(c) - 1)), 0))

static func matiere(tex: String, p: int) -> Material:     # la même matière, découpée selon la couche
	var cle := "%s/%d" % [tex, p]
	if not _mats.has(cle):
		var m = load("res://scripts/monde.gd").matiere_bati(tex).duplicate()
		if tex != "eau":
			m.shader = preload("res://shaders/bati_couche.gdshader")
			m.set_shader_parameter("presence", p)
		_mats[cle] = m
	return _mats[cle]

func _ready() -> void:
	ici = int(monde.infos["couches"])
	if Jeu.fait("chapitre5"): ici = 2
	avant = ici
	_shader()
	ici_static = ici
	Jeu.compte_change.connect(func(): _a_revoir = true)   # une étape, un éclat : un mur a pu arriver ou partir

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("couche", Vector4.ZERO)
	if monde.couches == self or monde.couches == null: ici_static = 0

func ajoute_mur(d: Dictionary, n: Node3D, corps: CollisionObject3D, faces: PackedVector3Array) -> void:
	var cadre := AABB()
	for i in faces.size(): cadre = AABB(faces[0], Vector3.ZERO) if i == 0 else cadre.expand(faces[i])
	var p: int = bits(d["couches"]) if d.has("couches") else 7
	murs.append({"n": n, "corps": corps, "p": p, "base": corps.collision_layer if corps else 1, "quand": d.get("quand", ""), "avant": d.get("avant", ""), "faces": faces, "cadre": cadre})

func ajoute(x: Node3D, couches: Array, quand := "") -> void:           # un objet : endormi et caché quand sa couche n'est pas là (ou son étape pas encore faite)
	objets.append({"x": x, "p": bits(couches), "quand": quand, "avant": ""})

func _la(p: int, c: int) -> bool: return (p & (1 << (c - 1))) != 0
func _prevu(m: Dictionary) -> bool: return (m["quand"] == "" or monde.vrai(m["quand"])) and (m["avant"] == "" or not monde.vrai(m["avant"]))

func regle(vite := true) -> void:                         # qui est là ? les murs tout de suite, les objets avec le cercle
	for m in murs:
		var la := _prevu(m)
		m["la"] = la
		m["n"].visible = la and (_la(m["p"], ici) or k < 1.0 and _la(m["p"], avant))
		if m["corps"]: m["corps"].collision_layer = ((m["base"] if _la(m["p"], ici) else 0) | (m["p"] << BIT)) if la else 0
	monde.eaux = monde.infos["eaux"] if ici == 2 else []
	if vite: _objets()

func _objets() -> void:
	for o in objets.duplicate():
		if not is_instance_valid(o["x"]): objets.erase(o); continue
		var oui: bool = _la(o["p"], ici) and _prevu(o)
		o["x"].visible = oui
		o["x"].process_mode = Node.PROCESS_MODE_INHERIT if oui else Node.PROCESS_MODE_DISABLED      # (ses collisions s'endorment avec lui)

func _shader() -> void:
	RenderingServer.global_shader_parameter_set("couche", Vector4(avant, ici, 9999.0 if k >= 1.0 else pow(k, 1.6) * PORTEE, k))
	RenderingServer.global_shader_parameter_set("couche_ou", ou)

# ---------------------------------------------------------------- le coup de couteau
func gratte(force := 0) -> bool:
	var h: Heros = monde.heros
	var vers := force if force > 0 else 3 if ici == 1 else ici - 1
	if vers == ici: return true
	var d = place(h.global_position, vers)
	if d == null:
		refus += 1
		Jeu.son("menu", 0.45)
		Jeu.son("toc", 0.8, 0.7)
		if _refus_t <= 0.0: Jeu.message.emit("Il y a un mur, là-dessous.", 1.6)
		_refus_t = 1.2
		return false
	coups += 1
	if d != Vector3.ZERO:
		h.global_position += d
		h.reset_physics_interpolation()
	avant = ici
	ici = vers
	ici_static = ici
	k = 0.0
	ou = h.global_position + Vector3.UP * 0.8
	regle(false)
	_shader()
	if h.etat in [Heros.E.CORNICHE, Heros.E.GRIMPE, Heros.E.NAGE]: h.lache()
	Jeu.son("gratte", {1: 0.86, 2: 1.0, 3: 0.68}[vers] * randf_range(0.97, 1.03), 0.9)
	if vers == 3: Jeu.son("splotch", 0.62, 0.5)
	h.modele.gratte()
	Formes.particules(monde.lieu, h.global_position + h.avant() * 0.7 + Vector3.UP, [Color.WHITE, Color("e9d3a4"), Color("fffdf6"), Color("c98a52")][avant], 18, 6.0, 0.12)
	monde.jour_doux(0.4)
	monde.ui.couche(ici)
	monde.histoire.gratte(ici)
	return true

func met(c: int) -> void:                                 # sans discuter (il est tombé, une scène commence...)
	if c == ici: return
	avant = c; ici = c; ici_static = c; k = 1.0
	regle(); _shader()
	monde.heure("jour")
	monde.ui.couche(c)

func _process(dt: float) -> void:
	_refus_t = maxf(0.0, _refus_t - dt)
	if _a_revoir: _a_revoir = false; regle(k >= 1.0)
	if k >= 1.0: return
	var moitie := k < 0.12
	k = 1.0 if Jeu.vite else minf(1.0, k + dt / DUREE)
	if moitie and k >= 0.12: _objets()                    # les objets changent pendant que le cercle passe
	if k >= 1.0: regle()
	_shader()

func _physics_process(_dt: float) -> void:
	var h: Heros = monde.heros
	if not h.controle or monde.occupe or monde.histoire.scene or h.etat in [Heros.E.FIGE, Heros.E.BLESSE, Heros.E.VENT, Heros.E.OMBRE]: return
	if Input.is_action_just_pressed("gratter") and not Input.is_action_pressed("peindre") or Input.is_action_just_pressed("parler") and not h.is_on_floor() and h.etat != Heros.E.NAGE:
		var b: Node = get_tree().get_first_node_in_group("tampon")
		if b and b.attend_le_couteau() and b.separe(): return
		gratte()

# ---------------------------------------------------------------- « il y a un mur, là-dessous »
const ESSAIS := [Vector3.ZERO, Vector3(0, 0.3, 0), Vector3(0, 0.65, 0), Vector3(0, 1.0, 0)]
# où Ocre tiendra-t-il dans l'autre couche ? rend un petit décalage, ou null s'il n'y a pas la place
func place(p: Vector3, vers: int):
	var l := ESSAIS.duplicate()
	for r in [0.4, 0.75]:
		for i in 8:
			l.append(Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * r)
			l.append(Vector3(cos(i * PI / 4) * r, 0.5, sin(i * PI / 4) * r))
	var proches := murs.filter(func(m): return m["la"] and m["corps"] and _la(m["p"], vers) and m["cadre"].grow(1.6).has_point(p + Vector3.UP * 0.7))
	for d in l:
		if _libre(p + d, vers, proches, d != Vector3.ZERO): return d
	return null

func _libre(p: Vector3, vers: int, proches: Array, bouge: bool) -> bool:
	for m in proches:
		if m["p"] == 7 and not bouge: continue
		for y in [0.35, 1.2]: if dedans(p + Vector3.UP * y, m): return false
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.27; c.height = 1.22
	q.shape = c
	q.transform.origin = p + Vector3.UP * 0.82
	q.collision_mask = (1 << (BIT + vers - 1)) | (1 if bouge else 0)
	q.exclude = [monde.heros.get_rid()]
	for r in monde.heros.get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b: Object = r["collider"]
		if b == null: continue
		var m = murs.filter(func(x): return x["corps"] == b)
		if m.is_empty():                                  # (un objet, une caisse : seulement si on se décale)
			if bouge: return false
			continue
		if not _la(m[0]["p"], vers): continue             # ce mur-là s'en va
		if _la(m[0]["p"], ici) and not bouge: continue    # on le touchait déjà
		return false
	return true

# à l'intérieur d'un volume fermé ? on compte les faces traversées, avec leur sens (les volumes peuvent se recouvrir)
static func dedans(p: Vector3, m: Dictionary) -> bool:
	if not m["cadre"].has_point(p): return false
	var f: PackedVector3Array = m["faces"]
	var u := Vector3(0.137, 0.968, 0.211)
	var s := 0
	for i in range(0, f.size(), 3):
		var a := f[i]; var b := f[i + 1]; var c := f[i + 2]
		if maxf(a.y, maxf(b.y, c.y)) < p.y: continue
		if Geometry3D.ray_intersects_triangle(p, u, a, b, c) == null: continue
		s += 1 if (b - a).cross(c - a).dot(u) > 0.0 else -1
	return s != 0
