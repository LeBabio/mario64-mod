class_name Matin
# Du réveil jusqu'au jaune : c'est encore la leçon. Un seul chemin, un seul ennemi, un seul point de couleur, tout en haut du clocher.
# Plume vole devant et attend ; si l'on s'éloigne, elle rappelle, sans insister : les curieux ont le droit de regarder partout.
const CHEMIN := [Vector2(0.6, 56), Vector2(1.6, 51), Vector2(-1.3, 43), Vector2(1.4, 34), Vector2(0.2, 25), Vector2(0.6, 14), Vector2(6.8, 5.0), Vector2(9.0, -6.5), Vector2(16.0, -16.0), Vector2(23.0, -23.2), Vector2(28.0, -29.6)]
const PRES := 13.0                     # plus loin que ça de la rue, on se promène

static func creer(o: Dictionary, monde) -> Node3D:
	match o["genre"]:
		"premiere": return Premiere.new(monde)
		"guide": return Guide.new(monde)
		"point_jaune": return PointJaune.new(float(o.get("r", 5.0)), float(o.get("devant", 0.0)))
	return null

static func objectif(monde) -> String:
	if monde.nom != "clocher": return "Suivre Plume jusqu'au clocher : il reste un point jaune, tout en haut"
	if Jeu.fait("tache_reveillee"): return "Rallumer la Lanterne"
	return "Réveiller la tache couchée sur la Lanterne" if Jeu.fait("dormeuse_vue") else "Monter tout en haut du clocher"
static func conseil(hi) -> String:
	if hi.monde.nom == "clocher":
		if Jeu.fait("tache_reveillee"): return "Elle est partie ! Vite, la Lanterne, avant que la goutte refroidisse !"
		if Jeu.fait("dormeuse_vue"): return ["Elle dort comme une pierre. Il faudrait un sacré vacarme pour la réveiller... Dis, la cloche, là, elle a une corde !",
			"Tire la corde, puis attends que la poignée remonte tout en haut, et tire encore. Trois fois de suite, sans perdre l'élan !"][hi.suite("cloche", 2)]
		return "Monte de corniche en corniche. Quand il n'y en a plus, prends le grand engrenage : il tourne, il t'emmènera de l'autre côté."
	if hi.monde.nom.begins_with("maison_"): return "Tout est au crayon, ici aussi. On reviendra quand on y verra clair ! Le point jaune est en haut du clocher."
	return "Le point jaune, tout en haut du clocher ! Traverse la place, puis prends la rue pavée qui monte. Je vole devant."

# --- la première tache, au milieu de la rue : grise, et rien à lui faire, sauf lui sauter sur la tête
class Premiere extends Node3D:
	var monde
	var x: Objets.Tache
	var sautee := false
	var _apres := 0.0
	func _init(m) -> void: monde = m
	func _ready() -> void: _pose()
	func _pose() -> void:
		x = Objets.Tache.new(monde)
		x.position = Vector3.UP * 0.1
		x.sage = not Jeu.fait("tache_vue")
		x.set_meta("genre", "tache"); x.set_meta("code", get_meta("code", ""))
		add_child(x)
	func _physics_process(dt: float) -> void:
		if not is_instance_valid(x) or x.is_queued_for_deletion(): _pose(); return
		if monde.occupe or monde.histoire.scene: return
		var h: Heros = monde.heros
		var d := h.global_position - x.global_position; d.y = 0.0
		if not Jeu.fait("tache_vue"):
			if d.length() < 9.0 and h.etat == Heros.E.SOL: _rencontre()
			return
		if Jeu.fait("tache_passee"): return
		if x.mode == "sonnee" and not sautee:
			sautee = true
			Jeu.message.emit("Elle voit des étoiles ! Vite, on passe !", 3.0)
		_apres += dt
		if (sautee and d.length() > 6.5 or d.length() > 13.0 and h.global_position.z < global_position.z) and h.etat == Heros.E.SOL and _apres > 1.0: _passee()
	func _rencontre() -> void:
		var hi = monde.histoire; var h: Heros = monde.heros
		hi._debut()
		Jeu.faire("tache_vue")
		var p := x.global_position
		var d := h.global_position - p; d.y = 0.0; d = d.normalized()
		h.cap = atan2(-d.x, -d.z)
		h.figer()
		monde.plume.but = h.global_position + d.cross(Vector3.UP) * 1.2 + Vector3.UP * 2.0
		hi.plan(p + d * 4.6 + d.cross(Vector3.UP) * 2.0 + Vector3.UP * 1.7, p + Vector3.UP * 0.5)
		x.vy = 6.0
		Jeu.son("menu", 0.6, 0.6)
		await hi.dit([["plume", "Attends ! Là, au milieu de la rue... Une tache. D'habitude, elles ont une couleur. Et elles sont de meilleure humeur.", "surpris"],
			["plume", "Ton pinceau est vide : on ne peut rien lui faire. Mais regarde sa tête, elle est toute molle. Saute-lui dessus, et on file !"]])
		h.liberer()
		hi._fin()
		monde.cam.derriere()
		x.sage = false
		Jeu.message.emit("« %s » : sauter sur sa tête" % Jeu.touche("saut"), 3.5)
	func _passee() -> void:
		Jeu.faire("tache_passee"); Jeu.sauver()
		await monde.histoire.dit([["plume", "Elle n'a rien, elle s'est déjà relevée. " if sautee else "On l'a semée !", "content"],
			["plume", "On ne peut que s'enfuir. Si seulement on avait du jaune..."]])

