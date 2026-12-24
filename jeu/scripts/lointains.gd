class_name Lointains
extends Node3D
# Les lieux vus de loin (outils/lointains.py) : des maquettes, sans collision, posées à leur vraie place autour de l'île et du Grand Pays.
# Chacune a la couleur que son lieu a retrouvée : tant qu'on ne l'a pas fini, il reste délavé, même de loin.

static var _index := {}
static var _mailles := {}              # celles qu'on a déjà lues : l'île et le Grand Pays se partagent les autres
const DOSSIER := "res://assets/niveaux/loin/"
var monde
var mats: Array = []

static func index() -> Dictionary:
	if _index.is_empty(): _index = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "index.json"))
	return _index
static func a(n: String) -> bool: return index()["vues"].has(n)

# peut se faire dans un autre fil (avance.gd)
static func prepare(n: String) -> Dictionary:
	var d := {}
	if a(n): for v in index()["vues"][n]: d[v[0]] = _mailles[v[0]] if _mailles.has(v[0]) else maille(v[0])
	return d
static func maille(n: String) -> ArrayMesh:
	var m: Dictionary = index()["maquettes"][n]
	var o := FileAccess.get_file_as_bytes(DOSSIER + n + ".bin").decompress(int(m["taille"]), FileAccess.COMPRESSION_DEFLATE)
	var ns := int(m["ns"])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = o.slice(0, ns * 12).to_vector3_array()
	t[Mesh.ARRAY_NORMAL] = o.slice(ns * 12, ns * 24).to_vector3_array()
	t[Mesh.ARRAY_COLOR] = o.slice(ns * 24, ns * 40).to_color_array()
	t[Mesh.ARRAY_INDEX] = o.slice(ns * 40).to_int32_array()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return am

func _init(w, pret: Dictionary) -> void:
	monde = w
	for v in index()["vues"][w.nom]:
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

func _process(_dt: float) -> void:
	if monde.mer == null: return
	for m in mats:
		for k in ["jour", "soir", "nuit"]: m.set_shader_parameter(k, monde.mer.mat.get_shader_parameter(k))
