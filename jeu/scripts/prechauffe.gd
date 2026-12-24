class_name Prechauffe
extends Node3D
# La carte graphique prépare chaque effet la première fois qu'on le voit, et l'image se fige un instant : au premier éclat, au premier coup, à la première gerbe
# de peinture. Alors, derrière le rideau, on montre tous les effets d'un coup, plus petits qu'un point : tout est prêt quand le lieu s'ouvre.

const EFFETS := ["perso", "contour", "eclat", "seche", "remous", "vent", "papier", "rayon", "rai", "halo", "voile", "encre", "ombre", "silhouette", "feuille", "etoile", "faisceau",
	"eau", "monde", "bati", "herbe", "arc", "toile", "visage", "charbon", "melange", "mots", "portrait", "miroir", "filet", "vitrail"]
static var _mats := []
var _images := 4

func _init(monde) -> void:
	if DisplayServer.get_name() == "headless": queue_free(); return
	if _mats.is_empty():
		for n in EFFETS:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/%s.gdshader" % n)
			_mats.append(m)
		for k in 3:                                       # les peintures toutes simples : pleine, transparente, tournée vers l'œil
			var s := StandardMaterial3D.new()
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if k > 0: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			if k == 2: s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			_mats.append(s)
	var forme := Formes.boule(0.0004, 4)
	for cote in 2:                                        # à gauche, à l'ombre des lampes ; à droite, sous une lampe
		for i in _mats.size():
			var p := Vector3(-0.25 + 0.5 * cote + 0.004 * (i % 6 - 3), 0.004 * (int(i / 6.0) - 3), -1.0)
			Formes.pose(self, forme, _mats[i], p)
			var f := MultiMesh.new()                          # (les gerbes et l'herbe : le même effet, en nombre)
			f.transform_format = MultiMesh.TRANSFORM_3D
			f.use_colors = true
			f.mesh = forme
			f.instance_count = 1
			f.set_instance_transform(0, Transform3D(Basis.IDENTITY, p))
			var n := MultiMeshInstance3D.new()
			n.multimesh = f
			n.material_override = _mats[i]
			add_child(n)
	var l := OmniLight3D.new()
	l.omni_range = 0.2
	l.light_energy = 0.01
	l.position = Vector3(0.25, 0, -1.0)
	add_child(l)

func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c: global_transform = c.global_transform
	_images -= 1
	if _images <= 0: queue_free()
