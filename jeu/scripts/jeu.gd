extends Node
# Ce qui est commun à tout le jeu : commandes, sauvegarde, sons, retour des couleurs.

signal message(texte: String, duree: float)
signal compte_change

const REGLAGES := "user://reglages.json"
var partie_n := 1                  # la partie ouverte (il y en a trois)
const VERSION := 3                 # 3 : la vie, les bocaux et la peinture ont changé ; une partie plus ancienne recommence (l'ancien fichier est gardé à côté)
const VIDE := {"niveau": 1, "eveilles": {}, "eclats": {}, "miroirs": {}, "pigments": [], "etapes": {}, "parcelles": {}, "barrages": {}, "lieu": "jardin", "bocal": 0, "maisons": {}, "maisons_su": {}, "achats": {}, "porte": {}, "croquis": [], "choix": {}, "cadeaux": {}, "temps": 0.0, "pots": {"jaune": 0.0, "bleu": 0.0, "rouge": 0.0}, "perles": {}, "coins": {}, "seches": {}, "ombres": {}, "version": VERSION, "recits": {}, "bancs": {}}
const PIGMENTS := ["jaune", "bleu", "vert", "rouge", "violet"]              # les couleurs du monde (une valeur chacune dans les shaders)
const ROUE := ["jaune", "vert", "bleu", "violet", "rouge", "orange"]       # la palette : trois primaires, et entre deux, leur mélange
const CONTRAIRES := {"violet": "jaune", "jaune": "violet", "orange": "bleu", "bleu": "orange", "rouge": "vert", "vert": "rouge"}      # chaque encre, et la couleur qui lui manque
const RECETTES := {"vert": ["jaune", "bleu"], "violet": ["bleu", "rouge"], "orange": ["rouge", "jaune"]}
var partie := VIDE.duplicate(true)
var reglages := {"dessin": 1.0, "sensibilite": 1.0, "suivi": 1.0, "inverse_y": false, "musique": 0.7, "sons": 0.9, "plein": false, "finesse": 1.0, "souple": true, "cadence": 60, "retournement": 1.0, "atelier": false}
var triche := {"vol": false, "intouchable": false, "peinture": false, "sauts": false, "infos": false, "collisions": false, "paix": false}      # (l'atelier du développeur ; jamais enregistré)
var manette := false
# --- la difficulté, propre à chaque partie, et qu'on change quand on veut (Réglages)
const NIVEAUX := [["Au crayon", "Tout se gomme : tomber ne fait pas mal, Ocre se soigne tout seul, on a plus de temps."],
	["À la peinture", "L'aventure comme elle est prévue."],
	["À l'encre", "Rien ne s'efface : deux points de vie pour commencer, des ennemis plus vifs, moins de temps."]]
func niveau() -> int: return clampi(int(partie.get("niveau", 1)), 0, 2)
func allure() -> float: return [0.82, 1.0, 1.16][niveau()]              # la vitesse des ennemis
func large() -> float: return [1.5, 1.0, 0.85][niveau()]                # le temps des épreuves
var passe_dialogues := true
var reponse := 0                   # (pour les essais : ce qu'on répond aux questions)
var vite := false              # essais : les scènes et les dialogues passent tout seuls
var essais := false            # tests automatiques : rien n'est lu ni écrit sur le disque
var rayon_max := 160.0

var _sons := {}
var _voix: Array[AudioStreamPlayer] = []
var _musique: AudioStreamPlayer
var _fond: AudioStreamPlayer              # l'ambiance du lieu, en boucle
var _musique2: AudioStreamPlayer          # ce qui s'en va, pendant que le nouveau morceau arrive
var _fond2: AudioStreamPlayer
# les sons : un .ogg (outils/bruitages.py), parfois en plusieurs variantes (nom_1, nom_2...), sinon le .wav de outils/composer_sons.py
const SONS := ["rail", "rail_roule", "saut", "saut2", "saut3", "mur", "pas", "chute", "pilon", "elan", "pinceau", "goutte", "vermillon", "eclat", "splotch", "mal", "plouf", "miroir", "toile", "menu",
	"parle", "vent", "pigment", "porte", "tic", "feuille", "pousse", "feu"]
