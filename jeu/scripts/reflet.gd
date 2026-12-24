class_name Reflet
extends Node
# Le Reflet : un lac plat (y = 0), et deux mondes, le matin (0) et le soir (1), de chaque côté de l'eau. L'eau montre l'autre, à l'envers.
# En marchant, l'eau porte. Quand Ocre retombe dedans d'assez haut, il passe, et ressort aussi haut qu'il est tombé. Le plan : docs/reflet.md
# Dans le fichier du lieu, « cote » : "matin" ou "soir" sur les bâtis et les objets ; sans clé, ils sont des deux côtés.

const NOMS := ["matin", "soir"]
const BIT := 9                                            # les murs de l'autre côté gardent un signe : couche de collision 10 ou 11
const SEUIL := 0.9                                        # il faut tomber d'au moins cette hauteur
const SAUT_T := 0.36                                      # Saut, juste avant l'eau : on repasse (le ricochet)
const VUE_MOI := 1                                        # les calques d'image : 1 ce qui n'a pas de reflet, 2 le matin, 4 le soir
const ESSAIS := [0.0, 0.4, 0.8]
static var ici_static := -1

var monde
var ici := 0
var murs: Array[Dictionary] = []                          # {corps, cote, base, faces, cadre} ; cote -1 : des deux côtés
var objets := []                                          # {x, cote}
var haut := 0.0                                           # le point le plus haut depuis qu'il a quitté le sol (ou l'eau)
var libre := true                                         # il n'est pas encore passé depuis qu'il a touché le sol
var suite := 0                                            # combien de passages sans se poser
var passages := 0                                         # (essais)
var refus := 0
var sans := 0.0                                           # une scène l'interdit
var _saut := 9.0
var eau: StaticBody3D
var nappe: MeshInstance3D
var mat := ShaderMaterial.new()
var vue: SubViewport
var oeil := Camera3D.new()
var env := Environment.new()
var ciel := ShaderMaterial.new()
var ronds := []                                           # [x, z, âge, force] : les ronds dans l'eau
var _pas := 0.0
var _refus_t := 0.0
static var _mats := {}
signal passe(cote)
static var plein_midi := 0.0                              # pendant la scène de midi
var sonnent := [0.0, 0.0]                                 # combien de temps chaque cloche sonnera encore
var _tic := 0.0

static func num(c) -> int: return NOMS.find(c) if c is String else int(c)
static func matiere(tex: String) -> Material:             # la même matière ; dans le miroir, rien ne se voit sous l'eau
	if not _mats.has(tex):
		var m = load("res://scripts/monde.gd").matiere_bati(tex).duplicate()
		if m.shader.resource_path.ends_with("bati.gdshader"): m.shader = preload("res://shaders/bati_reflet.gdshader")
		_mats[tex] = m
	return _mats[tex]

func _ready() -> void:
	process_physics_priority = 10                         # après Ocre
	process_priority = 10                                 # après la caméra
	ici = int(monde.infos["reflet"])
	ici_static = ici
	var b := BoxShape3D.new()
	b.size = Vector3(260, 2, 260)
	eau = monde._solide(b, Vector3(0, -1, 0))
	eau.set_meta("matiere", "eau")
	nappe = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(200, 200)
	nappe.mesh = p
	mat.shader = preload("res://shaders/miroir.gdshader")
	nappe.material_override = mat
	nappe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nappe.layers = VUE_MOI
	monde.lieu.add_child(nappe)
	vue = SubViewport.new()
	vue.own_world_3d = false
	vue.handle_input_locally = false
	vue.gui_disable_input = true
	vue.msaa_3d = Viewport.MSAA_DISABLED
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS if DisplayServer.get_name() != "headless" else SubViewport.UPDATE_DISABLED
	add_child(vue)
	vue.add_child(oeil)
	oeil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	env = monde.env.duplicate()
	env.glow_enabled = false
	ciel.shader = monde.mat_ciel.shader
	var s := Sky.new()
	s.sky_material = ciel
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	s.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = s
	oeil.environment = env
	oeil.make_current()
	mat.set_shader_parameter("image", vue.get_texture())
	if Jeu.fait("midi"): _moi(true)
	_suit()

func _moi(oui: bool) -> void:                             # après midi, l'eau montre aussi Ocre et Plume
	for n in [monde.heros, monde.plume]:
		for x in n.find_children("*", "VisualInstance3D", true, false):
			if not x is Light3D: x.layers = x.layers | 6 if oui else 1

