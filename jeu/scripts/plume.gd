class_name Plume
extends Node3D
# L'oiseau de papier. Il suit Ocre, se pose sur les choses, et donne des conseils.
var monde
var corps := Corps.new("plume", true)
var cible := Vector3.ZERO
var age := 0.0
var but = null                     # une scène l'envoie quelque part : Vector3
var _v := Vector3.ZERO
var vite := false                  # une scène : elle suit son but au plus près (elle dessine)
func _ready() -> void:
	add_child(corps)
	corps.scale = Vector3.ONE * 1.35
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
# --- pliée en avion de papier (le cadeau des Îles du Ciel)
var avion: MeshInstance3D
static var _pli: ArrayMesh
static func papier() -> ShaderMaterial:
	var m := Formes.matiere(Color("fbf6ea"))
	m.set_shader_parameter("vivant", 1.0)
	return m
static func pli() -> ArrayMesh:                    # le nez en +z, une quille dessous, les ailes un peu relevées
	if _pli: return _pli
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nez := Vector3(0, 0, 1.55)
	for s in [-1.0, 1.0]:
		var dos := Vector3(s * 0.05, 0.02, -0.95); var bout := Vector3(s * 1.05, 0.26, -0.95); var bas := Vector3(0, -0.42, -0.80); var pointe := Vector3(s * 0.78, 0.22, -1.12)
		for t in [[nez, dos, bout], [dos, pointe, bout], [nez, bas, dos]]:
			for k in [t, [t[0], t[2], t[1]]]:
				var n: Vector3 = (k[2] - k[0]).cross(k[1] - k[0]).normalized()
				for v in k: st.set_normal(n); st.add_vertex(v + n * 0.008)
	_pli = st.commit()
	return _pli
func _en_avion(p: Vector3, h, dt: float) -> bool:
	if avion == null:
		avion = MeshInstance3D.new()
		avion.mesh = pli()
		avion.material_override = papier()
		avion.visible = false
		add_child(avion)
	var oui: bool = h.avion and but == null
	if oui and not avion.visible: avion.scale = Vector3.ONE * 0.2; Formes.particules(monde.lieu, p + Vector3.UP * 0.6, Color("fbf6ea"), 8, 3.0)
	avion.visible = oui
	corps.visible = not oui
	if not oui: return false
	_v = Vector3.ZERO
	global_position = p + Vector3.UP * 0.30 + Vector3(sin(h.cap), 0, cos(h.cap)) * 0.45
	rotation = Vector3(0, h.cap, 0)
	avion.scale = avion.scale.lerp(Vector3.ONE * 1.25, 1.0 - exp(-14.0 * dt))
	avion.rotation = Vector3(clampf(-h.vy * 0.05, -0.2, 0.5), 0, lerpf(avion.rotation.z, -h.penche_avion * 0.5, 1.0 - exp(-8.0 * dt)))
	return true