const MUSIQUES := ["m_jardin", "m_vallee", "m_gris", "m_bourg", "m_nuit", "m_collines", "m_mine", "m_fete", "m_coulisses", "m_reve", "m_iles", "m_grandpays", "m_cuisine", "m_biblio", "m_livre", "m_sepia", "m_dernier", "m_page", "m_fin", "m_reflet", "m_puits", "m_combat", "m_nuit_etoilee"]
const AMBIANCES := ["a_jardin", "a_bourg", "a_vallee", "a_collines", "a_mine", "a_fete", "a_blanc", "a_dedans", "a_coulisses", "a_reve", "a_iles", "a_grandpays", "a_cuisine", "a_biblio", "a_livre", "a_sepia", "a_reflet", "a_puits", "a_sous", "a_nuit_etoilee", "a_cascade"]
# les sons plus précis, et celui qui les remplace tant qu'ils ne sont pas là
const REPLI := {"coa": "boing", "coin": "boing", "bele": "mouton", "vapo": "elan", "lavage": "plouf", "pouf": "pilon", "petite_etoile": "miroir", "lampe_souffle": "tic", "retourne": "porte", "eau_monte": "plouf", "eau_descend": "plouf", "conque": "miroir", "conque_felee": "miroir", "coquille": "pilon", "chaine": "porte", "encre": "splotch", "outremer": "miroir", "outremer_dort": "vent", "outremer_a": "elan", "atchoum": "plouf", "souffle": "elan", "bonde": "porte", "toc": "pilon", "traverse": "plouf", "rond": "miroir", "verre": "goutte", "vitrail": "miroir", "lampe": "miroir", "phare": "projecteur", "cloche": "miroir", "manivelle": "porte", "taille": "frotte", "taille_vu": "menu", "coince": "gomme", "copeaux": "splotch", "carte": "peinture", "vue": "miroir", "pas_herbe": "pas", "pas_pierre": "pas", "pas_bois": "pas", "pas_papier": "pas", "peinture": "pinceau", "nage": "plouf", "papier": "feu", "fusee": "splotch", "gomme": "pilon", "boing": "saut2", "frotte": "pas",
	"soufflet": "elan", "projecteur": "porte", "murmure": "miroir", "mouton": "saut2", "ombre": "splotch", "levier": "porte", "plane": "elan", "engrenage": "tic", "ballon": "splotch", "carillon": "miroir",
	"avion": "elan", "nuage": "feuille", "loupe": "goutte", "revele": "miroir", "cadeau": "pigment", "ping": "tic", "gresille": "feu", "chauffe": "tic", "bouilloire": "soufflet", "trappe": "porte", "livre": "frotte", "pages": "feuille", "depliage": "livre", "grande_page": "pages", "gratte": "copeaux", "toupie": "boing", "grelot": "tic", "source": "plouf", "remous": "nage", "roue": "engrenage", "voile": "feuille", "chien": "parle", "miaou": "parle", "ronron": "tic", "gorgee": "goutte", "hoquet": "goutte", "beurk": "splotch", "grince": "porte", "compas": "miroir", "etoile": "goutte", "trait_or": "miroir", "constellation": "pigment", "pli": "feuille", "embarque": "feuille", "mouchette": "boing", "grande_aile": "elan", "froisse": "feuille", "seche": "toc", "flaque": "splotch", "assis": "tic", "sangle": "levier", "retrouve": "cadeau", "cle": "porte", "crayon": "frotte", "neige": "miroir", "papier_vole": "froisse", "ting": "ping", "applaudit": "feuille", "accordeon": "soufflet", "note": "miroir"}
var _onde: Tween
var essai_sauve := false               # (l'essai de la sauvegarde, et lui seul, écrit vraiment)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	vite = args.has("--essais")
	essais = args.has("--essais") or args.has("--captures") or args.has("--demo") or args.has("--mesure") or args.has("--pellicule") or args.has("--collisions") or args.has("--chutes") or args.has("--sauts") or args.has("--rayon") or args.has("--places") or args.has("--fantomes") or args.has("--camera") or args.has("--pose") or args.has("--catalogue")
	_commandes()
	if not essais: charger(); regler_image()
	for f in SONS + MUSIQUES + AMBIANCES: _sons[f] = _variantes(f)
	for f in REPLI:
		_sons[f] = _variantes(f)
		if _sons[f].is_empty(): _sons[f] = _sons[REPLI[f]]
	if _sons["a_livre"].is_empty(): _sons["a_livre"] = _sons["a_dedans"]
	if _sons["a_sepia"].is_empty(): _sons["a_sepia"] = _sons["a_bourg"]
	if _sons["m_reflet"].is_empty(): _sons["m_reflet"] = _sons["m_vallee"]
	if _sons["m_puits"].is_empty(): _sons["m_puits"] = _sons["m_reflet"]
	if _sons["m_combat"].is_empty(): _sons["m_combat"] = _sons["m_fete"]
	if _sons["m_sepia"].is_empty(): _sons["m_sepia"] = _sons["m_livre"]
	_bus_du_monde()
	for i in 12:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voix.append(v)
	_musique = _lecteur(); _musique2 = _lecteur()
	_fond = _lecteur(); _fond2 = _lecteur()
	_sous = AudioStreamPlayer.new()
	add_child(_sous)