func _exit_tree() -> void:
	ici_static = -1
	_moi(false)
	monde.soleil.shadow_caster_mask = 0xFFFFFFFF
	monde.cam.oeil.cull_mask = 0xFFFFF

# ---------------------------------------------------------------- qui est de quel côté ?
func ajoute_mur(d: Dictionary, n: Node3D, corps: CollisionObject3D, faces: PackedVector3Array) -> void:
	var c := num(d["cote"]) if d.has("cote") else -1
	calque(n, 6 if c < 0 else 2 << c)
	if corps == null: return
	var cadre := AABB()
	for i in faces.size(): cadre = AABB(faces[0], Vector3.ZERO) if i == 0 else cadre.expand(faces[i])
	murs.append({"corps": corps, "cote": c, "base": corps.collision_layer, "faces": faces, "cadre": cadre})

func ajoute(x: Node3D, cote) -> void:
	var c := num(cote) if cote != null else -1
	calque(x, 6 if c < 0 else 2 << c)
	if c >= 0: objets.append({"x": x, "cote": c})

static func calque(n: Node, c: int) -> void:
	if n is VisualInstance3D and not n is Light3D: n.layers = c
	for x in n.get_children(): calque(x, c)

func regle() -> void:                                     # au chargement, puis à chaque passage
	for m in murs:
		if m["cote"] >= 0: m["corps"].collision_layer = m["base"] if m["cote"] == ici else 1 << (BIT + m["cote"])
	for o in objets.duplicate():
		if not is_instance_valid(o["x"]): objets.erase(o); continue
		var la: bool = o["cote"] == ici
		if "dort" in o["x"]: o["x"].dort = not la         # (il bouge encore dans le miroir, mais on ne le touche pas)
		else: o["x"].process_mode = Node.PROCESS_MODE_INHERIT if la else Node.PROCESS_MODE_DISABLED
	monde.cam.oeil.cull_mask = VUE_MOI | (2 << ici)
	oeil.cull_mask = 2 << (1 - ici)
	monde.soleil.shadow_caster_mask = VUE_MOI | (2 << ici)
	monde.heure("jour")
	var l := lum(1 - ici)
	env.ambient_light_color = Jeu.connue(l[2])
	env.ambient_light_energy = l[3]
	env.fog_light_color = Jeu.connue(l[4])
	env.fog_depth_end = monde.env.fog_depth_end
	ciel.set_shader_parameter("lac", 2.0 - ici)
	monde.mat_ciel.set_shader_parameter("lac", 1.0 + ici)
	mat.set_shader_parameter("soir", float(ici))

# couleur et force du soleil, couleur et force de l'ambiance, brume, nuit
static func lum(c: int) -> Array:
	if plein_midi > 0.0: return [Color(1.0, 0.97, 0.86), 0.46, Color(0.86, 0.92, 1.0), 0.66, Color(0.84, 0.93, 0.98), 0.0]
	if c == 0: return [Color(1.0, 0.86, 0.66), 0.36, Color(0.93, 0.88, 0.98), 0.62, Color(0.99, 0.86, 0.78), 0.0]
	return [Color(0.86, 0.70, 1.0), 0.28, Color(0.66, 0.62, 1.0), 0.62, Color(0.60, 0.44, 0.72), 0.0]

# ---------------------------------------------------------------- le passage
const EN_AIR := [Heros.E.AIR, Heros.E.AVION, Heros.E.PILON]
func _physics_process(dt: float) -> void:
	var h: Heros = monde.heros
	var p := h.global_position
	_refus_t = maxf(0.0, _refus_t - dt)
	sans = maxf(0.0, sans - dt)
	_saut = 0.0 if h._appui("saut") else _saut + dt
	_cloches(dt)
	if h.etat in EN_AIR: haut = maxf(haut, p.y)
	else:
		haut = p.y
		libre = true
		suite = 0
	var pret := pret_a_passer(h)
	eau.collision_layer = 0 if pret and h.vy < 0.5 else 1
	if pret and h.vy < 0.0 and p.y <= 0.03: traverse()
	elif p.y < -0.4 and h.etat not in EN_AIR: h.placer(Vector3(p.x, 0.05, p.z), h.cap)      # (jamais sous l'eau)

func pret_a_passer(h: Heros) -> bool:
	return h.etat in EN_AIR and haut > SEUIL and sans <= 0.0 and (libre or _saut < SAUT_T)

