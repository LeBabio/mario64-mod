class_name Mobile
extends AnimatableBody3D
# Un morceau du décor qui bouge (la clé « mobile » d'un bâti, écrite par outils/) :
#   va       : aller et retour vers « vers », en « duree » secondes, avec une pause aux deux bouts
#   tour     : tourne sur lui-même à « vit » radians par seconde (axe : "y" par défaut, "x" ou "z")
#   glisse   : quand l'étape « cle » est faite, glisse jusqu'à « vers » en « duree » secondes, et y reste
#   battant  : une porte sur ses gonds ; quand « cle » est faite, elle tourne de « angle » degrés en « duree » secondes
#   leve     : dort sous le sol (« bas » mètres plus bas) jusqu'à ce que « cle » soit vraie, puis se lève (voir reveils.gd)
#   arc      : aller et retour autour de son axe, de « angle » degrés, en « duree » secondes, avec une pause aux deux bouts
#   pendule  : se balance de « angle » degrés, en « duree » secondes

var m: Dictionary
var t := 0.0
var _p0 := Vector3.ZERO
var _r0 := 0.0
var _k := 0.0
var ancre := Vector3.INF                 # la place d'Ocre à bord quand il ne bouge pas

func _init(d: Dictionary) -> void:
	m = d
	t = float(d.get("phase", 0.0)) * float(d.get("duree", 0.0))

func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	_p0 = position
	_r0 = rotation.y
	if m["type"] == "leve":
		add_to_group("reveils")
		_k = 1.0 if monde().vrai(m["cle"]) else 0.0
		_debout = _k > 0.5
		_dort()
	bouge(0.0)
	reset_physics_interpolation()

var _debout := false
func monde() -> Node: return get_tree().get_first_node_in_group("heros").niveau
func cle() -> String: return m.get("cle", "")
func donnees() -> Dictionary: return m
func eveil(vite: bool) -> void:
	_debout = true
	if vite: _k = 1.0
	else: Jeu.son("pilon", 0.6)
	_dort()
func _dort() -> void:                              # tant qu'il dort, on ne le voit pas et on ne s'y cogne pas
	visible = _debout
	collision_layer = 1 if _debout else 0

func bouge(dt: float) -> void:
	t += dt
	match m["type"]:
		"va":
			var k := 0.5 - 0.5 * cos(TAU * t / float(m["duree"]))
			var v: Array = m["vers"]
			position = _p0 + Vector3(v[0], v[1], v[2]) * smoothstep(0.10, 0.90, k)
		"tour":
			var a := float(m["vit"]) * t
			rotation = {"x": Vector3(a, 0, 0), "z": Vector3(0, 0, a)}.get(m.get("axe", "y"), Vector3(0, a, 0))
		"glisse":                                  # une fois l'étape « cle » faite, il glisse jusqu'à « vers » et y reste
			_k = move_toward(_k, 1.0 if Jeu.fait(m["cle"]) else 0.0, dt / float(m["duree"]) if dt > 0.0 else 1.0)
			var g: Array = m["vers"]
			position = _p0 + Vector3(g[0], g[1], g[2]) * smoothstep(0.0, 1.0, _k)
		"battant":
			_k = move_toward(_k, 1.0 if Jeu.fait(m["cle"]) else 0.0, dt / float(m["duree"]) if dt > 0.0 else 1.0)
			rotation.y = _r0 + deg_to_rad(float(m["angle"])) * (_k * _k * (3.0 - 2.0 * _k))
		"leve":
			if not _debout: return
			_k = move_toward(_k, 1.0, dt / float(m.get("duree", 2.2)))
			position = _p0 - Vector3.UP * float(m["bas"]) * (1.0 - ease(_k, -2.0))
		"arc":
			rotation.y = _r0 + deg_to_rad(float(m["angle"])) * smoothstep(0.07, 0.93, 0.5 - 0.5 * cos(TAU * t / float(m["duree"])))
		"pendule":
			rotation.z = deg_to_rad(float(m["angle"])) * sin(TAU * t / float(m["duree"]))

func _physics_process(dt: float) -> void: bouge(dt)

# sur une roue, il garde sa place à bord (sinon il glisse peu à peu vers l'extérieur du virage)
func tient(h: Heros) -> void:
	if Vector2(h.velocity.x, h.velocity.z).length() > 0.05: ancre = Vector3.INF; return
	if ancre == Vector3.INF: ancre = to_local(h.global_position); return
	var d := to_global(ancre) - h.global_position
	if d.length() < 1.0: h.global_position += Vector3(d.x, 0, d.z) * 0.3
