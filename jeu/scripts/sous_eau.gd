class_name SousEau
extends Node3D
# Quand l'œil passe sous l'eau : une brume bleue, la lumière qui danse sur le fond, des rais de soleil, de la poussière d'eau, et le son étouffé.
# Les lacs ne le savent pas : on regarde seulement si la caméra est sous une surface (monde.eau_a).

const BLEU := Color(0.10, 0.42, 0.60)
const COUPE := 780.0                       # sous l'eau, on n'entend plus que les sons graves
var monde
var k := 0.0                               # 0 dehors, 1 dessous
var niveau := 0.0
var _avant := {}
var _rais: MultiMeshInstance3D
var _mat: ShaderMaterial
var _poussiere: CPUParticles3D
var _bulle := 1.0

func _init(w) -> void: monde = w

func _ready() -> void:
	process_priority = 50                  # (après la caméra)
	RenderingServer.global_shader_parameter_set("onde", Vector4.ZERO)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/rai.gdshader")
	_mat.render_priority = 90
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.subdivide_depth = 6
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = q
	m.instance_count = 25
	_rais = MultiMeshInstance3D.new()
	_rais.multimesh = m
	_rais.material_override = _mat
	_rais.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rais.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800))
	_rais.visible = false
	add_child(_rais)
	_poussiere = CPUParticles3D.new()
	_poussiere.amount = 46
	_poussiere.lifetime = 5.0
	_poussiere.preprocess = 4.0
	_poussiere.local_coords = false
	_poussiere.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_poussiere.emission_box_extents = Vector3(8, 4, 8)
	_poussiere.direction = Vector3(1, 0.4, 0.3)
	_poussiere.spread = 180.0
	_poussiere.gravity = Vector3(0, 0.03, 0)
	_poussiere.initial_velocity_min = 0.05; _poussiere.initial_velocity_max = 0.25
	_poussiere.scale_amount_min = 0.4; _poussiere.scale_amount_max = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.3, 1)); c.add_point(Vector2(0.7, 1)); c.add_point(Vector2(1, 0))
	_poussiere.scale_amount_curve = c
	var b := SphereMesh.new()
	b.radius = 0.028; b.height = 0.056; b.radial_segments = 6; b.rings = 3
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.albedo_color = Color(0.86, 0.97, 1.0, 0.55)
	b.material = mb
	_poussiere.mesh = b
	_poussiere.emitting = false
	_poussiere.visible = false
	add_child(_poussiere)

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("onde", Vector4.ZERO)
	Jeu.etouffe(0.0)

# le niveau de l'eau au-dessus de l'œil, ou -INF
func _surface(p: Vector3) -> float:
	if monde.infos.has("reflet") or monde.couches != null and Couches.ici_static != 2: return -INF
	var y: float = monde.eau_a(p)
	return y if y > p.y else -INF

func change_de_lieu() -> void:                             # un autre lieu : on repart de l'air libre
	k = 0.0
	_applique(0.0)

func _process(dt: float) -> void:
	if monde.lieu == null: return
	var ca := get_viewport().get_camera_3d()
	if ca == null: return
	var oe := ca.get_global_transform_interpolated().origin
	var y := _surface(oe)
	var dessous := y > -INF
	if dessous: niveau = y
	var av := k
	k = move_toward(k, 1.0 if dessous else 0.0, dt * (7.0 if dessous else 9.0))
	if k > 0.0 or av > 0.0: _applique(dt, oe)
	_souffle_d_ocre(dt)

func _applique(_dt: float, oe := Vector3.ZERO) -> void:
	var env: Environment = monde.env
	if _avant.is_empty() and k > 0.0: _avant = {"debut": env.fog_depth_begin, "fin": env.fog_depth_end, "densite": env.fog_density, "ciel": env.fog_sky_affect}
	Jeu.etouffe(k)
	RenderingServer.global_shader_parameter_set("onde", Vector4(niveau, k, 1.0 if monde.soleil.light_energy > 0.0 else 0.0, 0.30 if monde.infos.get("ambiance", "") == "puits" else 1.0))
	_rais.visible = k > 0.0 and monde.infos.get("ambiance", "") != "mine"
	_poussiere.visible = k > 0.0
	_poussiere.emitting = k > 0.0
	if _avant.is_empty(): return
	var prof := clampf((niveau - oe.y) / 14.0, 0.0, 1.0)                    # plus on descend, plus c'est sombre et plus on voit court
	var base: Color = monde._lum[4]
	var fond := BLEU.lerp(Color(0.05, 0.20, 0.42), prof)
	var loin := lerpf(44.0, 34.0, prof)
	if monde.infos.get("ambiance", "") == "puits":                         # là-bas, on vit sous l'eau : on doit voir loin
		fond = Color(0.16, 0.54, 0.72).lerp(Color(0.10, 0.36, 0.62), prof)
		loin = 120.0
	env.fog_light_color = base.lerp(fond, k)
	env.fog_depth_begin = lerpf(_avant["debut"], 1.5, k)
	env.fog_depth_end = lerpf(_avant["fin"], loin, k)
	env.fog_density = lerpf(_avant["densite"], 0.94 if loin < 100.0 else 0.90, k)
	env.fog_sky_affect = lerpf(_avant["ciel"], 1.0, k)
	if k <= 0.0: _avant = {}; return
	_poussiere.global_position = oe
	_mat.set_shader_parameter("force", k * (1.0 - 0.75 * prof))
	_mat.set_shader_parameter("niveau", niveau)
	var i := 0
	for a in range(-2, 3):
		for b in range(-2, 3):
			var c := Vector2(roundf(oe.x / 7.0) + a, roundf(oe.z / 7.0) + b)
			var g := Vector2(fposmod(sin(c.x * 12.7 + c.y * 78.2) * 437.5, 1.0) - 0.5, fposmod(sin(c.x * 39.3 + c.y * 11.1) * 281.3, 1.0) - 0.5)
			_rais.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((c.x + g.x) * 7.0, niveau, (c.y + g.y) * 7.0)))
			i += 1

# Ocre souffle quelques bulles, de temps en temps
func _souffle_d_ocre(dt: float) -> void:
	var h = monde.heros
	if h == null or h.etat != Heros.E.NAGE: return
	var y: float = monde.eau_a(h.global_position)
	if y - h.global_position.y < 1.9: return
	_bulle -= dt
	if _bulle > 0.0: return
	_bulle = randf_range(0.9, 2.2)
	Formes.particules(monde.lieu, h.global_position + Vector3.UP * 1.15 + h.avant() * 0.35, Color("dff6ff"), randi_range(2, 4), 0.7, 0.07, 1.1)