# --- le ruban rouge : c'était sa queue, au crayon. Avec le rouge, il redevient du tissu, et ses deux boucles tiennent les mains d'Ocre
var ruban: MeshInstance3D
var _brins := [[], []]                  # deux brins : des points qui se suivent
var _tenu_ := 0.0
var tient := false                      # une scène : il a passé les mains dans les boucles
const BRIN := 7
func a_ruban() -> bool: return Jeu.fait("ruban")
func _noue(h, dt: float) -> void:
	if not a_ruban() or not corps.visible or not visible:
		if ruban: ruban.visible = false; _brins = [[], []]
		return
	if ruban == null:
		ruban = MeshInstance3D.new()
		ruban.mesh = ImmediateMesh.new()
		ruban.top_level = true
		ruban.material_override = Formes.matiere(Color("f0432e"), 0.35, false)
		ruban.material_override.set_shader_parameter("vivant", 1.0)
		ruban.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ruban)
	ruban.visible = true
	ruban.global_transform = Transform3D.IDENTITY
	var b := corps.global_transform
	var tenu: bool = tient or h.plane and but == null
	_tenu_ = move_toward(_tenu_, float(tenu), dt * 7.0)
	var im: ImmediateMesh = ruban.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var tps := age
	for c in 2:
		var s := 1.0 - 2.0 * c
		var l: Array = _brins[c]
		var racine: Vector3 = b * Vector3(0.030 * s, -0.045, -0.02 if _tenu_ > 0.4 else -0.10)
		if l.size() != BRIN: l.clear(); for i in BRIN: l.append(racine - Vector3.UP * 0.05 * i)
		var main: Vector3 = h.modele.main_ici(c)
		var pas_ := 0.085
		for i in BRIN:
			var q := float(i) / (BRIN - 1)
			var libre: Vector3 = (racine if i == 0 else l[i - 1] + ((l[i] - l[i - 1]) + Vector3(0, -1.1 * dt, 0) + Vector3(sin(tps * 3.1 + i + c * 2.0), 0, cos(tps * 2.3 + i * 0.8 + c)) * 0.010).limit_length(pas_))
			var tendu := racine.lerp(main, q) + b.basis.orthonormalized() * Vector3(s * 0.05 * sin(PI * q), 0, 0)
			l[i] = libre.lerp(tendu, _tenu_)
		var large := 0.046
		var cote: Vector3 = b.basis.x.normalized()
		for i in BRIN - 1:
			var w0 := cote * large * (1.0 if i > 0 else 0.6); var w1 := cote * large * (1.0 if i < BRIN - 2 or _tenu_ > 0.4 else 0.35)
			_bande(im, l[i] - w0, l[i] + w0, l[i + 1] - w1, l[i + 1] + w1)
		if _tenu_ > 0.4:                                    # la boucle, autour de la main
			var av := b.basis.z.normalized()
			for k in 8:
				var a0 := TAU * k / 8.0; var a1 := TAU * (k + 1) / 8.0
				var e0 := main + (Vector3.UP * cos(a0) + av * sin(a0)) * 0.085 - Vector3.UP * 0.05; var e1 := main + (Vector3.UP * cos(a1) + av * sin(a1)) * 0.085 - Vector3.UP * 0.05
				_bande(im, e0 - cote * 0.030, e0 + cote * 0.030, e1 - cote * 0.030, e1 + cote * 0.030)
	im.surface_end()
static func _bande(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	for t in [[a, b, c, n], [b, d, c, n], [a, c, b, -n], [b, c, d, -n]]:
		for i in 3: im.surface_set_normal(t[3]); im.surface_add_vertex(t[i] + t[3] * 0.003)

func saute_a(p: Vector3) -> void:
	var o: Vector3 = monde.heros.global_position + Vector3.UP * TETE
	if is_inside_tree() and p.distance_to(o) < 5.0: p = o + (p - o).limit_length(_place_libre(o, p - o))      # (tout près d'Ocre : jamais de l'autre côté du mur)
	global_position = p
	_v = Vector3.ZERO
	_miettes = []

# --- elle ne traverse pas les murs : elle se tient là où il y a la place autour d'Ocre, glisse le long de ce qui la gêne, et le suit par où il est passé
const TETE := 1.45                      # d'où l'on regarde s'il y a la place : la tête d'Ocre
const AILES := 0.42                     # la place de ses ailes
const PLACES := [Vector3(0.95, 1.75, -0.35), Vector3(-0.95, 1.75, -0.35), Vector3(0.30, 2.15, -0.55), Vector3(0.20, 2.20, 0.25), Vector3(0.0, 1.70, -0.95)]
var _cote := 0
var _t_cote := 0.0
var _miettes := []                      # par où Ocre est passé (la hauteur de sa tête)
var _perdue := 0.0
func _place_libre(de: Vector3, vers: Vector3) -> float: return monde.cam._avance_libre(de, vers, AILES, 25)
func _ou(i: int, p: Vector3, av: Vector3) -> Vector3:
	var q: Vector3 = PLACES[i]
	return p + Vector3(av.z, 0, -av.x) * q.x + av * q.z + Vector3.UP * q.y
func _se_place(p: Vector3, av: Vector3, dt: float) -> Vector3:
	var o := p + Vector3.UP * TETE
	var a := _ou(_cote, p, av) - o
	var l := _place_libre(o, a)
	_t_cote -= dt
	if _t_cote <= 0.0 and (_cote != 0 or l < a.length() * 0.95):
		_t_cote = 0.15
		var mieux := l / a.length() + 0.10                      # (elle ne change pas de côté pour rien)
		for i in PLACES.size():
			var b := _ou(i, p, av) - o
			var k := _place_libre(o, b) / b.length() + (0.25 if i == 0 else 0.0)
			if i != _cote and k > mieux + (0.0 if i else 0.10): mieux = k; _cote = i; a = b; l = _place_libre(o, b); _t_cote = 0.6
	return o + a.limit_length(l) + Vector3.UP * 0.10 * sin(age * 2.1) * float(l >= a.length() - 0.01)
func _voit(a: Vector3, b: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 25)).is_empty()
func _chemin(p: Vector3, voulu: Vector3, dt: float) -> Vector3:
	var o := p + Vector3.UP * TETE
	if _miettes.is_empty() or _miettes[-1].distance_to(o) > 0.45: _miettes.append(o)
	if _miettes.size() > 40: _miettes.pop_front()
	if _voit(global_position, voulu): _perdue = 0.0; return voulu
	for i in range(_miettes.size() - 1, -1, -1):
		if _voit(global_position, _miettes[i]): _perdue = 0.0; return _miettes[i]
	_perdue += dt
	if _perdue > 0.5: _perdue = 0.0; saute_a(voulu)            # (derrière un mur, sans aucun chemin : elle est déjà là)
	return voulu
