class_name Avance
extends RefCounted
# Le lieu d'à côté se prépare pendant qu'on marche vers lui : la lecture du fichier et les maillages se font à part, sans arrêter l'image.
# Il n'y en a jamais qu'un de prêt : le dernier demandé.

static var _nom := ""
static var _tache := -1
static var _boite := {}
static var _vu := 0                    # la dernière fois qu'on a demandé celui-là

static func prepare(n: String) -> void:
	if n == "": return
	if n == _nom: _vu = Time.get_ticks_msec(); return
	if _nom != "" and Time.get_ticks_msec() - _vu < 500: return                    # (un passage et une porte tout près : le premier demandé garde sa place)
	if _tache != -1 and not WorkerThreadPool.is_task_completed(_tache): return     # (un autre est en route : au prochain pas)
	oublie()
	_nom = n
	_vu = Time.get_ticks_msec()
	_boite = {}
	_tache = WorkerThreadPool.add_task(_fait.bind(n, _boite))

static func prend(n: String) -> Dictionary:
	if n != _nom: return _lit(n)
	WorkerThreadPool.wait_for_task_completion(_tache)
	var b := _boite
	_tache = -1; _nom = ""; _boite = {}
	return b if b.has("infos") else _lit(n)

static func oublie() -> void:
	if _tache != -1: WorkerThreadPool.wait_for_task_completion(_tache)
	_tache = -1; _nom = ""; _boite = {}

static func _lit(n: String) -> Dictionary:
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % n))
	var octets := FileAccess.get_file_as_bytes("res://assets/niveaux/%s.bin" % n)
	if infos.has("taille"): octets = octets.decompress(int(infos["taille"]), FileAccess.COMPRESSION_DEFLATE)
	return {"infos": infos, "octets": octets, "lods": Corps.lire_lods("res://assets/niveaux/%s_lods.bin" % n) if infos.has("batis") else [], "mailles": [], "faces": {}}

static func _fait(n: String, b: Dictionary) -> void:
	var d := _lit(n)
	var i := 0
	for x in d["infos"].get("batis", []):
		var la: bool = not (x.has("si") or x.has("sauf"))                 # (un bâtiment qui n'est peut-être pas là : on verra sur place)
		for s in x["surfaces"]:
			d["mailles"].append(maille(s, d["octets"], d["lods"], i) if la else null)
			i += 1
		if la and x.has("collision"): d["faces"][int(x["collision"]["debut"])] = faces(d["octets"], x["collision"])
	b.merge(d)

static func maille(s: Dictionary, octets: PackedByteArray, lods: Array, i: int) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Corps.tableaux_bati(s, octets), [], lods[i] if i < lods.size() else {})
	return am
static func faces(octets: PackedByteArray, c: Dictionary) -> PackedVector3Array:
	return octets.slice(int(c["debut"]), int(c["debut"]) + int(c["sommets"]) * 12).to_vector3_array()
