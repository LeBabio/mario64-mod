class_name Lointains
extends Node3D
# Le grand paysage peint, tout au fond (outils/panorama.py) : des bandes en arc de cercle, l'une derrière l'autre.
# Et les lieux vus de loin (outils/lointains.py) : des maquettes, sans collision, posées à leur vraie place autour de l'île et du Grand Pays.
# Chacune a la couleur que son lieu a retrouvée : tant qu'on ne l'a pas fini, il reste délavé, même de loin.

static var _index := {}
static var _mailles := {}              # celles qu'on a déjà lues : l'île et le Grand Pays se partagent les autres
const DOSSIER := "res://assets/niveaux/loin/"
var monde
var mats: Array = []

static func index() -> Dictionary:
	if _index.is_empty(): _index = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "index.json"))
	return _index
static func a(n: String) -> bool: return index()["vues"].has(n) or panoramas().has(n)
static var _pano := {}
static func panoramas() -> Dictionary:
	if _pano.is_empty(): _pano = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "panorama.json"))
	return _pano

# peut se faire dans un autre fil (avance.gd)
static func prepare(n: String) -> Dictionary:
	var d := {}
	if index()["vues"].has(n): for v in index()["vues"][n]: d[v[0]] = _mailles[v[0]] if _mailles.has(v[0]) else maille(v[0])
	return d
static func maille(n: String) -> ArrayMesh:
	var am := ArrayMesh.new()
	var lods := Corps.lire_lods(DOSSIER + n + "_lods.bin")               # (de loin, dix fois moins de triangles)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Corps.tableaux_loin(DOSSIER, n, index()["maquettes"][n]), [], lods[0] if lods else {})
	return am

func _init(w, pret: Dictionary) -> void:
	monde = w
	if panoramas().has(w.nom): _panorama(panoramas()[w.nom])
	for v in index()["vues"].get(w.nom, []):
		if not pret.has(v[0]): pret[v[0]] = _mailles[v[0]] if _mailles.has(v[0]) else maille(v[0])
		_mailles[v[0]] = pret[v[0]]
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/loin.gdshader")
		mat.set_shader_parameter("delave", Jeu.pale(v[0] if v[0] != "arriere" else "grandpays"))
		var mi := MeshInstance3D.new()
		mi.name = "loin_" + v[0]
		mi.mesh = pret[v[0]]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(v[1], v[2], v[3])
		mi.rotation.y = deg_to_rad(v[4])
		mats.append(mat)
		add_child(mi)

func _panorama(p: Dictionary) -> void:
	for k in p["couches"].size():
		var r: float = p["couches"][k]
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/cote_peinte.gdshader")
		mat.set_shader_parameter("image", load("res://assets/textures/pano_%s_%d.webp" % [monde.nom, k]))
		mat.set_shader_parameter("brume", load("res://assets/textures/pano_%s_brume.webp" % monde.nom))
		mat.set_shader_parameter("rang", k)
		mat.set_shader_parameter("delave", Jeu.pale(p.get("pale", "grandpays")))
		mat.render_priority = -20 - k                     # d'abord le fond, puis la côte, puis la mer
		var mi := MeshInstance3D.new()
		mi.name = "panorama_%d" % k
		mi.mesh = _arc(r, p)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 400.0
		mats.append(mat)
		add_child(mi)

static func _arc(r: float, p: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	var n := 96 if float(p["az"][1]) - float(p["az"][0]) < 300.0 else 180
	for i in n + 1:
		var a := deg_to_rad(lerpf(p["az"][0], p["az"][1], float(i) / n))
		for j in 2:
			v.append(Vector3(sin(a) * r, float(p["oeil"]) + r * float(p["haut"][1 - j]), -cos(a) * r))
			u.append(Vector2(float(i) / n, j))
	for i in n:
		var k := i * 2
		ix.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v; t[Mesh.ARRAY_TEX_UV] = u; t[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m

func _process(_dt: float) -> void:
	if monde.mer == null:                              # pas de mer ici : l'heure se lit dans le ciel
		if panoramas().has(monde.nom):
			for m in mats:
				m.set_shader_parameter("soir", monde.mat_ciel.get_shader_parameter("soir"))
				m.set_shader_parameter("nuit", monde._lum[5])
		return
	for m in mats:
		for k in ["jour", "soir", "nuit"]: m.set_shader_parameter(k, monde.mer.mat.get_shader_parameter(k))