func traverse() -> void:
	var h: Heros = monde.heros
	var vers := 1 - ici
	var d = place(h.global_position, vers)
	if d == null: _toc(h); return
	passages += 1
	suite += 1
	var fort := haut
	var g := Heros.G_MONTE * h.pesanteur / Engine.physics_ticks_per_second
	var vite: float = g * 0.5 + sqrt(g * g * 0.25 + 2.0 * Heros.G_MONTE * h.pesanteur * fort)      # (il remonte exactement d'où il est tombé)
	var ricochet := not libre
	eclabousse(h.global_position, clampf(fort / 5.0, 0.6, 2.4))
	ici = vers
	ici_static = ici
	h.global_position = Vector3(h.global_position.x, 0.03, h.global_position.z) + d
	h._saute(vite, h.vh * (0.8 if ricochet else 0.45), "haut", false)
	h.reset_physics_interpolation()
	libre = false
	_saut = 9.0
	haut = 0.0
	eau.collision_layer = 1
	regle()
	eclabousse(h.global_position, clampf(fort / 5.0, 0.6, 2.4))
	Jeu.son("traverse", 1.12 if ici == 0 else 0.92, 0.9)
	monde.cam.retourne()
	passe.emit(ici)

func _toc(h: Heros) -> void:
	refus += 1
	libre = false
	haut = 0.0
	eau.collision_layer = 1
	h.global_position.y = 0.03
	h._saute(5.0, h.vh * 0.3, "haut", false)
	eclabousse(h.global_position, 0.5)
	Jeu.son("toc", 0.8, 0.8)
	if _refus_t <= 0.0: Jeu.message.emit("Toc ! Il y a quelque chose, de l'autre côté.", 1.8)
	_refus_t = 2.0

func place(p: Vector3, vers: int):                        # la place de sortir, ou un petit pas à côté
	var proches := murs.filter(func(m): return m["cote"] == vers and m["cadre"].grow(1.6).has_point(p + Vector3.UP * 0.8))
	if proches.is_empty(): return Vector3.ZERO
	for r in ESSAIS:
		for i in (1 if r == 0.0 else 8):
			var d: Vector3 = Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * r
			if _libre(p + d, vers, proches): return d
	return null

func _libre(p: Vector3, vers: int, proches: Array) -> bool:
	for m in proches:
		for y in [0.3, 1.2]: if Couches.dedans(p + Vector3.UP * y, m): return false
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.32; c.height = 1.4
	q.shape = c
	q.transform.origin = p + Vector3.UP * 0.76
	q.collision_mask = 1 << (BIT + vers)
	return monde.heros.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func met(c: int) -> void:                                 # sans passer par l'eau (une scène, un essai)
	ici = c
	ici_static = c
	libre = true
	regle()

# ---------------------------------------------------------------- l'image : la même caméra, sous l'eau, la tête en bas
const MIROIR := Vector3(1, -1, 1)
func _suit() -> void:
	var c: Camera3D = monde.cam.oeil
	var s := Basis.from_scale(MIROIR)
	var t := c.global_transform
	oeil.global_transform = Transform3D(s * t.basis.orthonormalized() * s, t.origin * MIROIR)
	oeil.fov = c.fov
	oeil.near = maxf(0.1, c.near)
	oeil.far = c.far
	var taille := Vector2(get_viewport().get_visible_rect().size if DisplayServer.get_name() == "headless" else Vector2(get_viewport().size))
	var k := 0.66 if Jeu.reglages["dessin"] > 0.5 else 0.4
	var v := Vector2i(maxi(64, int(taille.x * k)), maxi(64, int(taille.y * k)))
	if vue.size != v: vue.size = v

func rond(p: Vector3, f: float) -> void:
	ronds.append([p.x, p.z, 0.0, f])
	if ronds.size() > 10: ronds.pop_front()
func eclabousse(p: Vector3, f: float) -> void:
	rond(p, f)
	Formes.particules(monde.lieu, Vector3(p.x, 0.1, p.z), Color("e8f6ff"), int(12 + 8 * f), 3.5 + 2.2 * f, 0.10)
	Formes.particules(monde.lieu, Vector3(p.x, 0.1, p.z), Color("ffd0a8") if ici == 0 else Color("b9a4ff"), int(6 + 5 * f), 3.0 + 1.8 * f, 0.08)

