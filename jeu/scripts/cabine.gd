class_name Cabine
extends SubViewportContainer
# Une petite scène à part, dans les menus : Ocre, sur une estrade, essaie ce qu'on lui montre.

var _vue := SubViewport.new()
var ocre: Mannequin

func _init(w, taille := Vector2i(250, 330)) -> void:
	stretch = true
	custom_minimum_size = taille
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vue.own_world_3d = true
	_vue.transparent_bg = true
	_vue.msaa_3d = Viewport.MSAA_4X
	_vue.size = taille
	add_child(_vue)
	ocre = Mannequin.new(w)
	_vue.add_child(ocre)

func montre(porte: Dictionary, geste := "") -> void:     # ce qu'il porte ; geste : "peint" quand il essaie un pinceau, "content" quand on l'achète
	ocre.modele.habille(porte)
	if geste == "peint": ocre.essai = 1.7
	if geste == "content": ocre.etat = Heros.E.FIGE; ocre.t = 0.0; ocre.essai = 0.0

# il imite ce que le modèle lit sur le héros (comme rival.gd)
class Mannequin extends Node3D:
	const E = Heros.E
	var niveau
	var etat := E.SOL
	var t := 0.0
	var cap := 0.0
	var v := 0.0
	var vh := Vector3.ZERO
	var vy := 0.0
	var velocity := Vector3.ZERO
	var figure := ""
	var coup := 0.0
	var coup_n := 0
	var peint := false
	var derape := 0.0
	var invincible := 0.0
	var cache := false
	var vie := 6
	var t_sol := 9.0
	var _colle := false
	var _monte := -1.0
	func avant() -> Vector3: return Vector3(sin(cap), 0, cos(cap))
	func couleur_vive() -> Color: return niveau.heros.couleur_vive() if niveau.heros.couleur != "" else Color("b9b0a6")
	func _rayon(_a: Vector3, _b: Vector3) -> Dictionary: return {"position": Vector3.ZERO}      # (il est sur son estrade, pas au bord du vide)
	var modele: Node3D
	var essai := 0.0
	var _age := 0.0
	func _init(w) -> void:
		niveau = w
		modele = preload("res://scripts/heros_modele.gd").new()
	func _ready() -> void:
		var o := Camera3D.new()
		o.fov = 33.0
		o.position = Vector3(0.0, 1.25, 4.3)
		o.basis = Basis.looking_at(Vector3(-0.04, 0.84, 0) - o.position)
		add_child(o)
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.85, -0.55, 0)
		l.light_color = Color(1, 0.96, 0.88); l.light_energy = 0.60
		add_child(l)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_CLEAR_COLOR
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.86, 0.88, 1.0); we.environment.ambient_light_energy = 0.62
		add_child(we)
		for q in [[0.98, 0.12, -0.07, "b9774a"], [0.88, 0.03, -0.01, "f0d6a8"]]:      # une petite estrade de bois
			var c := CylinderMesh.new()
			c.top_radius = q[0]; c.bottom_radius = q[0]; c.height = q[1]; c.radial_segments = 40
			var m: ShaderMaterial = Formes.matiere(Color(q[3])).duplicate()
			m.set_shader_parameter("vivant", 1.0)
			Formes.pose(self, c, m, Vector3(0, q[2], 0))
		modele._cherche = INF                                # (il ne regarde pas ce qui se passe dans l'autre monde)
		add_child(modele)
	func _process(dt: float) -> void:
		dt = minf(dt, 0.05)
		_age += dt; t += dt; coup = maxf(0.0, coup - dt)
		if etat == E.FIGE and t > 1.5: etat = E.SOL; t = 0.0
		essai = maxf(0.0, essai - dt)
		peint = essai > 0.0
		if peint or etat == E.FIGE: modele.tenue = 2.2
		cap = lerp_angle(cap, -0.55 if peint else 0.35 * sin(_age * 0.7), 1.0 - exp(-4.0 * dt))
		modele.rotation.y = cap
		modele.anime(self, dt)

