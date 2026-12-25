class_name Detour
extends RefCounted
# Un poteau, un tronc, un pied de table : celui qui court droit dessus reste collé contre. Ici, il passe à côté.
#     velocity = detour.pas(dt, velocity)      juste avant move_and_slide()
# Devant un vrai mur, rien ne change : il n'y a pas de passage tout près.

const TIENT := 0.30                    # combien de temps il garde le côté choisi
var qui: CharacterBody3D
var monde
var large := 0.5                       # sa demi-largeur
var _t := 0.0
var _cote := Vector3.ZERO

func _init(x: CharacterBody3D, m, r := 0.5) -> void: qui = x; monde = m; large = r

func pas(dt: float, v: Vector3) -> Vector3:
	_t = maxf(0.0, _t - dt)
	var plat := Vector3(v.x, 0, v.z)
	var l := plat.length()
	if l < 0.6: _t = 0.0; return v
	var a := plat / l
	if _t <= 0.0 and qui.is_on_wall():
		var n := qui.get_wall_normal()
		n.y = 0.0
		if n.length() > 0.2 and a.dot(n.normalized()) < -0.75:
			var w := a.cross(Vector3.UP)
			var s := signf(w.dot(n))                         # d'abord du côté où l'obstacle le pousse déjà
			for c: float in [s, -s] if s != 0.0 else [1.0, -1.0]:
				if _libre(a, w * c): _cote = w * c; _t = TIENT; break
	if _t <= 0.0: return v
	var r := (a * 0.3 + _cote).normalized() * l
	return Vector3(r.x, v.y, r.z)

func _libre(a: Vector3, c: Vector3) -> bool:               # une place de son côté, et un passage devant cette place
	var o := qui.global_position + Vector3.UP * 0.45
	var p := o + c * (large + 0.45)
	return monde.heros._rayon(o, p).is_empty() and monde.heros._rayon(p, p + a * (large + 0.95)).is_empty()