# --- commandes : positions physiques des touches (WASD d'un clavier anglais = ZQSD d'un clavier français)
func _commandes() -> void:
	var t := {
		"avant": [KEY_W, KEY_UP], "arriere": [KEY_S, KEY_DOWN], "gauche": [KEY_A, KEY_LEFT], "droite": [KEY_D, KEY_RIGHT],
		"saut": [KEY_SPACE], "coup": [KEY_J], "bas": [KEY_SHIFT, KEY_CTRL], "parler": [KEY_E, KEY_ENTER], "peindre": [KEY_K], "couleur": [KEY_C], "couleur_avant": [KEY_TAB, KEY_X],
		"recentrer": [KEY_R], "vue": [KEY_V], "gratter": [KEY_F], "pause": [KEY_ESCAPE], "aide": [KEY_F1],
	}
	var b := {
		"saut": [JOY_BUTTON_A], "coup": [JOY_BUTTON_X, JOY_BUTTON_B], "parler": [JOY_BUTTON_Y],
		"couleur": [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_STICK], "couleur_avant": [JOY_BUTTON_DPAD_LEFT], "bas": [JOY_BUTTON_LEFT_SHOULDER], "recentrer": [JOY_BUTTON_RIGHT_SHOULDER], "vue": [JOY_BUTTON_RIGHT_STICK],
		"pause": [JOY_BUTTON_START], "aide": [JOY_BUTTON_BACK], "carte": [JOY_BUTTON_DPAD_DOWN], "gratter": [JOY_BUTTON_DPAD_UP],
	}
	var axes := {
		"avant": [JOY_AXIS_LEFT_Y, -1.0], "arriere": [JOY_AXIS_LEFT_Y, 1.0], "gauche": [JOY_AXIS_LEFT_X, -1.0], "droite": [JOY_AXIS_LEFT_X, 1.0],
		"cam_haut": [JOY_AXIS_RIGHT_Y, -1.0], "cam_bas": [JOY_AXIS_RIGHT_Y, 1.0], "cam_gauche": [JOY_AXIS_RIGHT_X, -1.0], "cam_droite": [JOY_AXIS_RIGHT_X, 1.0],
	}
	for a in ["avant", "arriere", "gauche", "droite", "saut", "coup", "bas", "parler", "recentrer", "vue", "pause", "aide", "carte", "peindre", "couleur", "couleur_avant", "gratter",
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
	var m := InputEventKey.new()                # la carte : la lettre M, où qu'elle soit sur le clavier
	m.keycode = KEY_M
	InputMap.action_add_event("carte", m)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("coup", clic)
	var g := InputEventJoypadMotion.new()       # la gâchette gauche : s'accroupir
	g.axis = JOY_AXIS_TRIGGER_LEFT
	g.axis_value = 1.0
	g.device = -1
	InputMap.action_add_event("bas", g)
	var d := InputEventMouseButton.new()       # peindre : clic droit, ou la gâchette droite
	d.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("peindre", d)
	g = InputEventJoypadMotion.new()
	g.axis = JOY_AXIS_TRIGGER_RIGHT
	g.axis_value = 1.0
	g.device = -1
	InputMap.action_add_event("peindre", g)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): manette = true
	elif e is InputEventKey or e is InputEventMouseButton: manette = false

func touche(action: String) -> String:
	var m := {"saut": "A", "coup": "X", "bas": "LB", "parler": "Y", "recentrer": "RB", "vue": "clic du stick droit", "pause": "Start", "peindre": "RT", "couleur": "croix", "carte": "croix bas", "gratter": "croix haut"}
	var c := {"saut": "Espace", "coup": "Clic gauche", "bas": "Maj", "parler": "E", "recentrer": "R", "vue": "V", "pause": "Échap", "peindre": "Clic droit", "couleur": "C", "carte": "M", "gratter": "F"}
	return (m if manette else c).get(action, action)

