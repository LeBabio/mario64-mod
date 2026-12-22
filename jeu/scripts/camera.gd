extends Node3D
# La caméra : on la tourne librement ; sinon elle se replace doucement derrière le héros quand il court.

var lacet := 0.0               # 0 : la caméra est au sud du héros et regarde vers le nord (-z)
var tangage := -0.32
var distance := 7.2
var cible: Heros
var oeil := Camera3D.new()
var fixe = null                # captures : Transform3D imposé

var _pivot := Vector3.ZERO
var _repos := 9.0              # temps depuis le dernier geste sur la caméra
var _recul := 7.2
var _secousse := 0.0
var _recentre := 0.0
var _danse := 0.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	oeil.fov = 62.0
	oeil.near = 0.08
	oeil.far = 900.0
	add_child(oeil)
	oeil.make_current()

func secoue(f: float) -> void: _secousse = maxf(_secousse, f)

func derriere() -> void:
	lacet = wrapf(cible.cap + PI, -PI, PI)
	tangage = -0.32
	_pivot = cible.global_position + Vector3.UP * 1.45
	_recul = distance

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0028 * Jeu.reglages["sensibilite"]
		lacet -= e.relative.x * s
		tangage -= e.relative.y * s * (-1.0 if Jeu.reglages["inverse_y"] else 1.0)
		_repos = 0.0
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: distance = maxf(4.0, distance - 0.7)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = minf(12.0, distance + 0.7)

func _process(dt: float) -> void:
	if fixe != null:
		global_transform = fixe
		oeil.transform = Transform3D.IDENTITY
		return
	if cible == null: return
	_repos += dt
	var s := Input.get_vector("cam_gauche", "cam_droite", "cam_haut", "cam_bas", 0.18)
	if s.length() > 0.01:
		s = s * s.length()
		lacet -= s.x * 3.3 * dt * Jeu.reglages["sensibilite"]
		tangage -= s.y * 2.3 * dt * Jeu.reglages["sensibilite"] * (-1.0 if Jeu.reglages["inverse_y"] else 1.0)
		_repos = 0.0
	if Input.is_action_just_pressed("recentrer") and cible.controle: _recentre = 0.35
	var p := cible.get_global_transform_interpolated().origin
	var der := cible.cap + PI
	if _recentre > 0.0:
		_recentre -= dt
		lacet = lerp_angle(lacet, der, 1.0 - exp(-14.0 * dt))
		tangage = lerpf(tangage, -0.32, 1.0 - exp(-14.0 * dt))
	elif _repos > 1.1:
		var vit := Vector2(cible.velocity.x, cible.velocity.z).length()
		if vit > 2.5:
			# sur le côté, elle suit ; de face (le héros court vers nous), elle ne bouge pas
			var e := angle_difference(lacet, der)
			lacet += sin(e) * 1.15 * clampf(vit / Heros.V_MAX, 0.0, 1.2) * dt
			tangage = lerpf(tangage, -0.32, 1.0 - exp(-0.8 * dt))
	tangage = clampf(tangage, -1.35, 0.75)
	lacet = wrapf(lacet, -PI, PI)
	# le pivot suit vite sur le côté, plus lentement en hauteur : les petits sauts ne secouent pas l'image
	var but := p + Vector3.UP * 1.45
	var kh := 1.0 - exp(-16.0 * dt)
	_pivot.x = lerpf(_pivot.x, but.x, kh)
	_pivot.z = lerpf(_pivot.z, but.z, kh)
	var dy := but.y - _pivot.y
	var ky := 9.0 if cible.is_on_floor() or cible.etat in [Heros.E.NAGE, Heros.E.CORNICHE] or dy < -0.2 else (5.0 if absf(dy) > 2.2 else 1.6)
	_pivot.y = lerpf(_pivot.y, but.y, 1.0 - exp(-ky * dt))
	var dist := distance
	_danse = move_toward(_danse, 1.0 if cible.etat == Heros.E.FIGE else 0.0, dt * 1.6)
	dist = lerpf(dist, 4.6, smoothstep(0.0, 1.0, _danse))
	var base := Basis.from_euler(Vector3(tangage, lacet, 0))
	var recul := base * Vector3(0, 0, 1)
	# ne pas passer dans les murs
	var q := PhysicsShapeQueryParameters3D.new()
	var f := SphereShape3D.new()
	f.radius = 0.22
	q.shape = f
	q.transform = Transform3D(Basis.IDENTITY, _pivot)
	q.motion = recul * dist
	q.collision_mask = 9
	var libre := dist * get_world_3d().direct_space_state.cast_motion(q)[0]
	_recul = libre if libre < _recul else lerpf(_recul, libre, 1.0 - exp(-5.0 * dt))
	_secousse = maxf(0.0, _secousse - dt * 1.3)
	var sec := Vector3(randf() - 0.5, randf() - 0.5, 0) * _secousse * 0.5
	global_transform = Transform3D(base, _pivot + recul * maxf(0.6, _recul))
	oeil.position = sec
	oeil.fov = lerpf(oeil.fov, 62.0 + (6.0 if cible.figure == "long" and cible.etat == Heros.E.AIR else 0.0), 1.0 - exp(-6.0 * dt))

func derriere_doux() -> void: _recentre = 0.6