# --- Plume montre le chemin
class Guide extends Node3D:
	const RAPPELS := ["Par ici ! Le point jaune est en haut du clocher.", "Tu veux regarder partout ? Moi aussi. Mais il va s'éteindre, tu crois ?", "Le clocher est par là, derrière la place !"]
	var monde
	var pts: Array[Vector3] = []
	var au_loin := 0.0
	var dits := 0
	var _pause := 25.0
	var _mene := false
	func _init(m) -> void: monde = m
	func _ready() -> void:
		for q in CHEMIN:
			var a := Vector3(q.x, 40.0, q.y)
			var r: Dictionary = monde.heros._rayon(a, a + Vector3.DOWN * 80.0)
			pts.append(Vector3(q.x, r.position.y if not r.is_empty() else 1.0, q.y))
	func _au(s: float) -> Vector3:                         # le point de la rue, à s mètres du départ
		for i in pts.size() - 1:
			var l := pts[i].distance_to(pts[i + 1])
			if s <= l: return pts[i].lerp(pts[i + 1], s / l)
			s -= l
		return pts[-1]
	func _ou(p: Vector3) -> Vector2:                       # (où l'on en est, et à quelle distance de la rue)
		var mieux := Vector2(0, 1e9); var s := 0.0
		for i in pts.size() - 1:
			var a := pts[i]; var b := pts[i + 1]
			var u := Vector2(b.x - a.x, b.z - a.z)
			var k := clampf(Vector2(p.x - a.x, p.z - a.z).dot(u) / u.length_squared(), 0.0, 1.0)
			var d := Vector2(p.x - lerpf(a.x, b.x, k), p.z - lerpf(a.z, b.z, k)).length()
			if d < mieux.y: mieux = Vector2(s + k * a.distance_to(b), d)
			s += a.distance_to(b)
		return mieux
	func _physics_process(dt: float) -> void:
		var pl: Plume = monde.plume
		if monde.occupe or monde.histoire.scene:
			_mene = false; return
		var h: Heros = monde.heros
		var q := _ou(h.global_position)
		if monde.parle() or q.y > PRES or Jeu.fait("tache_vue") and not Jeu.fait("tache_passee"):
			if _mene: _mene = false; pl.but = null
		else:
			_mene = true
			pl.but = _au(q.x + 7.0) + Vector3.UP * (2.2 + 0.15 * sin(pl.age * 2.1))
		au_loin = au_loin + dt if q.y > PRES else 0.0
		_pause += dt
		if au_loin > 7.0 and _pause > 30.0 + 20.0 * dits and h.etat == Heros.E.SOL and not monde.parle():
			_pause = 0.0
			Jeu.message.emit(RAPPELS[dits % RAPPELS.size()], 3.5); dits += 1
	func _exit_tree() -> void: if _mene and is_instance_valid(monde.plume): monde.plume.but = null

# --- la seule couleur du paysage : une goutte de jaune, tout en haut, qui passe sous la grosse tache
class PointJaune extends Node3D:
	var m := ShaderMaterial.new()
	var age := 0.0
	var r: float
	var devant: float
	func _init(r_: float, d: float) -> void: r = r_; devant = d
	func _ready() -> void:
		m.shader = preload("res://shaders/halo.gdshader")
		m.set_shader_parameter("garde", true)
		m.set_shader_parameter("devant", devant)
		m.set_shader_parameter("teinte", Vector3(1.0, 0.72, 0.10))
		var q := QuadMesh.new(); q.size = Vector2(r, r)
		Formes.pose(self, q, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(dt: float) -> void:
		age += dt
		m.set_shader_parameter("force", 0.95 + 0.30 * sin(age * 2.4) * sin(age * 0.9 + 0.4))
		var oeil := get_viewport().get_camera_3d()
		if oeil and devant > 0.0: scale = Vector3.ONE * clampf(oeil.global_position.distance_to(global_position) / 42.0, 1.0, 2.6)      # (de l'autre bout du bourg, on la voit encore)