# --- sauvegarde
func _fichier(i: int) -> String: return "user://partie_%d.json" % i
func _lit(f: String) -> Dictionary:
	if not FileAccess.file_exists(f): return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	return d if d is Dictionary else {}
func charger() -> void:
	var v := _lit("user://partie.json")                     # (l'ancienne sauvegarde unique devient la partie 1)
	if v.has("reglages"):
		if fiche(1).is_empty() and v.get("partie", {}).has("etapes"): _ecrit(_fichier(1), JSON.stringify(v["partie"]))
		reglages.merge(v["reglages"], true)
		DirAccess.rename_absolute("user://partie.json", "user://partie_ancienne.json")
	var r := _lit(REGLAGES)
	reglages.merge(r.get("reglages", {}), true)
	partie_n = clampi(int(r.get("partie", 1)), 1, 3)
	ouvrir(partie_n)
func fiche(i: int) -> Dictionary:                        # une partie, telle qu'elle est écrite (vide si elle n'a pas commencé)
	ecrit_tout()
	var d := _lit(_fichier(i))
	if not d.get("etapes", {}).has("accueil"): return {}
	if int(d.get("version", 1)) < VERSION:                # une partie d'avant la refonte : on la range à côté, et on recommence
		DirAccess.rename_absolute(_fichier(i), _fichier(i).replace(".json", "_avant.json"))
		Trace.oublier(i)
		rangees = true
		return {}
	var p := VIDE.duplicate(true).merged(d, true)
	# une partie du premier lot : les miroirs s'y réveillaient d'un coup, sans leur aventure. S'il manque encore le bleu, ils se rendorment
	if not p["pigments"].has("bleu") and not ["lampions_vallee", "tain_vallee", "rayon_vallee"].any(func(e): return p["etapes"].has(e)): p["miroirs"].erase("vallee")
	return p
var rangees := false                                      # (l'écran titre le dit une fois)
func ouvrir(i: int) -> void:
	ecrit_tout()                                          # (d'abord celle qu'on quitte, tant que c'est encore elle)
	Trace.fermer()
	partie_n = i
	partie = VIDE.duplicate(true)
	partie.merge(fiche(i), true)
	_neuf_pays()
func _neuf_pays() -> void:                               # une partie d'avant le nouveau Grand Pays : ses bancs et ses ombres n'y sont plus
	if partie.has("pays_neuf"): return
	partie["pays_neuf"] = 1
	for q in ["grandpays", "collines"]: partie["bancs"].erase(q); partie["ombres"].erase(q)
func supprimer(i: int) -> void:
	ecrit_tout()
	Trace.oublier(i)
	if FileAccess.file_exists(_fichier(i)): DirAccess.remove_absolute(_fichier(i))
	if i == partie_n: Trace.fermer(); partie = VIDE.duplicate(true)
# Écrire un fichier peut figer l'image (surtout sous Windows), et une seule scène demande parfois dix sauvegardes : « sauver » lève un drapeau,
# et on écrit au plus deux fois par seconde, dans un fil à part. « ecrit_tout » : tout de suite (en quittant, en changeant de partie).
static func _ecrit(f: String, texte: String) -> void:
	var h := FileAccess.open(f + ".neuf", FileAccess.WRITE)
	if h == null: return
	h.store_string(texte)
	h.close()
	DirAccess.rename_absolute(f + ".neuf", f)              # (coupé en plein milieu, l'ancien fichier est encore entier)
var _a_ecrire := false
var _fil := -1
var _depuis_ecrit := 9.0
func _lance_ecriture() -> void:
	_a_ecrire = false
	_depuis_ecrit = 0.0
	var l := [[REGLAGES, JSON.stringify({"reglages": reglages, "partie": partie_n})]]
	if fait("accueil"): l.append([_fichier(partie_n), JSON.stringify(partie)])
	_fil = WorkerThreadPool.add_task(func(): for x in l: _ecrit(x[0], x[1]))
func _attend_fil() -> void:
	if _fil >= 0: WorkerThreadPool.wait_for_task_completion(_fil)
	_fil = -1
func ecrit_tout() -> void:
	_attend_fil()
	if _a_ecrire: _lance_ecriture(); _attend_fil()
func _notification(q: int) -> void:
	if q in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE, NOTIFICATION_CRASH, NOTIFICATION_APPLICATION_FOCUS_OUT]: ecrit_tout()
