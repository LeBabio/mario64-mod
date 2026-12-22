class_name Plume
extends Node3D
# L'oiseau de papier. Il suit Ocre, se pose sur les choses, et donne des conseils.
var monde
var corps := Corps.new("plume", true)
var cible := Vector3.ZERO
var age := 0.0
var but = null                     # une scène l'envoie quelque part : Vector3
var _v := Vector3.ZERO
func _ready() -> void:
	add_child(corps)
	corps.scale = Vector3.ONE * 1.35
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func saute_a(p: Vector3) -> void:
	global_position = p
	_v = Vector3.ZERO
func _process(dt: float) -> void:
	age += dt
	if not visible: return
	var h: Node3D = monde.heros
	var p := h.get_global_transform_interpolated().origin
	var av := Vector3(sin(h.cap), 0, cos(h.cap))
	var voulu: Vector3 = but if but != null else p + Vector3(av.z, 0, -av.x) * 0.95 - av * 0.35 + Vector3.UP * (1.75 + 0.12 * sin(age * 2.1))
	var d := voulu - global_position
	if h.plane and but == null:             # dépliée au-dessus d'Ocre, comme un cerf-volant
		_v = Vector3.ZERO
		global_position = global_position.lerp(p + Vector3.UP * 2.02 - av * 0.05, 1.0 - exp(-22.0 * dt))
		rotation.y = lerp_angle(rotation.y, h.cap, 1.0 - exp(-14.0 * dt))
		corps.scale = corps.scale.lerp(Vector3.ONE * 2.7, 1.0 - exp(-14.0 * dt))
		corps.rotation.x = -0.05 - clampf(h.vy * 0.03, -0.3, 0.3)
		corps.os["aileG"].rotation = Vector3(0, 0, 0.10 + 0.07 * sin(age * 9.0))
		corps.os["aileD"].rotation = Vector3(0, 0, -0.10 - 0.07 * sin(age * 9.0))
		corps.vit(dt)
		return
	corps.scale = corps.scale.lerp(Vector3.ONE * 1.35, 1.0 - exp(-10.0 * dt))
	if d.length() > 25.0: saute_a(voulu)
	_v = _v.lerp((d * 4.5).limit_length(14.0), 1.0 - exp(-6.0 * dt))
	global_position += _v * dt
	var plat := Vector3(_v.x, 0, _v.z)
	var vers: float = atan2(_v.x, _v.z) if plat.length() > 1.2 else (h.cap if but == null else atan2(p.x - global_position.x, p.z - global_position.z))
	rotation.y = lerp_angle(rotation.y, vers, 1.0 - exp(-7.0 * dt))
	var vit := clampf(_v.length() / 9.0, 0.0, 1.0)
	corps.rotation.x = -clampf(_v.y * 0.05, -0.5, 0.5) + 0.15 * vit
	var bat := sin(age * lerpf(9.0, 21.0, vit)) * 0.75
	corps.os["aileG"].rotation = Vector3(0, 0, bat + 0.15)
	corps.os["aileD"].rotation = Vector3(0, 0, -bat - 0.15)
	corps.os["tete"].rotation = Vector3(0.1 * sin(age * 3.0) + (0.25 * sin(age * 18.0) if corps.parle > 0.0 else 0.0), 0.3 * sin(age * 0.9), 0)
	corps.os["queue"].rotation = Vector3(0.2 * sin(age * 6.0), 0, 0)
	corps.vit(dt)
