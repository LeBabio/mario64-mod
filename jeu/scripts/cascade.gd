class_name Cascade
extends Node3D
# Une chute d'eau : genre « cascade », pts [[x, y, z]...] de haut en bas, l la largeur en haut, l2 en bas. Elle ne coule que si le bleu est revenu.
# si : une condition (une rivière qu'on ouvre en la peignant sur la maquette) ; tant qu'elle est fausse, le rocher est à sec.
var monde
var o: Dictionary
var mat: ShaderMaterial
var bas := Vector3.ZERO
var long := 0.0
var ouverte := 1.0
var son: AudioStreamPlayer
var embrun: CPUParticles3D

func _init(w, d: Dictionary) -> void: monde = w; o = d
func _ready() -> void:
	add_to_group("cascades")
	global_transform = Transform3D.IDENTITY
	var P: Array = o["pts"].map(func(q): return Vector3(q[0], q[1], q[2]))
	var c := Curve3D.new()
	for i in P.size():
		var t: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]) / 6.0
		c.add_point(P[i], -t, t)
	c.bake_interval = 0.35
	long = c.get_baked_length()
	bas = P[-1]
	var plat: Vector3 = P[-1] - P[0]; plat.y = 0.0
	var cote := plat.normalized().cross(Vector3.UP) if plat.length() > 0.1 else Vector3.RIGHT
	var v := PackedVector3Array(); var u := PackedVector2Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array()
	var n := maxi(8, int(long / 0.6))
	const K := 6
	for i in n + 1:
		var d := long * i / n
		var p := c.sample_baked(d, true); var q := c.sample_baked(minf(d + 0.2, long), true); var r := c.sample_baked(maxf(d - 0.2, 0.0), true)
		var av := (q - r).normalized()
		var no := cote.cross(av).normalized()
		if no.dot(plat) < 0.0: no = -no
		var l: float = lerpf(float(o.get("l", 3.0)), float(o.get("l2", o.get("l", 3.0))), float(i) / n)
		for j in K + 1:
			var x := float(j) / K
			v.append(p + cote * (x - 0.5) * l + no * 0.22 * sin(PI * x)); u.append(Vector2(x, d)); nn.append(no)
	for i in n: for j in K:
		var a := i * (K + 1) + j
		ix.append_array([a, a + 1, a + K + 1, a + 1, a + K + 2, a + K + 1])
	var t := []; t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = v; t[Mesh.ARRAY_TEX_UV] = u; t[Mesh.ARRAY_NORMAL] = nn; t[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/cascade.gdshader")
	mat.set_shader_parameter("long_", long); mat.set_shader_parameter("large_", float(o.get("l2", o.get("l", 3.0))))
	var mi := MeshInstance3D.new()
	mi.mesh = am; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# les embruns, au pied
	embrun = CPUParticles3D.new()
	embrun.mesh = Formes.boule(0.16, 8)
	embrun.mesh.material = Formes.matiere(Color("eefaff"), 0.4, false)
	embrun.amount = 26; embrun.lifetime = 1.1; embrun.direction = Vector3.UP; embrun.spread = 60.0
	embrun.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embrun.emission_box_extents = Vector3(float(o.get("l2", 3.0)) * 0.42, 0.1, 0.5)
	embrun.initial_velocity_min = 1.4; embrun.initial_velocity_max = 3.4; embrun.gravity = Vector3(0, -6.0, 0)
	embrun.scale_amount_min = 0.4; embrun.scale_amount_max = 1.4
	embrun.position = bas
	embrun.rotation.y = atan2(-cote.z, cote.x)
	embrun.emitting = false
	add_child(embrun)
	ouverte = 1.0 if _voulue() else 0.0
	_regle()
func _voulue() -> bool: return not o.has("si") or monde.condition(o["si"])
func _regle() -> void:
	mat.set_shader_parameter("coule", 1.0 if ouverte > 0.0 else 0.0)
	mat.set_shader_parameter("avance", ouverte * 1.1)
func coule() -> bool: return ouverte > 0.95 and Jeu.pigment("bleu")
func _process(dt: float) -> void:
	var w := 1.0 if _voulue() else 0.0
	if w != ouverte: ouverte = move_toward(ouverte, w, dt * 7.0 / maxf(long, 1.0)); _regle()
	var d: float = monde.heros.global_position.distance_to(bas) if monde.heros else 99.0
	embrun.emitting = coule() and d < 60.0
	_bruit(d if coule() else 999.0)
func _bruit(d: float) -> void:                              # un grondement doux, plus fort de près
	var k := clampf(1.0 - d / float(o.get("portee", 34.0)), 0.0, 1.0)
	if k <= 0.0:
		if son: son.stop(); son.queue_free(); son = null
		return
	if son == null:
		var a: AudioStream = Jeu.flot("chute")
		if a == null: return
		son = AudioStreamPlayer.new(); son.stream = a; son.bus = "Monde" if AudioServer.get_bus_index("Monde") >= 0 else "Master"
		add_child(son); son.play()
	son.volume_db = linear_to_db(maxf(0.001, k * k * 0.55 * float(Jeu.reglages.get("sons", 1.0) if "reglages" in Jeu else 1.0)))