func _process(dt: float) -> void:
	_suit()
	var h: Heros = monde.heros
	var p := h.get_global_transform_interpolated().origin
	if p.y < 0.12 and h.is_on_floor() and h.v > 0.6:
		_pas += h.v * dt
		if _pas > 1.5: _pas = 0.0; rond(p, 0.22)
	var l := PackedVector4Array()
	for r in ronds: r[2] += dt
	ronds = ronds.filter(func(r): return r[2] < 1.8)
	for i in 10: l.append(Vector4(ronds[i][0], ronds[i][1], ronds[i][2], ronds[i][3]) if i < ronds.size() else Vector4(0, 0, 9, 0))
	mat.set_shader_parameter("ronds", l)
	mat.set_shader_parameter("moi", Vector4(p.x, p.y, p.z, 1.0 if h.visible and not h.cache else 0.0))

# ---------------------------------------------------------------- midi : la cloche du matin et celle du soir, en même temps
func cloche_sonne(c: int) -> void:
	if Jeu.fait("midi") or monde.histoire.scene: return
	sonnent[c] = ObjetsR.Cloche.DUREE
	_tic = 0.0
	if sonnent[1 - c] > 0.0: midi()
	else: Jeu.message.emit("La cloche du %s sonne ! Vite, l'autre : plonge !" % NOMS[c], 3.5)
func _cloches(dt: float) -> void:
	for c in 2:
		if sonnent[c] <= 0.0: continue
		sonnent[c] = maxf(0.0, sonnent[c] - dt)
		_tic -= dt
		if _tic <= 0.0 and sonnent[c] > 0.4:
			_tic = 1.5 if sonnent[c] > 5.0 else 0.75
			Jeu.son("cloche", 1.0 if c == 0 else 0.8, 0.22 + 0.5 * sonnent[c] / ObjetsR.Cloche.DUREE)
		if sonnent[c] <= 0.0: Jeu.message.emit("La cloche du %s s'est tue." % NOMS[c], 2.0); Jeu.son("menu", 0.6)

func soeur(qui: String) -> Node3D:
	for x in get_tree().get_nodes_in_group("jumelles"): if x.qui == qui: return x
	return null

const TOUR := Vector3(0, 21, -58)
func arrivee() -> void:
	var his: Histoire = monde.histoire
	his._debut()
	Jeu.faire("reflet")
	his.vol(his.vue(Vector3(10, 7, 78), Vector3(0, 6, 0)), his.vue(Vector3(5, 4.2, 47), Vector3(-1, 3, -20)), 8.0)
	await his.attend(2.4)
	await his.dit([["plume", "Oh... Un lac tout plat. Il n'y a pas une ride. On entend presque le papier.", "emerveille"], ["plume", "C'est le matin, ici. Ça sent la rosée. Attends, regarde dans l'eau, Ocre."]])
	his.vol(his.vue(Vector3(4.0, 3.4, 40), Vector3(0, -1, 22)), his.vue(Vector3(1.6, 3.0, 36), Vector3(0, -2.0, 20)), 6.0)
	await his.attend(1.6)
	await his.dit([["plume", "Dans l'eau, c'est le soir. Et là, il y a une petite île... qui n'est pas au-dessus !"]])
	monde.heros.placer(Vector3(0, 0.6, 38.0), PI)
	var b := soeur("brune")
	if b: b.global_position = Vector3(0, 0.5, 35.5)
	his.plan(Vector3(2.2, 3.4, 37.4), Vector3(0.2, -0.6, 33.2))
	await his.attend(1.4)
	await his.dit([["plume", "Et nous ? On n'est même pas dedans. C'est quelqu'un d'autre, à ta place ! Elle te fait signe, la tête en bas."],
		["plume", "Il y a une maison, derrière nous. Quelqu'un saura peut-être nous expliquer."]])
	his._fin()
	monde.cam.derriere()