func _process(dt: float) -> void:
	_depuis_ecrit += dt
	_fondus(dt)
	if _fil >= 0 and WorkerThreadPool.is_task_completed(_fil): _attend_fil()
	if _a_ecrire and _fil < 0 and _depuis_ecrit > 0.5: _lance_ecriture()
	if fait("accueil") and not get_tree().paused: partie["temps"] = float(partie.get("temps", 0.0)) + minf(dt, 0.1)
	if reglages["souple"] and not essais and not get_tree().paused and DisplayServer.window_is_focused():
		_t_souple += dt
		if _t_souple >= 1.0:
			_t_souple = 0.0
			var ecran := DisplayServer.screen_get_refresh_rate()
			var cible := minf(float(reglages["cadence"]) if int(reglages["cadence"]) > 0 else 60.0, ecran if ecran > 1.0 else 60.0)
			if souple(float(Engine.get_frames_per_second()), cible): regler_image()

# le jeu peine ? l'image devient un peu moins fine, juste ce qu'il faut ; elle redevient fine quand tout va bien
var allege := 1.0
var _t_souple := 0.0
var _peine := 0
var _aise := 0
var _attente := 8                                      # (secondes : on vient d'arriver, tout se prépare)
var _cale := 1.0                                       # plus fin que ça, il peinait déjà
var _fps0 := 0.0
var _vains := 0                                        # alléger n'y a rien changé : ce n'est pas l'image qui coûte
func souple_repart() -> void: _attente = 8; _peine = 0; _aise = 0; _cale = 1.0; _vains = 0
func souple(fps: float, cible: float) -> bool:         # une fois par seconde ; vrai : la finesse a changé
	if _attente > 0: _attente -= 1; return false
	if _vains >= 2: return false
	_peine = _peine + 1 if fps < cible * 0.8 else maxi(0, _peine - 1)
	_aise = _aise + 1 if fps > cible * 0.95 else 0
	if _peine >= 3 and allege > 0.6:
		_vains = _vains + 1 if _fps0 > 0.0 and fps < _fps0 * 1.06 else 0
		_fps0 = fps; _peine = 0; _aise = 0; _attente = 2
		if _vains >= 2: allege = 1.0; return true
		_cale = allege
		allege = maxf(0.6, allege - 0.13)
		return true
	if _aise >= 25 and allege < 1.0 and allege + 0.07 < _cale:
		_aise = 0; _fps0 = 0.0
		allege = minf(1.0, allege + 0.07)
		return true
	return false
func regler_image() -> void:
	if essais: return
	var w := get_window()
	var plein := w.mode == Window.MODE_FULLSCREEN
	if plein != reglages["plein"]: w.mode = Window.MODE_FULLSCREEN if reglages["plein"] else Window.MODE_WINDOWED
	w.scaling_3d_scale = float(reglages["finesse"]) * (allege if reglages["souple"] else 1.0)
	Engine.max_fps = int(reglages["cadence"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if int(reglages["cadence"]) == 0 else DisplayServer.VSYNC_ENABLED)

func perles_trouvees() -> int: return partie["perles"].values().reduce(func(a, l): return a + l.size(), 0)
func sauver() -> void:
	if essais and not essai_sauve: return
	_a_ecrire = true

func effacer() -> void:
	ecrit_tout()
	Trace.oublier(partie_n)
	Trace.fermer()
	partie = VIDE.duplicate(true)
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

const ESSAI := true                             # la version que le joueur essaie : F2 à F6 marchent toujours. À mettre à « false » le jour où le jeu sort : il faudra alors le code, ou tout avoir retrouvé.
func outils_ouverts() -> bool: return ESSAI or essais or bool(reglages["atelier"])
func tout_trouve() -> bool:                      # la récompense de ceux qui n'ont rien laissé : l'atelier (scripts/histoire.gd, atelier_offert)
	if total_eclats() < Histoire.TOTAL or perles_trouvees() < Histoire.PERLES: return false
	var c := Oublis.coins_en_tout()
	return c[0] >= c[1]
func total_eclats() -> int:
	var n := 0
	for k in partie["eclats"]: n += partie["eclats"][k].size()
	return n

# --- sons
func _variantes(f: String) -> Array:
	var l := []
	for n in [f] + range(1, 9).map(func(i): return "%s_%d" % [f, i]):
		if ResourceLoader.exists("res://assets/sons/%s.ogg" % n): l.append(load("res://assets/sons/%s.ogg" % n))
	if l.is_empty() and ResourceLoader.exists("res://assets/sons/%s.wav" % f): l.append(load("res://assets/sons/%s.wav" % f))
	return l

var entendus := []                                  # les derniers sons (F5 donne leur code)
func son(nom: String, hauteur := 1.0, volume := 1.0) -> void:
	if triche["infos"] and not entendus.has(nom): entendus.push_front(nom); entendus.resize(mini(entendus.size(), 3))
	for v in _voix:
		if not v.playing:
			v.stream = _sons[nom].pick_random()
			v.bus = &"Master" if nom in HORS_DU_MONDE else MONDE
			v.pitch_scale = hauteur
			v.volume_db = linear_to_db(maxf(0.001, volume * reglages["sons"]))
			v.play()
			return

# sous l'eau : tout ce qui vient du monde est étouffé (les menus et les voix restent clairs)
const MONDE := &"Monde"
const HORS_DU_MONDE := ["menu", "parle", "souffle", "conque", "conque_felee", "goutte", "eclat", "pigment"]
var _filtre: AudioEffectLowPassFilter
var _sous: AudioStreamPlayer
func _bus_du_monde() -> void:
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, MONDE)
	_filtre = AudioEffectLowPassFilter.new()
	_filtre.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(i, _filtre)
	AudioServer.set_bus_effect_enabled(i, 0, false)