# une figurine sur son socle : celui dont on lit l'histoire, dans le carnet
class Figurine extends SubViewportContainer:
	var _vue := SubViewport.new()
	var _socle := Node3D.new()
	var corps: Node3D
	var _age := 0.0
	var _saute := 0.0
	func _init(taille := Vector2i(230, 250)) -> void:
		stretch = true
		custom_minimum_size = taille
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		_vue.own_world_3d = true
		_vue.transparent_bg = true
		_vue.msaa_3d = Viewport.MSAA_4X
		_vue.size = taille
		add_child(_vue)
		var o := Camera3D.new()
		o.fov = 30.0
		o.position = Vector3(0.0, 1.15, 3.7)
		o.basis = Basis.looking_at(Vector3(0, 0.60, 0) - o.position)
		_vue.add_child(o)
		var l := DirectionalLight3D.new()
		l.rotation = Vector3(-0.85, -0.55, 0)
		l.light_color = Color(1, 0.96, 0.88); l.light_energy = 0.60
		_vue.add_child(l)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_CLEAR_COLOR
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.86, 0.88, 1.0); we.environment.ambient_light_energy = 0.62
		_vue.add_child(we)
		_vue.add_child(_socle)
		var c := CylinderMesh.new()
		c.top_radius = 0.72; c.bottom_radius = 0.76; c.height = 0.10; c.radial_segments = 40
		var m: ShaderMaterial = Formes.matiere(Color("f0d6a8")).duplicate()
		m.set_shader_parameter("vivant", 1.0)
		Formes.pose(_socle, c, m, Vector3(0, -0.05, 0))
	func montre(modele: String, connu: bool, couronne := false) -> void:
		if corps: corps.queue_free()
		if modele == "@cocotte":                          # (elle n'est pas sculptée : elle est pliée)
			corps = Node3D.new()
			_socle.add_child(corps)
			Formes.pose(corps, ObjetsL.Cocotte.pliage(), Formes.matiere(Color("fbf3dc")))
			corps.scale = Vector3.ONE * 1.05; corps.position.y = 0.0; corps.rotation.y = 0.9
			modulate = Color.WHITE if connu else Color(0.10, 0.06, 0.14, 0.35)
			_saute = 1.0 if connu else 0.0
			return
		if modele == "@mouchette":                        # (ni elle : elle est en laiton)
			corps = ObjetsN.Mouchette.new()
			_socle.add_child(corps)
			corps.scale = Vector3.ONE * 0.80; corps.position.y = 0.10
			modulate = Color.WHITE if connu else Color(0.10, 0.06, 0.14, 0.35)
			_saute = 1.0 if connu else 0.0
			return
		corps = Corps.new(modele, true)
		_socle.add_child(corps)
		if couronne: ObjetsH.couronne(corps)
		var b := AABB()                                   # à la taille du socle, qu'il soit moineau ou baleine
		for x in corps.find_children("*", "MeshInstance3D", true, false): b = x.get_aabb() if b.size == Vector3.ZERO else b.merge(x.get_aabb())
		var e := minf(1.28 / maxf(0.2, b.end.y - minf(0.0, b.position.y)), 1.25 / maxf(0.2, b.size.x))
		corps.scale = Vector3.ONE * e
		corps.position.y = -b.position.y * e if b.position.y < -0.05 or b.position.y > 0.1 else 0.0
		corps.regle("vivant", 1.0)
		modulate = Color.WHITE if connu else Color(0.10, 0.06, 0.14, 0.35)
		_saute = 1.0 if connu else 0.0
	func _process(dt: float) -> void:
		_age += dt
		_saute = maxf(0.0, _saute - dt * 2.4)
		_socle.rotation.y = 0.40 * sin(_age * 0.7)
		if corps is Corps: corps.vit(dt)
		_socle.position.y = 0.16 * absf(sin(_saute * PI))
