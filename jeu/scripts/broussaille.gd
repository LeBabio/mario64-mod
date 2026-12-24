class_name Broussaille
extends Node3D
# Les buissons et les parterres de fleurs : on y passe, mais ça freine, ça bruisse, et les feuilles s'écartent (voir ecarte() dans les shaders).

var monde
var coins := []                        # [milieu, rayon, hauteur, le nœud, fleurs ?]
var dedans := 0.0                      # 0 : dehors ; 1 : au beau milieu
var _dans = null
var _pas := 0.0

func _init(w) -> void: monde = w
func _ready() -> void:
	for x in monde.lieu.get_children():
		if x is Objets.Decor and x.buisson:
			var b: AABB = x.boite()
			coins.append([Vector3(b.get_center().x, x.global_position.y, b.get_center().z), 0.36 * (b.size.x + b.size.z) / 2.0 + 0.24, b.size.y, x, false])
	for d in monde.infos.get("batis", []):
		if d["nom"] != "massif" or d.has("si") and not monde.vrai(d["si"]): continue
		coins.append([Vector3(d["pos"][0], d["pos"][1], d["pos"][2]), float(d.get("rayon", 1.0)) * 0.92, 0.5, null, true])

func ici(p: Vector3) -> Array:
	for c in coins:
		var d: Vector3 = p - c[0]
		if d.y < -0.5 or d.y > c[2] * 0.8: continue
		if Vector2(d.x, d.z).length() < c[1]: return c
	return []

func _physics_process(dt: float) -> void:
	var h: Heros = monde.heros
	RenderingServer.global_shader_parameter_set("frole", Vector4(h.global_position.x, h.global_position.y, h.global_position.z, 1.0 if h.visible else 0.0))
	var c := ici(h.global_position) if h.etat not in [Heros.E.OMBRE, Heros.E.FIGE] else []
	var but := 0.0
	if not c.is_empty(): but = 1.0 - smoothstep(0.55, 1.0, Vector2(h.global_position.x - c[0].x, h.global_position.z - c[0].z).length() / float(c[1])) * 0.6
	dedans = move_toward(dedans, but, dt * 6.0)
	var v := h.velocity.length()
	var qui = c[0] if not c.is_empty() else null
	if qui != _dans:                        # on entre, ou on sort : un grand frisson
		if v > 1.0: _frisson(c if not c.is_empty() else ici_centre(_dans), h, 1.0)
		_dans = qui
	if qui == null: return
	_pas += v * dt
	if _pas > 0.75: _pas = 0.0; _frisson(c, h, 0.5)

func ici_centre(p) -> Array:
	for c in coins: if c[0] == p: return c
	return []
func _frisson(c: Array, h: Heros, force: float) -> void:
	if c.is_empty(): return
	Jeu.son("froisse", randf_range(0.9, 1.15) * (1.25 if c[4] else 1.0), 0.45 + 0.35 * force)
	var vert := Jeu.pigment("vert") or not Jeu.fait("nuit")
	var t: Color = (Color("f7dce4") if randf() < 0.5 else Color("fff3c0")) if c[4] and vert else (Color("7dbb4a") if vert else Color("e9dfca"))
	Formes.particules(monde.lieu, h.global_position + Vector3.UP * (0.4 if c[4] else 0.7), t, int(3 + 4 * force), 2.2, 0.09, 0.7)
	if c[3] != null: c[3].secoue(h.velocity, force)