func etouffe(k: float) -> void:
	if _filtre == null: return
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(MONDE), 0, k > 0.0)
	_filtre.cutoff_hz = 20000.0 * pow(SousEau.COUPE / 20000.0, k)
	_sous.volume_db = linear_to_db(maxf(0.001, 0.8 * k * reglages["sons"]))
	if k > 0.0 and not _sous.playing and not _sons["a_sous"].is_empty():
		_sous.stream = _boucle(_sons["a_sous"][0])
		_sous.play()
	elif k <= 0.0 and _sous.playing: _sous.stop()

# la musique et l'ambiance ne sautent jamais d'un coup : celle d'avant s'en va pendant que l'autre arrive. Un même morceau redemandé continue sans reprendre au début
const FONDU := 1.8
var _parts := {}                          # lecteur -> [ce qu'on en entend (0 à 1), où il va, en combien de secondes]
func _lecteur() -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.bus = MONDE
	add_child(l)
	_parts[l] = [0.0, 0.0, FONDU]
	return l
func _releve(ancien: AudioStreamPlayer, autre: AudioStreamPlayer, s: AudioStream) -> bool:      # vrai : les deux lecteurs échangent leur place
	if ancien.playing and ancien.stream == s: _parts[ancien] = [_parts[ancien][0], 1.0, 0.8]; return false
	var entend: bool = ancien.playing and _parts[ancien][0] > 0.05
	_parts[ancien] = [_parts[ancien][0], 0.0, FONDU]
	autre.stream = s
	_parts[autre] = [0.0, 1.0, FONDU if entend else 0.35]
	_volumes()
	autre.play()
	return true
func _fondus(dt: float) -> void:
	var bouge := false
	for l in _parts:
		var x: Array = _parts[l]
		if x[0] == x[1]: continue
		x[0] = move_toward(x[0], x[1], minf(dt, 0.05) / maxf(0.05, x[2]))      # (le temps d'un chargement ne compte pas)
		bouge = true
		if x[0] <= 0.0: l.stop()
	if bouge: _volumes()
func musique(nom: String) -> void:
	if _releve(_musique, _musique2, _boucle(_sons["m_" + nom][0])): var l := _musique; _musique = _musique2; _musique2 = l

