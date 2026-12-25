class_name Sol
extends RefCounted
# Ce que la peinture fraîche fait à ce qui marche dessus (docs/lot4.md). Chaque ennemi en garde un, et lui donne sa vitesse juste avant de bouger :
#     velocity = sol.pas(dt, velocity)
# Il lui répond par ce qu'il sait faire : expulse(élan), recule(élan), bondit(), et sa variable vy.

const VITE := 10.5                     # sur le bleu
const LONG := 5.0                      # une boucle bleue ne le fait pas tourner plus longtemps que ça : il a la tête qui tourne
const LARGE := 1.8                     # la moitié de la largeur d'une « grande flaque »
const EVENTAIL := [0.0, 0.24, -0.24, 0.48, -0.48, 0.72, -0.72, 0.96, -0.96, 1.2, -1.2]
var qui: CharacterBody3D
var monde
var insensible: Array = []             # les couleurs qui ne lui font rien (la sienne, et celles qu'il contient)
var glisse := 0.0                      # sa vitesse sur le bleu ; 0 : il ne glisse pas
var dir := Vector3.ZERO
var perdu := false                     # au milieu d'une grande flaque : il file tout droit
var _t := 0.0
var _repos := 0.0                      # il vient d'en sortir : un moment avant que ça recommence

func _init(x: CharacterBody3D, m, sans: Array = []) -> void: qui = x; monde = m; insensible = sans

func sous(p := Vector3.INF) -> String:
	var k: String = monde.trace.fraiche(qui.global_position if p == Vector3.INF else p)
	return "" if insensible.has(k) else k

func pas(dt: float, v: Vector3) -> Vector3:
	_repos = maxf(0.0, _repos - dt)
	if glisse > 0.0: return _glissade(dt, v)
	if _repos > 0.0 or not qui.is_on_floor(): return v
	var plat := Vector3(v.x, 0, v.z)
	match sous():
		"violet":                                        # un monstre des ombres prend sa place
			Encres.noircir(qui, monde)
			return Vector3.ZERO
		"bleu":
			dir = plat.normalized() if plat.length() > 0.4 else Vector3(sin(qui.rotation.y), 0, cos(qui.rotation.y))
			glisse = maxf(plat.length(), 3.0); _t = 0.0; perdu = false
			Jeu.son("frotte", randf_range(1.5, 1.7), 0.5)
			return _glissade(dt, v)
		"rouge":                                         # ça brûle : un bond en arrière
			_repos = 0.9
			var r := -plat.normalized() if plat.length() > 0.4 else _loin()
			Jeu.son("feu", 1.5, 0.45)
			Formes.particules(monde.lieu, qui.global_position + Vector3.UP * 0.2, Color("ff8a4a"), 12, 4.0, 0.10, 0.5)
			qui.vy = 7.5
			qui.recule(r * 6.5)
			return Vector3(r.x * 6.5, 7.5, r.z * 6.5)
		"vert":                                          # de grosses feuilles poussent dessous : il rebondit, et continue sur son élan
			_repos = 0.35
			qui.vy = 11.5
			Jeu.son("boing", randf_range(0.95, 1.1), 0.7)
			Formes.particules(monde.lieu, qui.global_position + Vector3.UP * 0.2, Color("7fcf5a"), 10, 4.0, 0.12, 0.5)
			qui.bondit()
			return Vector3(v.x, 11.5, v.z)
	return v

func _loin() -> Vector3:
	var r: Vector3 = qui.global_position - monde.heros.global_position
	r.y = 0.0
	return r.normalized() if r.length() > 0.05 else Vector3.BACK

func _glissade(dt: float, v: Vector3) -> Vector3:
	_t += dt
	glisse = move_toward(glisse, VITE, 22.0 * dt)
	if qui.is_on_floor():
		var n := _suite()
		if n == Vector3.ZERO or _t > LONG or qui.is_on_wall() and _t > 0.15 and qui.get_wall_normal().dot(dir) < -0.6: return _sort(v)
		dir = dir.slerp(n, 1.0 - exp(-13.0 * dt)).normalized() if dir.dot(n) > -0.98 else n
	if fmod(_t, 0.12) < dt: Formes.particules(monde.lieu, qui.global_position + Vector3.UP * 0.1 - dir * 0.3, Color("8fc8f5"), 2, 2.0, 0.08, 0.4)
	qui.rotation.y = atan2(dir.x, dir.z)
	return Vector3(dir.x * glisse, v.y, dir.z * glisse)

# où le trait continue-t-il ? la moyenne de ce qui est bleu devant. Du bleu très loin des deux côtés, c'est une grande flaque : il y file tout droit, et il en sort. Plus rien devant : zéro
func _bleu(p: Vector3) -> bool: return monde.trace.fraiche(p) == "bleu"
func _suite() -> Vector3:
	var p := qui.global_position
	var cote := dir.cross(Vector3.UP) * LARGE
	if not perdu: perdu = _bleu(p + dir * 0.8 + cote) and _bleu(p + dir * 0.8 - cote)
	if not perdu:
		for d in [1.0, 2.0, 0.55]:                   # (un trait très large remplit tout l'éventail : on regarde plus loin)
			var s := Vector3.ZERO
			var n := 0
			for a: float in EVENTAIL:
				var q := dir.rotated(Vector3.UP, a)
				if _bleu(p + q * d): s += q * (1.4 - absf(a)); n += 1
			if n > 0 and n < EVENTAIL.size() and s.length() > 0.05: return s.normalized()
	return dir if _bleu(p + dir * 0.3) else Vector3.ZERO

func _sort(v: Vector3) -> Vector3:                      # le bout du trait : il s'envole
	var e := dir * glisse
	glisse = 0.0; _repos = 0.7
	qui.vy = 6.5
	Jeu.son("saut", 0.8, 0.5)
	qui.expulse(e)
	return Vector3(e.x, 6.5, e.z) if e.length() > 0.1 else v

func arrete() -> void: glisse = 0.0