func midi() -> void:
	var his: Histoire = monde.histoire
	var h: Heros = monde.heros
	his._debut()
	sans = 999.0
	sonnent = [0.0, 0.0]
	Jeu.faire("midi")
	Jeu.couper_musique(0.4)
	Jeu.son("cloche"); Jeu.son("cloche", 0.8)
	h.placer(Vector3(TOUR.x, 21.3, TOUR.z + 3.5), 0.0)
	his.plan(Vector3(7, 25, -40), TOUR + Vector3.UP * 2.0)
	for i in 3:
		await his.attend(0.75)
		for x in get_tree().get_nodes_in_group("cloches_midi"): x._coup = 0.0
		Jeu.son("cloche"); Jeu.son("cloche", 0.8)
	await his.dit([["plume", "Les deux ! Elles sonnent toutes les deux ! Ocre, regarde le soleil : il ne sait plus où se mettre !"]])
	await monde.ui.blanc(1.0, 0.7)
	plein_midi = 1.0
	Jeu.son("pigment")
	regle()
	monde.cam.oeil.cull_mask = VUE_MOI | 6               # à midi, les deux mondes sont là en même temps
	oeil.cull_mask = 7
	var a := soeur("aube"); var b := soeur("brune")
	for x in [a, b]: x.set_physics_process(false); Reflet.calque(x, 6)
	a.global_position = Vector3(-1.5, 0.02, 33.4); b.global_position = Vector3(1.5, 0.02, 33.4)
	a.rotation.y = PI / 2; b.rotation.y = -PI / 2
	his.vol(his.vue(Vector3(6.5, 5.0, 40.5), Vector3(0, 1.0, 33.4)), his.vue(Vector3(0.6, 1.5, 38.0), Vector3(0, 0.8, 33.4)), 7.0)
	await monde.ui.blanc(0.0, 0.9)
	await his.attend(1.6)
	await his.dit([["aube", "...Brune ?"], ["brune", "...Aube ? Tu es à l'endroit !"]])
	for x in [[a, -0.42], [b, 0.42]]: create_tween().tween_property(x[0], "global_position:x", x[1], 0.05 if Jeu.vite else 0.7).set_trans(Tween.TRANS_SINE)
	await his.attend(0.8)
	Jeu.son("vermillon", 1.2)
	Formes.particules(monde.lieu, Vector3(0, 1.2, 33.4), Color("ff8fa8"), 26, 4.5, 0.12)
	a._joie = 2.6; b._joie = 2.6
	_danse(a, b)
	await his.attend(1.4)
	await his.dit([["brune", "Tu es plus petite que dans l'eau."], ["aube", "C'est toi qui penches."], ["brune", "Tu restes dîner ?"], ["aube", "Déjeuner, tu veux dire !"],
		["brune", "...Il est midi. On n'a qu'à dire : à table."], ["aube", "Ocre, viens là ! On n'a pas grand-chose. Mais on a un truc à nous. On le fait depuis toujours, sur l'eau."]])
	await monde.ui.blanc(1.0, 0.5)
	plein_midi = 0.0
	his.apres_midi()                                     # (le lieu se recharge, et ce script avec lui)
func _danse(a: Node3D, b: Node3D) -> void:                # elles sautent de joie, bras en l'air
	for i in 160:
		if not is_instance_valid(a) or not is_instance_valid(b): return
		for x in [a, b]: x.age += 1.0 / 60; x._anime(1.0 / 60, monde.heros, true, 0.0, false)
		await get_tree().physics_frame