func _boucle(s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	else: s.loop = true
	return s

func ambiance(nom: String) -> void:
	if _sons.get("a_" + nom, []).is_empty(): _parts[_fond] = [_parts[_fond][0], 0.0, FONDU]; return
	if _releve(_fond, _fond2, _boucle(_sons["a_" + nom][0])): var l := _fond; _fond = _fond2; _fond2 = l

func regler_musique() -> void: _volumes()
func _volumes() -> void:                  # (un quart de tour de sinus : à mi-chemin, les deux ensemble s'entendent aussi fort qu'un seul)
	for l in [_musique, _musique2]: l.volume_db = linear_to_db(maxf(0.001, 0.55 * reglages["musique"] * sin(_parts[l][0] * PI / 2)))
	for l in [_fond, _fond2]: l.volume_db = linear_to_db(maxf(0.001, reglages["sons"] * sin(_parts[l][0] * PI / 2)))

func couper_musique(duree := 1.5) -> void: _parts[_musique] = [_parts[_musique][0], 0.0, duree]

# --- l'histoire : ce qui est fait reste fait
func fait(e: String) -> bool: return partie["etapes"].has(e)
func faire(e: String) -> void:
	partie["etapes"][e] = 1
	sauver()
	compte_change.emit()
# les gestes qui s'apprennent en route : chaque couleur retrouvée en donne un
const GESTES := {"long": "jaune"}
func geste(g: String) -> bool: return partie["pigments"].has(GESTES[g]) if GESTES.has(g) else fait("don_" + g)      # (les autres : un cadeau trouvé quelque part)
func pigment(k: String) -> bool: return partie["pigments"].has(k) or not fait("nuit")

# --- les couleurs du monde : une valeur par pigment (voir shaders/couleurs.gdshaderinc)
var _pal := [1.0, 1.0, 1.0, 1.0, 1.0]
func _g(nom: String, v) -> void:
	RenderingServer.global_shader_parameter_set(nom, v)

# --- la peinture : trois pots, et tout le reste vient en mélangeant
const POTS := ["jaune", "bleu", "rouge"]
const MELANGES := {"jaune": {"jaune": 1.0}, "bleu": {"bleu": 1.0}, "rouge": {"rouge": 1.0}, "vert": {"jaune": 0.55, "bleu": 0.55}, "violet": {"bleu": 0.55, "rouge": 0.55}, "orange": {"jaune": 0.55, "rouge": 0.55},
	"ocre": {"jaune": 0.35, "bleu": 0.35, "rouge": 0.35}}      # l'ocre, c'est la « couleur juste » : un peu des trois, et chaque chose retrouve la sienne
func du_pinceau() -> Array: return couleurs_a_soi() + (["ocre"] if fait("couleur_juste") and fait("nuit") else []) + (["eau"] if fait("don_eau") and fait("nuit") else [])
func veille() -> bool: return not fait("nuit")      # avant la Nuit Blanche (docs/debut.md) : on peint avec les couleurs de Garance, et leurs pouvoirs dorment
func couleurs_a_soi() -> Array:                 # ce qu'Ocre sait peindre : rien au réveil
	if veille(): return ROUE.duplicate() if fait("palette_pretee") else ROUE.filter(func(k): return fait("pot_" + k))
	return ROUE.filter(func(k): return partie["pigments"].has(k))
func a_couleur(k: String) -> bool: return fait("nuit") and partie["pigments"].has(k)
func pressent(k: String) -> bool:                # un mélange qu'on ne connaît pas encore, mais dont on a les deux couleurs : « ? »
	return RECETTES.has(k) and not a_couleur(k) and RECETTES[k].all(a_couleur)
func bouche(k: String) -> String: return ("l'" if k == "orange" else "le ") + k
func pots_a_soi() -> Array: return POTS.filter(func(k): return couleurs_a_soi().has(k))
# un bocal : 20 mètres de trait au début, 60 à la fin. Dix agrandissements : cinq avec les grands moments, deux habitants, le petit phare, deux chez Mimosa
const BOCAL := 12.0
const BOCAL_PLUS := 2.4
func bocal_n() -> int: return mini(10, int(partie["achats"].get("pot", 0)) + int(partie["cadeaux"].get("pot", 0)))
func pot_plein() -> float: return BOCAL + BOCAL_PLUS * bocal_n()
func peut_payer(k: String, x: float) -> bool: return triche["peinture"] or GrandPortrait.sans_fin() or MELANGES[k].keys().all(func(p): return float(partie["pots"][p]) >= MELANGES[k][p] * x)
func payer(k: String, x: float) -> void:
	if triche["peinture"] or GrandPortrait.sans_fin(): return
	for p in MELANGES[k]: partie["pots"][p] = maxf(0.0, float(partie["pots"][p]) - MELANGES[k][p] * x)
func verser(p: String, x: float) -> bool:       # faux : le pot est déjà plein
	var avant := float(partie["pots"][p])
	partie["pots"][p] = minf(pot_plein(), avant + x)
	return avant < pot_plein() - 0.2

func palette() -> Array:
	return PIGMENTS.map(func(k): return 1.0 if pigment(k) else 0.0)

func couleurs(p: Array = palette()) -> void:
	if _onde: _onde.kill()
	_pal = p.duplicate()
	_g("couleur_rayon", 0.0)
	_g("pal_avant", Vector4(p[0], p[1], p[2], p[3]))
	_g("pal_apres", Vector4(p[0], p[1], p[2], p[3]))
	_g("pal_plus", Vector4(p[4], p[4], 0.0, 0.0))
	palette_change.emit()

# une couleur telle qu'on la voit aujourd'hui (le jumeau de « connu » : shaders/roue.gdshaderinc)
func _bande(h: float, a: float, b: float) -> float: return smoothstep(a - 0.018, a + 0.018, h) * (1.0 - smoothstep(b - 0.018, b + 0.018, h))
func connue(c: Color, p: Array = _pal) -> Color:
	if p.min() > 0.999: return c
	var gris := 1.0 - smoothstep(0.07, 0.20, c.s)
	var f := [_bande(c.h, 0.040, 0.185), _bande(c.h, 0.455, 0.690), _bande(c.h, 0.185, 0.455), 0.0, _bande(c.h, 0.690, 0.915)]
	f[3] = maxf(0.0, 1.0 - f[0] - f[1] - f[2] - f[4])
	var neutre := clampf(float(p[0]) * 0.36 + float(p[1]) * 0.22 + float(p[2]) * 0.20 + float(p[3]) * 0.14 + float(p[4]) * 0.08, 0.0, 1.0)
	var k := 0.0
	for i in 5: k += float(p[i]) * f[i]
	k = lerpf(k, neutre, gris)
	var l := c.r * 0.30 + c.g * 0.55 + c.b * 0.15
	var q := c
	var m := (1.0 - smoothstep(0.078, 0.118, c.h)) * (1.0 - float(p[3])) * (1.0 - gris)
	if m > 0.0:
		var j := 0.22 + 0.50 * smoothstep(0.02, 0.115, c.h)
		q = c.lerp(Color(l * lerpf(1.05, 1.19, j), l * lerpf(1.0, 1.02, j), l * lerpf(0.92, 0.55, j), c.a), m)
	var g := Color(l * 1.03, l * 0.995, l * 0.96, c.a)
	return g.lerp(q, clampf(k, 0.0, 1.0))
signal palette_change                          # les lampes et la lumière du jour suivent (scripts/monde.gd)

# une vague part d'un point et change la palette du monde entier
func onde(centre: Vector3, apres: Array = palette(), duree := 5.0) -> void:
	if _onde: _onde.kill()
	var a := _pal.duplicate()
	_g("couleur_centre", centre)
	_g("pal_avant", Vector4(a[0], a[1], a[2], a[3]))
	_g("pal_apres", Vector4(apres[0], apres[1], apres[2], apres[3]))
	_onde = create_tween().set_parallel()
	_onde.tween_method(func(w): _pal = range(5).map(func(i): return lerpf(a[i], apres[i], w)); palette_change.emit(), 0.0, 1.0, duree * 0.8)
	_onde.tween_method(func(r): _g("couleur_rayon", r), 0.02, rayon_max, duree).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_onde.tween_method(func(w): _g("pal_plus", Vector4(a[4], apres[4], 0.0, w)), 0.0, 1.0, duree * 0.8)
	_onde.chain().tween_callback(func(): couleurs(apres))

# les coins repeints par les éclats
func peinture(i: int, c: Vector3, r: float) -> void: _g("peinture%d" % i, Vector4(c.x, c.y, c.z, r))
# les lieux qui arrivent délavés, et combien de leurs couleurs on leur a rendues : les éclats, et les coins peints à la main
const SANS_PALE := ["sepia", "dernier", "dernier_nuit", "dernier_crayon", "dernier_page"]
func a_repeindre(n: String) -> bool: return Oublis.ECLATS.has(n) and not SANS_PALE.has(n)
func part_couleurs(n: String) -> float:
	var tot: int = Oublis.ECLATS[n] + Oublis.COINS.get(n, []).size()
	return float(mini(nombre("eclats", n), Oublis.ECLATS[n]) + Oublis.coins_faits(n)) / tot
# la part de couleur qui manque loin des éclats trouvés. Rien au début (le monde est déjà au crayon) ; de plus en plus à mesure qu'on connaît les couleurs :
# un éclat se voit donc toujours, jusqu'au bout du jeu
const PALE := 0.5
func pale(n: String) -> float:
	if not fait("nuit") or not a_repeindre(n) or nombre("eclats", n) >= Oublis.ECLATS[n]: return 0.0
	return PALE * clampf((partie["pigments"].size() - 1) / 4.0, 0.0, 1.0)
func peindre(i: int, c: Vector3, r: float, duree := 2.6) -> void:
	create_tween().tween_method(func(x): peinture(i, c, x), 0.1, r, duree).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func sans_peinture() -> void:
	for i in 8: peinture(i, Vector3.ZERO, 0.0)
