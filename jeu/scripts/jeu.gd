extends Node
# Ce qui est commun à tout le jeu : commandes, sauvegarde, sons, retour des couleurs.

signal message(texte: String, duree: float)
signal compte_change

const FICHIER := "user://partie.json"
var partie := {"eclats": {}, "miroirs": {}}
var reglages := {"sensibilite": 1.0, "inverse_y": false, "musique": 0.7, "sons": 0.9}
var manette := false
var essais := false            # tests automatiques : rien n'est lu ni écrit sur le disque
var rayon_max := 160.0

var _sons := {}
var _voix: Array[AudioStreamPlayer] = []
var _musique: AudioStreamPlayer
var _onde: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	essais = args.has("--essais") or args.has("--captures") or args.has("--demo")
	_commandes()
	if not essais: charger()
	for f in ["saut", "saut2", "saut3", "mur", "pas", "chute", "pilon", "elan", "pinceau", "goutte", "vermillon", "eclat", "splotch",
			"mal", "plouf", "miroir", "toile", "menu", "parle", "m_jardin", "m_vallee"]:
		_sons[f] = load("res://assets/sons/%s.wav" % f)
	for i in 12:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voix.append(v)
	_musique = AudioStreamPlayer.new()
	add_child(_musique)

# --- commandes : positions physiques des touches (WASD d'un clavier anglais = ZQSD d'un clavier français)
func _commandes() -> void:
	var t := {
		"avant": [KEY_W, KEY_UP], "arriere": [KEY_S, KEY_DOWN], "gauche": [KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT],
		"saut": [KEY_SPACE], "coup": [KEY_J], "bas": [KEY_SHIFT, KEY_CTRL], "parler": [KEY_E, KEY_ENTER],
		"recentrer": [KEY_R], "pause": [KEY_ESCAPE], "aide": [KEY_F1],
	}
	var b := {
		"saut": [JOY_BUTTON_A], "coup": [JOY_BUTTON_X, JOY_BUTTON_B], "parler": [JOY_BUTTON_Y],
		"bas": [JOY_BUTTON_LEFT_SHOULDER], "recentrer": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_RIGHT_STICK],
		"pause": [JOY_BUTTON_START], "aide": [JOY_BUTTON_BACK],
	}
	var axes := {
		"avant": [JOY_AXIS_LEFT_Y, -1.0], "arriere": [JOY_AXIS_LEFT_Y, 1.0], "gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0],
		"cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0], "cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0],
	}
	for a in ["avant", "arriere", "gauche", "droite", "saut", "coup", "bas", "parler", "recentrer", "pause", "aide",
			"cam_haut", "cam_bas", "cam_gauche", "cam_droite"]:
		InputMap.add_action(a, 0.2)
		for k in t.get(a, []):
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		for k in b.get(a, []):
			var e := InputEventJoypadButton.new()
			e.button_index = k
			e.device = -1
			InputMap.action_add_event(a, e)
		if axes.has(a):
			var e := InputEventJoypadMotion.new()
			e.axis = axes[a][0]
			e.axis_value = axes[a][1]
			e.device = -1
			InputMap.action_add_event(a, e)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("coup", clic)
	var g := InputEventJoypadMotion.new()       # la gâchette gauche : s'accroupir
	g.axis = JOY_AXIS_TRIGGER_LEFT
	g.axis_value = 1.0
	g.device = -1
	InputMap.action_add_event("bas", g)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): manette = true
	elif e is InputEventKey or e is InputEventMouseButton: manette = false

func touche(action: String) -> String:
	var m := {"saut": "A", "coup": "X", "bas": "LB", "parler": "Y", "recentrer": "RB", "pause": "Start"}
	var c := {"saut": "Espace", "coup": "Clic gauche", "bas": "Maj", "parler": "E", "recentrer": "R", "pause": "Échap"}
	return (m if manette else c).get(action, action)

# --- sauvegarde
func charger() -> void:
	if not FileAccess.file_exists(FICHIER): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if d is Dictionary:
		partie.merge(d.get("partie", {}), true)
		reglages.merge(d.get("reglages", {}), true)

func sauver() -> void:
	if essais: return
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"partie": partie, "reglages": reglages}))

func effacer() -> void:
	partie = {"eclats": {}, "miroirs": {}}
	sauver()

func a(genre: String, niveau: String, id: int) -> bool:
	return partie[genre].get(niveau, []).any(func(x): return int(x) == id)

func noter(genre: String, niveau: String, id: int) -> void:
	if a(genre, niveau, id): return
	if not partie[genre].has(niveau): partie[genre][niveau] = []
	partie[genre][niveau].append(id)
	sauver()
	compte_change.emit()

func nombre(genre: String, niveau: String) -> int:
	return partie[genre].get(niveau, []).size()

func total_eclats() -> int:
	var n := 0
	for k in partie["eclats"]: n += partie["eclats"][k].size()
	return n

# --- sons
func son(nom: String, hauteur := 1.0, volume := 1.0) -> void:
	for v in _voix:
		if not v.playing:
			v.stream = _sons[nom]
			v.pitch_scale = hauteur
			v.volume_db = linear_to_db(maxf(0.001, volume * reglages["sons"]))
			v.play()
			return

func musique(nom: String) -> void:
	var s: AudioStreamWAV = _sons["m_" + nom]
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	_musique.stream = s
	regler_musique()
	_musique.play()

func regler_musique() -> void:
	_musique.volume_db = linear_to_db(maxf(0.001, 0.55 * reglages["musique"]))

# --- les couleurs du lieu : 0 = croquis, 1 = tout est peint
func _g(nom: String, v) -> void:
	RenderingServer.global_shader_parameter_set(nom, v)

func saturation(n: int, total: int) -> float:
	return clampf(0.08 + 0.92 * sqrt(float(n) / maxf(1.0, total)), 0.0, 1.0)       # (le premier éclat se voit tout de suite)

func couleurs(sat: float) -> void:
	if _onde: _onde.kill()
	_g("couleur_rayon", 0.0)
	_g("couleur_avant", sat)
	_g("couleur_apres", sat)
	_g("couleur_ciel", sat)

func onde(centre: Vector3, avant: float, apres: float) -> void:
	if _onde: _onde.kill()
	_g("couleur_centre", centre)
	_g("couleur_avant", avant)
	_g("couleur_apres", apres)
	_onde = create_tween().set_parallel()
	_onde.tween_method(func(r): _g("couleur_rayon", r), 0.0, rayon_max, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_onde.tween_method(func(s): _g("couleur_ciel", s), avant, apres, 3.5)
	_onde.chain().tween_callback(func(): couleurs(apres))
