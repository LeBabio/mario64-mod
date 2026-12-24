class_name Avance
extends RefCounted
# Le lieu d'à côté se prépare pendant qu'on marche vers lui : la lecture du fichier et les maillages se font à part, sans arrêter l'image.
# Il n'y en a jamais qu'un de prêt : le dernier demandé.

static var _nom := ""
static var _tache := -1
static var _boite := {}
static var _vu := 0                    # la dernière fois qu'on a demandé celui-là
static var _suite: Array = []          # les murs qui restent à bâtir, un peu à chaque image
static var _atelier := RID()           # un monde vide, où les murs se fabriquent d'avance

static func prepare(n: String) -> void:
	if n == "": return
	if n == _nom: _vu = Time.get_ticks_msec(); _pas(3500); return
	if _nom != "" and Time.get_ticks_msec() - _vu < 500: return                    # (un passage et une porte tout près : le premier demandé garde sa place)
	if _tache != -1 and not WorkerThreadPool.is_task_completed(_tache): return     # (un autre est en route : au prochain pas)
	oublie()
	_nom = n
	_vu = Time.get_ticks_msec()
	_boite = {}; _suite = []
	_tache = WorkerThreadPool.add_task(_fait.bind(n, _boite))

static func prend(n: String) -> Dictionary:
	if n != _nom: return _lit(n)
	WorkerThreadPool.wait_for_task_completion(_tache)
	var b := _boite
	_tache = -1; _nom = ""; _boite = {}; _suite = []
	return b if b.has("infos") else _lit(n)

# Les murs se construisent dans le fil du jeu, mais par petits bouts : quelques millièmes de seconde à chaque image, pendant qu'on marche.
static func _pas(budget: int) -> void:
	if _tache == -1 or not WorkerThreadPool.is_task_completed(_tache) or not _boite.has("infos"): return
	if not _boite.has("a_batir"):
		_boite["a_batir"] = true
		_suite = _boite["faces"].keys()
	var t0 := Time.get_ticks_usec()
	while not _suite.is_empty() and Time.get_ticks_usec() - t0 < budget:
		var k: int = _suite.pop_back()
		if not _atelier.is_valid(): _atelier = PhysicsServer3D.space_create()
		var f := ConcavePolygonShape3D.new()
		f.backface_collision = true
		f.set_faces(_boite["faces"][k])
		var c := corps(f)
		PhysicsServer3D.body_set_space(c.get_rid(), _atelier)
		_boite["corps"][k] = c
static func range() -> void:                          # on quitte la partie : plus rien ne traîne
	oublie()
	if _atelier.is_valid(): PhysicsServer3D.free_rid(_atelier)
	_atelier = RID()
static func pret(n: String) -> bool: return n == _nom and _boite.has("a_batir") and _suite.is_empty()
static func corps(f: Shape3D) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = f
	c.add_child(cs)
	return c

static func oublie() -> void:
	if _tache != -1: WorkerThreadPool.wait_for_task_completion(_tache)
	for c in _boite.get("corps", {}).values(): if is_instance_valid(c) and not c.is_inside_tree(): c.free()
	_tache = -1; _nom = ""; _boite = {}; _suite = []

static func _lit(n: String) -> Dictionary:
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % n))
	var octets := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % n)
	if infos.has("taille"): octets = octets.decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
	return {"infos": infos, "octets": octets, "lods": Corps.lire_lods("res://assets/niveaux/%s_lods.bin" % n) if infos.has("batis") else [], "mailles": [], "faces": {}, "corps": {}, "images": {}}

static func _fait(n: String, b: Dictionary) -> void:
	var d := _lit(n)
	d["loins"] = Lointains.prepare(n)
	var i := 0
	for x in d["infos"].get("batis", []):                             # (les images d'abord : les lire du disque est long)
		for s in x["surfaces"]:
			if s["tex"] != "eau" and not d["images"].has(s["tex"]): d["images"][s["tex"]] = load(image(s["tex"]))
	for x in d["infos"].get("batis", []):
		var la: bool = not (x.has("si") or x.has("sauf"))                 # (un bâtiment qui n'est peut-être pas là : on verra sur place)
		for s in x["surfaces"]:
			d["mailles"].append(maille(s, d["octets"], d["lods"], i) if la else null)
			i += 1
		if la and x.has("collision") and not x.has("mobile"): d["faces"][int(x["collision"]["debut"])] = faces(d["octets"], x["collision"])
	b.merge(d)

static func image(tex: String) -> String: return "res://assets/textures/b_%s" % ("uni.png" if tex == "verre" else tex + (".webp" if tex.begins_with("sol") else ".png"))
static func maille(s: Dictionary, octets: PackedByteArray, lods: Array, i: int) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Corps.tableaux_bati(s, octets), [], lods[i] if i < lods.size() else {})
	return am
static func faces(octets: PackedByteArray, c: Dictionary) -> PackedVector3Array:
	return octets.slice(int(c["debut"]), int(c["debut"]) + int(c["sommets"]) * 12).to_vector3_array()