func _avance(pas: Vector3) -> void:
	for k in 2:
		var l := pas.length()
		if l < 0.0005: return
		var libre: float = monde.cam._avance_libre(global_position, pas, 0.20, 25)
		if libre >= l - 0.001: global_position += pas; return
		var de := global_position
		global_position += pas / l * libre
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + pas / l * (l + 0.5), 25))
		if r.is_empty(): return
		var n: Vector3 = r.normal
		pas = (pas / l * (l - libre)).slide(n)
		_v = _v.slide(n)
func _process(dt: float) -> void:
	age += dt
	var h: Node3D = monde.heros
	_vole(h, dt)
	_noue(h, dt)
	var oeil: Camera3D = monde.cam.oeil      # elle ne se met pas devant l'image : tout près de la caméra, elle s'efface
	var q := global_position.distance_to(oeil.global_position)
	var pr := clampf((1.8 - q) / 0.8, 0.0, 1.0) if monde.cam.fixe == null and visible else 0.0
	corps.pres(pr)
	monde.cam.fond("plume", q + 0.7 if pr > 0.0 else 0.0)
func _vole(h, dt: float) -> void:
	if not visible: return
	var p: Vector3 = h.get_global_transform_interpolated().origin
	if _en_avion(p, h, dt): return
	var av := Vector3(sin(h.cap), 0, cos(h.cap))
	var suit: bool = but == null and not h.plane                # (une scène, elle, sait par où elle la fait passer)
	var voulu: Vector3 = but if but != null else _se_place(p, av, dt)
	if suit and global_position.distance_to(voulu) < 25.0: voulu = _chemin(p, voulu, dt)
	var d := voulu - global_position
	if h.plane and but == null:             # dépliée au-dessus d'Ocre, comme un cerf-volant
		_v = Vector3.ZERO
		var o := p + Vector3.UP * TETE
		var a := Vector3.UP * ((2.14 if a_ruban() else 2.02) - TETE) - av * 0.05
		global_position = global_position.lerp(o + a.limit_length(maxf(0.30, _place_libre(o, a))), 1.0 - exp(-22.0 * dt))
		rotation.y = lerp_angle(rotation.y, h.cap, 1.0 - exp(-14.0 * dt))
		corps.scale = corps.scale.lerp(Vector3.ONE * 2.7, 1.0 - exp(-14.0 * dt))
		corps.rotation.x = -0.05 - clampf(h.vy * 0.03, -0.3, 0.3)
		corps.os["aileG"].rotation = Vector3(0, 0, 0.10 + 0.07 * sin(age * 9.0))
		corps.os["aileD"].rotation = Vector3(0, 0, -0.10 - 0.07 * sin(age * 9.0))
		corps.vit(dt)
		return
	corps.scale = corps.scale.lerp(Vector3.ONE * 1.35, 1.0 - exp(-10.0 * dt))
	if d.length() > 25.0: saute_a(voulu)
	_v = _v.lerp((d * (11.0 if vite else 4.5)).limit_length(14.0), 1.0 - exp((-24.0 if vite else -6.0) * dt))
	if suit: _avance(_v * dt)
	else: global_position += _v * dt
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
