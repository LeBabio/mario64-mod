class_name Foret
extends Node3D
# Beaucoup d'arbres d'un coup (genre « foret » : nom, pts [[x, y, z, taille, tour]...]) : un seul dessin par bosquet, au lieu d'un objet par arbre.
# Pour les pentes et les corniches. solide : le rayon du tronc, si l'on peut s'y cogner.
var monde
var o: Dictionary
static var _mailles := {}
const CASE := 26.0

static func maille(nom: String) -> ArrayMesh:              # le même modèle que Corps, sans squelette, avec ses matières
	if _mailles.has(nom): return _mailles[nom]
	var d := Corps.charger(nom)
	var m: ArrayMesh = (d["mesh"] as ArrayMesh).duplicate()
	var tr := ShaderMaterial.new()
	tr.shader = preload("res://shaders/contour.gdshader")
	tr.set_shader_parameter("par_sommet", true)
	for i in d["matieres"].size():
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/perso.gdshader")
		mat.set_shader_parameter("par_sommet", true)
		mat.set_shader_parameter("doux", 0.24)
		mat.set_shader_parameter("vivant", 0.0)
		mat.next_pass = tr
		if d["matieres"][i] == "feuilles":
			mat.set_shader_parameter("feuillage", 1.0); mat.set_shader_parameter("vent", 1.0)
			mat.next_pass = tr.duplicate(); mat.next_pass.set_shader_parameter("vent", 1.0)
		m.surface_set_material(i, mat)
	_mailles[nom] = m
	return m

func _init(w, d: Dictionary) -> void: monde = w; o = d
func _ready() -> void:
	var cases := {}
	var corps: StaticBody3D = null
	if o.has("solide"):
		corps = StaticBody3D.new(); corps.collision_layer = 1; corps.collision_mask = 0
		add_child(corps)
	for p in o["pts"]:
		var v := Vector3(p[0], p[1], p[2])
		var c := Vector2i(floori(v.x / CASE), floori(v.z / CASE))
		if not cases.has(c): cases[c] = []
		cases[c].append(Transform3D(Basis(Vector3.UP, p[4]).scaled(Vector3.ONE * float(p[3])), v))
		if corps:
			var s := CollisionShape3D.new(); var k := CylinderShape3D.new()
			k.radius = float(o["solide"]) * float(p[3]); k.height = 3.0 * float(p[3])
			s.shape = k; s.position = v + Vector3.UP * k.height * 0.5
			corps.add_child(s)
	for c in cases:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = maille(o["nom"])
		mm.instance_count = cases[c].size()
		var ou := Vector3((c.x + 0.5) * CASE, cases[c][0].origin.y, (c.y + 0.5) * CASE)
		for i in cases[c].size(): mm.set_instance_transform(i, Transform3D(cases[c][i].basis, cases[c][i].origin - ou))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = ou
		add_child(mi)
	global_transform = Transform3D.IDENTITY