# ---------------------------------------------------------------- ce qu'elles disent
var _n := {"aube": 0, "brune": 0}
func parle(qui: String) -> void:
	var his: Histoire = monde.histoire
	Jeu.son("parle", 1.15 if qui == "aube" else 0.95)
	var e := func(i: int) -> bool: return Jeu.a("eclats", "reflet", i)
	if not Jeu.fait("vu_" + qui) and not Jeu.fait("midi"):
		Jeu.faire("vu_" + qui)
		if qui == "aube":
			await his.dit([["aube", "Bonjour ! Tu as les cheveux tout secs. Tu n'es pas encore passé de l'autre côté, toi."], ["aube", "Ici, c'est toujours le matin. Là-dessous, c'est toujours le soir. C'est chez Brune, ma soeur jumelle."],
				["aube", "Garance ne savait pas s'il fallait peindre le lac le matin ou le soir. Alors elle a peint les deux, dos à dos. Il n'y a que l'eau entre nous."],
				["aube", "Si tu marches dessus, elle te porte. Mais si tu sautes et que tu retombes dedans... hop ! Et tu ressors aussi haut que tu es tombé. Toujours."], ["plume", "Et votre soeur, elle vient vous voir ?"],
				["aube", "On a essayé cent fois. Quand je saute, elle saute aussi. On se croise dans l'eau, juste le bout du nez... et chacune se retrouve chez l'autre."]])
		else:
			await his.dit([["brune", "Ah ! C'est toi qui marches sur ma tête depuis tout à l'heure ?"], ["brune", "Moi, c'est Brune. Ici, c'est le soir, et ça sent la soupe. Chez Aube, ça sent la tartine. Elle me l'a dit avec des gestes."],
				["brune", "Tu vois la tour ? Il y a une cloche en haut. Et une autre, la même, chez ma soeur. Elles n'ont jamais sonné ensemble."], ["brune", "Garance disait : ce jour-là, il sera midi. Et midi, c'est à tout le monde."]])
		return
	var l := []
	if Jeu.fait("midi"):
		l = [[["aube", "Le matin, on dort chez moi. Le soir, on dort chez elle."], ["brune", "On ne dort plus du tout, en fait."]], [["brune", "Elle met du sucre dans la soupe."], ["aube", "Et elle, du sel sur les tartines !"]],
			[["aube", "Tu te vois dans l'eau, maintenant ? C'est nous qui avons demandé."]]] if qui == "aube" else [[["brune", "Elle ronfle. Dans l'eau, ça ne s'entendait pas."], ["aube", "C'est toi !"]], [["brune", "On garde la cloche pour les grandes occasions. Les dimanches. Et les mardis."]]]
	elif not e.call(0): l = [[[qui, "Au bout du ponton, il y a quelque chose qui brille. Mais pas au-dessus. En dessous !"]]]
	else:
		if not e.call(1): l.append([["aube", "Le grand plongeoir, là-bas ? Personne n'a jamais su sur quoi il donnait."]] if qui == "aube" else [["brune", "J'ai une île, là-haut, dans le ciel. Trop haute pour moi. Aube a bien un plongeoir, mais je ne vois pas le rapport."]])
		if not e.call(4): l.append([["aube", "Le gros rocher rond n'a pas de porte. J'ai fait trois fois le tour."]] if qui == "aube" else [["brune", "Le gros rocher rond est ouvert, chez moi. Il y a un bassin au milieu, et de quoi grimper."]])
		if not e.call(2): l.append([[qui, "Des pierres qui flottent, à l'ouest. Une sur deux est chez moi. L'autre moitié... tu devines."]])
		if not e.call(3): l.append([[qui, "Tu sais faire des ricochets ? On appuie sur « %s » juste avant l'eau, et on ne se pose jamais. Il y a des ronds pour s'entraîner, à l'est." % Jeu.touche("saut")]])
		if not e.call(5): l.append([[qui, "La tour a la moitié de ses marches ici, et l'autre moitié chez ma soeur. En haut, une cloche de chaque côté. Il faudrait être deux... ou très rapide."]])
		if not e.call(6): l.append([[qui, "Des perles, il y en a dans les deux lacs. Regarde sous tes pieds quand tu marches !"]])
		if l.is_empty(): l = [[[qui, "Tu as tout trouvé ? Alors reste un peu. L'eau est bonne."]]]
	await his.dit(l[_n[qui] % l.size()])
	_n[qui] += 1

func conseil() -> String:
	var e := func(i: int) -> bool: return Jeu.a("eclats", "reflet", i)
	if not Jeu.fait("vu_aube") and not Jeu.fait("vu_brune") and not Jeu.fait("midi"): return "La petite dame, devant la maison ! Elle saura nous dire ce que c'est que cette eau."
	if not e.call(0): return "Au bout du ponton, il y a un éclat dans l'eau. Mais rien au-dessus. Saute dans l'eau, pour voir ?"
	var l := []
	if not e.call(1): l.append("Plus on tombe de haut, plus on ressort haut. Et il y a un plongeoir de douze mètres, juste là...")
	if not e.call(2): l.append("Les pierres qui flottent, à l'ouest : une ici, la suivante de l'autre côté. Regarde dans l'eau avant de plonger !")
	if not e.call(3): l.append("Les ronds, à l'est : cours, saute dans le premier, et appuie sur « %s » juste avant de toucher l'eau. Encore et encore !" % Jeu.touche("saut"))
	if not e.call(4): l.append("Le cratère est fermé le matin, et ouvert le soir. Il doit y avoir un moyen d'entrer par le bassin, au milieu.")
	if not e.call(5): l.append("La tour : quand il n'y a plus de marche, c'est que la suite est de l'autre côté. Et les cloches... il faut qu'elles sonnent ensemble !" if not Jeu.fait("midi") else "Il y a un éclat sur le balcon de la tour !")
	if not e.call(6): l.append("Pas de vent, ici. Pas un souffle ! Je ne pourrai pas te porter. Mais il reste des perles, des deux côtés.")
	if l.is_empty(): return "On a tout, ici ! On pourrait rester pour la soupe. Et pour les tartines."
	_n["plume"] = int(_n.get("plume", -1)) + 1
	return l[_n["plume"] % l.size()]
