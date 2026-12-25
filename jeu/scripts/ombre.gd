extends MeshInstance3D
# Ocre couché dans son ombre : une flaque sombre au ras du sol, avec deux yeux.
var h: Heros
var mat := ShaderMaterial.new()
var al := 0.0

func _ready() -> void:
	h = get_parent()
	var q := PlaneMesh.new()
	q.size = Vector2(2.6, 2.6)
	mesh = q
	mat.shader = preload("res://shaders/ombre.gdshader")
	mat.render_priority = 101
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = 0.06

func sort() -> void:
	visible = true
	al = 0.0
	mat.set_shader_parameter("charbon", 1.0 if Poursuite.contour else 0.0)
	scale = Vector3.ONE * 0.4
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(dt: float) -> void:
	if not visible: return
	al = lerpf(al, clampf(h.v / Heros.OMBRE_V, 0.0, 1.0), 1.0 - exp(-8.0 * dt))
	mat.set_shader_parameter("allonge", al)
	# elle épouse la pente du sol
	if h.is_on_floor():
		var n := h.global_basis.inverse() * h.get_floor_normal()
		quaternion = quaternion.slerp(Quaternion(Vector3.UP, n.normalized()), 1.0 - exp(-14.0 * dt))
