class_name Menus
extends Node
# Tous les menus : l'écran titre, les trois parties, la pause, le carnet, les réglages, les commandes, et l'atelier (les outils du développeur).
# Une page est une fonction qui remplit le panneau ; « retour » revient à la page d'avant.

const ENCRE := Color("20182c")
static var ROUGE: Color:                                # (les petits titres : au crayon tant que le rouge manque)
	get: return Papeterie.rouge()
const LIEUX := [["jardin", "Le Jardin de l'Atelier"], ["bourg", "Bourg-Palette"], ["clocher", "Le clocher de la Lanterne"], ["galerie", "La Galerie"], ["vallee", "La Vallée du Miroir"], ["collines", "Les Collines"], ["mine", "La Mine de Cristal"],
	["fete", "La Fête Foraine"], ["coulisses", "Les Coulisses"], ["reve", "Le Rêve"], ["iles", "Les Îles du Ciel"], ["cuisine", "La Cuisine géante"], ["bibliotheque", "La Bibliothèque géante"], ["reflet", "Le Reflet"], ["puits", "Le Puits"], ["nuit", "La Nuit étoilée"], ["grandpays", "Le Grand Pays"], ["livre", "Le Livre animé"], ["sepia", "Sépia"], ["dernier", "Le dernier tableau : le Grand Essai"], ["dernier_nuit", "Le dernier tableau : la nuit"], ["dernier_crayon", "Le dernier tableau : au crayon"],
	["dernier_page", "Le dernier tableau : la première page"], ["maison_boulangerie", "Chez Mimosa"], ["maison_cave", "La cave de Mimosa"], ["maison_biblio", "Chez Safran"], ["maison_pecheur", "Chez Indigo"],
	["maison_tailleur", "Chez Lilas"], ["maison_enfants", "Chez les enfants"], ["maison_envers", "La maison à l'envers"], ["maison_ocre", "Chez Ocre"], ["maison_observatoire", "L'observatoire de Cobalt"],
	["maison_fleurs", "Chez Cerise"], ["maison_auberge", "L'auberge Complet"], ["maison_facteur", "Chez Basile"], ["maison_lanternes", "Chez Ambre"], ["maison_serre", "La serre de Pistache"], ["maison_musique", "Chez Prune"], ["maison_freres", "Chez Carmin et Vermeil"],
	["maison_timide", "La maison timide"], ["maison_cabane", "La cabane des enfants"], ["maison_theatre", "Le théâtre du bourg"], ["maison_moulin", "Le moulin"], ["maison_vent", "Dans la tour du vent"], ["maison_ferme", "La ferme"], ["maison_phare", "Le dedans des phares"], ["maison_atelier", "Chez Garance"]]
# les gestes : nom, touches (clavier, manette), ce que ça fait, la condition
const GESTES := [
	["Attaque au sol", "Maj en l'air", "LB ou LT en l'air", "Appuie sur les boutons, casse les caisses, fait vibrer l'eau de papier.", ""],
	["Grand saut", "Maj à l'arrêt, puis Espace", "LB à l'arrêt, puis A", "Accroupi, puis tout droit, très haut.", ""],
	["Saut mural", "Espace contre un mur", "A contre un mur", "De mur en mur, on monte.", ""],
	["Saut en longueur", "Maj en courant, puis Espace", "LB en courant, puis A", "Le grand saut par-dessus les trous.", "jaune"],
	["Le coup de pinceau", "clic gauche", "X", "Il repeint les maisons et les objets, casse les caisses, étourdit les ennemis.", "don:coup:un garnement tout noir, sur les toits du bourg, saute mieux que toi"],
	["Nager", "Espace : remonter   Maj : plonger", "A : remonter   LB : plonger", "L'eau peinte est de la vraie eau.", "bleu"],
	["Rebondir, grimper", "peindre en vert un bourgeon, un lierre", "peindre en vert un bourgeon, un lierre", "Ce qui est vert pousse.", "vert"],
	["Planer", "Espace tenu en l'air", "A tenu en l'air", "Plume t'emporte, surtout au-dessus d'un air chaud.", "rouge"],
	["Brûler le papier", "peindre en rouge un brasero, un mur de papier", "peindre en rouge un brasero, un mur de papier", "Le rouge est chaud.", "rouge"],
	["L'étincelle", "l'orange en main, clic droit", "l'orange en main, RT", "Elle vole, et allume de loin.", "orange"],
	["La loupe de Safran", "V, puis R pour viser", "clic du stick droit, puis RB", "Ce qui est caché brille. Vise longtemps ce qui n'est pas dessiné.", "don:loupe:Safran, le gardien, prête quelque chose"],
	["L'avion de papier", "clic gauche en l'air, et garder", "X en l'air, et garder", "Plume te porte très loin, en descendant doucement.", "don:avion:un pliage perdu quelque part dans le ciel"],
	["La carte de Sienne", "M", "croix, vers le bas", "Elle se dessine depuis les points de vue.", "don:carte:une cartographe la donne, au premier carrefour du nord"],
	["Séparer les couleurs", "en ramassant une goutte mélangée", "en ramassant une goutte mélangée", "Une goutte verte remplit aussi le jaune et le bleu.", "don:couteau:quelqu'un, dans un rêve, sait défaire les mélanges"],
	["Gratter le blanc", "clic gauche, devant une croûte de blanc", "X, devant une croûte de blanc", "Le couteau à palette enlève ce qui a été repeint en blanc. Dessous, rien n'est perdu.", "couteau_blanc:un livre d'enfant, à la Galerie, cache un nom sous le blanc"],
	["Changer de couche", "F, à Sépia (ou E en l'air)", "croix vers le haut, à Sépia (ou Y en l'air)", "Un coup de couteau, et le décor change : le blanc, la peinture, l'esquisse. Les sauts restent les mêmes.", "don:couches:une ville a été peinte trois fois au même endroit"],
	["Le grand souffle", "clic gauche, sous l'eau", "X, sous l'eau", "Ocre file comme une torpille. De quoi remonter un courant, ou ouvrir ce qui est bien fermé.", "don:souffle:quelqu'un de très grand, tout au fond d'un puits"],
	["Le compas", "en l'air, clic gauche près d'un anneau de cuivre", "en l'air, X près d'un anneau de cuivre", "On se balance. Le stick donne de l'élan, saut pour s'élancer, coup pour passer à l'anneau suivant.", "don:compas:deux fâchés, à la Fête, en ont gardé chacun une moitié"],
	["Les grandes ailes", "planer, sans rien faire de plus", "planer, sans rien faire de plus", "Plume attend le vent : on plane presque deux fois plus loin.", "don:ailes:quelqu'un de la même feuille que Plume, très haut dans la nuit"],
	["Fixer la peinture", "Maj, sur de la peinture fraîche, puis clic gauche", "LB, sur de la peinture fraîche, puis X", "Trois mètres autour de toi, elle ne sèche plus jamais, et les gommes ne l'emportent plus. Trois souffles ; un banc remplit le flacon.", "don:fixatif:un garnement tout noir garde un petit flacon dans sa poche, depuis toujours"],
	["L'eau claire", "tout au bout de la palette, clic droit", "tout au bout de la palette, RT", "Elle enlève ce que tu as peint par terre. Deux attaques au sol, et tout le lieu est propre.", "don:eau:quelqu'un te la donnera, quand tu n'en auras presque plus besoin"],
	["Changer de verre", "F (en l'air : E)", "croix vers le haut (en l'air : Y)", "La lanterne éclaire en rouge, en vert ou en bleu. Une chose colorée ne tient que dans la lumière de sa couleur.", "fait:lanterne:une vieille lanterne, à la toute fin du voyage"],
	["La couleur juste", "peindre une couleur sur le mélange des deux autres", "peindre une couleur sur le mélange des deux autres", "Jaune, bleu et rouge au même endroit : chaque chose retrouve sa vraie couleur.", "fait:couleur_juste:les trois couleurs, au même endroit"],
	["Coucher une chose à plat", "peindre en violet à son pied", "peindre en violet à son pied", "Elle tombe du côté qu'on peint. On passe à travers ; violet en main, on marche dessus. Du jaune la relève.", "violet"],
	["Devenir une ombre", "le violet en main, Maj (tenir)", "le violet en main, LB (tenir)", "Tu passes sous tout. Espace pour en jaillir ; garde Maj, et tu y retombes. Sans violet, plus d'ombre.", "violet"],
	["Marcher sur les ombres", "le violet en main", "le violet en main", "Celles des autres te portent.", "violet"],
]
const COMMANDES := [["Courir", "stick gauche", "ZQSD ou flèches"], ["Regarder", "stick droit", "souris"], ["Sauter", "A", "Espace"], ["Coup de pinceau (au sol, en courant, en l'air)", "X ou B", "clic gauche ou J"],
	["S'accroupir (en l'air : attaque au sol)", "LB ou LT", "Maj"], ["Peindre", "RT", "clic droit ou K"], ["Changer de couleur", "croix gauche / droite", "C ou X"], ["Largeur du trait, en peignant", "croix haut / bas", "molette"], ["Parler, regarder, entrer", "Y", "E"],
	["Remettre la caméra derrière", "RB (tenu : reculer)", "R (tenu : reculer)"], ["Voir par ses yeux", "clic du stick droit", "V"], ["Un conseil de Plume", "Y, sans personne devant", "E, sans personne devant"], ["Pause", "Start", "Échap"], ["Le carnet", "Select", "F1"], ["Atelier du développeur", "Start, puis Atelier", "F2"]]
# les moments de l'histoire : nom, lieu, ce qui est fait, les pigments, les éclats au moins
const SUITE := 32                      # (à partir de ce moment-là, l'onglet « la suite »)
const MOMENTS := [
	["Tout début : la veille", "jardin", [], [], 0],
	["La Nuit Blanche est passée", "jardin", ["accueil", "mission", "nuit", "plume"], [], 0],
	["Le bourg, sans aucune couleur", "bourg", ["bourg"], [], 0],
	["Au pied du clocher : le jaune, tout là-haut", "bourg", ["tache_vue", "tache_passee"], [], 0, [27.2, 3.4, -28.6]],
	["Tout en haut du clocher, la grosse tache dort", "clocher", [], [], 0, [1.6, 23.6, -6.6]],
	["Le jaune est revenu", "bourg", [], ["jaune"], 2],
	["Le petit phare : on a le verre, l'huile et la mèche", "bourg", ["lecon_vue", "lecon", "ardoise_lue", "piece_verre", "piece_huile", "piece_meche"], [], 3, [-51.8, 0.6, 5.6]],
	["La Galerie est ouverte", "galerie", ["lecon_vue", "lecon", "safran_vu", "galerie", "mimosa", "boutique"], [], 4],
	["La Vallée : on y arrive, les trois miroirs dorment", "vallee", [], [], 4],
	["La Vallée : les miroirs sont réveillés, Marine attend", "vallee", ["vallee_vue", "ombre_du_lac", "lampions_vallee", "tain_vallee", "rayon_vallee"], [], 5, [1.0, 1.4, 34.0]],
	["Un cadenas sur la porte du nord", "bourg", ["chapitre1"], ["bleu"], 8],
	["Fusain, le rival, attend au bourg", "bourg", ["cadenas"], [], 8],
	["Le coup de pinceau est appris", "bourg", ["fusain_vu", "fusain_parle", "fusain1", "don_coup"], [], 8],
	["Le Grand Pays", "grandpays", ["porte_nord"], [], 8],
	["Le Grand Pays : la première carte à peindre", "grandpays", ["grandpays"], [], 8, [57.0, 10.6, 116.0]],
	["Les Collines : le vert d'abord", "collines", ["grandpays", "collines"], [], 9],
	["Les Collines : les trois trésors du Roi sont trouvés", "collines", ["roi_vu", "terrier_0", "terrier_1", "terrier_2"], [], 10, [-128.0, 6.4, -38.0]],
	["Le vert est revenu", "grandpays", ["roi_leve", "roi"], ["vert"], 14],
	["La Mine", "mine", ["mine"], [], 14],
	["La Mine : la forge est froide, Fusain est assis devant", "mine", ["soufflet_mine_0", "soufflet_mine_1", "soufflet_mine_2"], [], 16, [1.4, 8.1, -82.0]],
	["Le rouge est revenu, le Blanc aussi", "bourg", ["duel_parle", "fusain2", "soufflets", "chapitre2", "blanc_bourg"], ["rouge"], 19],
	["La Fête Foraine", "fete", ["bourg_sauve", "fete"], [], 20],
	["La Fête : les trois stands sont ouverts", "fete", ["brasero_fete_0", "brasero_fete_1", "brasero_fete_2"], [], 20, [0.0, 0.3, 24.0]],
	["La Fête : la roue des couleurs est entière", "fete", ["quartier_0", "quartier_1", "quartier_2"], [], 21, [-4.0, 0.3, 24.0]],
	["La Fête : un pot de colle t'adore", "fete", [], [], 21, [-14.0, 0.4, 30.5]],
	["Chapitre 4 : les Coulisses", "coulisses", ["roue_rouge", "roue_jaune", "chapitre3", "coulisses"], ["orange"], 24],
	["Les Coulisses : Garance s'est enfuie, Fusain a tout vu", "coulisses", ["projecteur_coulisses_0", "projecteur_coulisses_1", "projecteur_coulisses_2", "ombre_vue"], [], 26, [0.6, 0.3, 37.4]],
	["Les Coulisses : les deux voiles sont descendus", "coulisses", ["poursuite_vue", "poursuite_parle", "fusain3"], [], 27, [0.0, 1.6, 4.0]],
	["Les Coulisses : une ombre énorme, le Faufil", "coulisses", [], [], 27, [-15.5, 0.4, -12.5]],
	["Le violet, et le Rêve", "reve", [], ["violet"], 28],
	["Le Rêve : un caméléon de carton", "reve", [], [], 29, [14.4, -2.4, 14.4]],
	["Le Grand Pays : les épreuves du plateau blanc", "grandpays", ["reve", "petite", "chapitre4", "don_couteau"], [], 34, [-10.5, 17.0, -36.0]],
	["Après le chapitre 4", "bourg", ["reve", "petite", "chapitre4", "don_couteau"], [], 34],
	["Le Reflet, au fond du lac de la Vallée", "reflet", [], [], 34],
	["Le vieux puits du bourg, et sa toile déchirée", "bourg", ["cadre_puits"], [], 34],
	["Le Puits, au fond du vieux puits", "puits", ["veut_ballon", "vermeil_ballon", "a_ballon", "a_coin", "vu_puits"], [], 34],
	["Chez Cobalt, à l'observatoire de la Vallée", "vallee", ["bouquet_dit", "bouquet_vu", "bouquet_carmin", "bouquet", "bouquet_doux"], [], 34, [0.0, 7.4, -53.6]],
	["Le compas : les anneaux de la Fête", "fete", ["cobalt_vu", "don_compas"], [], 34, [4.0, 0.3, 38.5]],
	["Le tableau de Cobalt est retourné", "maison_observatoire", ["tombee_mine", "pendue_mine", "tombee_fete", "pendue_fete", "tombee_grandpays", "pendue_grandpays", "nuit_ouverte"], [], 34],
	["Chapitre 5 : le dernier morceau de la Galerie", "galerie", [], [], 34],
	["Le Livre animé, première page", "livre", ["lutrin", "livre"], [], 34],
	["Le Livre animé, la ville sans nom", "livre", ["page_livre_1", "page_livre_2", "page_livre_3", "page_livre_4", "page_livre_5", "page_livre_6"], [], 38],
	["Le Livre animé : l'agrafeuse", "livre", [], [], 38, [70.5, 0.5, -131.0]],
	["Sépia, la ville aux trois couches", "sepia", ["couteau_blanc", "gratter", "sepia", "don_couches"], [], 41],
	["Sépia : le rouleau adhésif", "sepia", ["vu_bosse", "couche_1", "couche_2", "couche_3"], [], 42, [2.5, 1.8, 42.5], 2],
	["Sépia, le Grand Buvard sur la place haute", "sepia", ["vu_bosse", "couche_1", "couche_2", "couche_3", "tilleul"], [], 43, [0.0, 22.6, -75.4]],
	["Sépia, l'horloge est réglée : la tour", "sepia", ["vu_bosse", "couche_1", "couche_2", "couche_3", "tilleul", "tampon_vu", "tampon", "horloge"], [], 45],
	["Après le chapitre 5", "bourg", ["chapitre5"], [], 48],
	["Fusain cache quelque chose dans son dos", "bourg", ["fusain_ami"], [], 48, [10.5, 0.4, -2.6]],
	["Chapitre 6 : le tableau a retrouvé son coin", "bourg", ["dernier_vu"], [], 48],
	["La lanterne et les trois phares", "fete", ["lanterne_vide", "lanterne"], [], 48],
	["Les trois rayons, au Jardin", "jardin", ["verre_rouge", "verre_vert", "verre_bleu", "phare_rouge", "phare_vert", "phare_bleu"], [], 50],
	["Dans le dernier tableau", "dernier", ["toile_ouverte"], [], 50],
	["Dans le dernier tableau : la nuit", "dernier_nuit", ["dernier"], [], 52],
	["Dans le dernier tableau : au crayon", "dernier_crayon", ["dernier_nuit"], [], 54],
	["La toute fin du jeu (attention !)", "dernier_page", ["dernier_crayon"], [], 56],
	["Après la fin", "bourg", ["dernier_page", "place_vue", "garance_vue", "tache", "toile_finie", "chapitre6"], [], 60],
]

var ui
var monde
var _pile := []                     # les pages ouvertes : [fonction, bouton choisi]
var _onglet := 0
var _onglets := 0
var _page: Callable
var _choix := 0
var _boutons: Array[Button] = []
var _desc: Label
var _racine: Control                # la boîte où l'on pose les boutons
# une page a toujours la même taille, quoi qu'on y lise : le titre en haut, le contenu au milieu, l'explication et « Retour » en bas
const PETITE := Vector2(860, 644)
const GRANDE := Vector2(1190, 690)
var _format := PETITE
var _tete: VBoxContainer
var _corps: VBoxContainer
var _pied: VBoxContainer
var _titre: Control
var _angle := 0.0
var _bas := false                   # (le clic qui ferme ne doit pas compter deux fois)

func ouvert() -> bool: return ui.menu.visible

# ------------------------------------------------------------------ les pages
func ouvre(f: Callable, choix := 0) -> void:
	if ouvert() and _page.is_valid(): _pile.append([_page, _choix, _onglet])
	_onglet = 0
	_va(f, choix)

func _va(f: Callable, choix := 0) -> void:
	_page = f
	_choix = choix
	ui.menu.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _titre: _titre.visible = false
	refait()

func refait() -> void:                                 # la même page, à jour
	ui.menu.add_theme_stylebox_override("panel", Papeterie.Page.new())
	ui.nuit.color = Color(0.13, 0.07, 0.24, 0.58) if Papeterie.vraie("violet") else Color(0.14, 0.13, 0.15, 0.46)
	if is_instance_valid(cabine) and cabine.get_parent(): cabine.get_parent().remove_child(cabine)      # (Ocre reste sur son estrade d'une page à l'autre)
	for c in ui.menu_boutons.get_children():
		ui.menu_boutons.remove_child(c)
		c.queue_free()
	_boutons = []
	_onglets = 0
	_visibles = []
	_format = PETITE
	_tete = _boite(6); _corps = _boite(8); _pied = _boite(6)
	_corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corps.alignment = BoxContainer.ALIGNMENT_CENTER
	_racine = _corps
	_desc = null
	_page.call()
	_range_cabine()
	if not _boutons.is_empty(): _boutons[clampi(_choix, 0, _boutons.size() - 1)].grab_focus()
	if _format == GRANDE: _corps.alignment = BoxContainer.ALIGNMENT_BEGIN      # (d'un onglet à l'autre, tout commence à la même hauteur)
	ui.menu.custom_minimum_size = _format
	_recale(8)
	for i in 2:
		await get_tree().process_frame
		ui.menu.reset_size()
# Les textes qui passent à la ligne ne connaissent leur hauteur qu'une fois leur largeur donnée : on laisse les cases se ranger plusieurs fois,
# dans la même image. (Sinon : une image de papier vide à chaque page.)
func _recale(n: int) -> void:
	ui.menu.reset_size()
	if n > 0: _recale.call_deferred(n - 1)

func _boite(ecart: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", ecart)
	ui.menu_boutons.add_child(v)
	return v

# un texte qui doit tenir dans sa case : on écrit plus petit, la case ne bouge pas
static func tient(c: Control, large: float, taille: int, mini_ := 12) -> void:
	var f: Font = c.get_theme_font("font")
	while taille > mini_ and f.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x > large: taille -= 1
	c.add_theme_font_size_override("font_size", taille)
	c.clip_text = true

func retour() -> void:
	Jeu.son("menu", 0.8)
	if _pile.is_empty(): ferme(); return
	var p: Array = _pile.pop_back()
	_onglet = p[2]
	_va(p[0], p[1])

func _range_cabine() -> void:                          # plus personne ne la montre : on la démonte
	if is_instance_valid(cabine) and cabine.get_parent() == null: cabine.queue_free(); cabine = null

func ferme() -> void:
	if is_instance_valid(cabine) and cabine.get_parent(): cabine.get_parent().remove_child(cabine)
	_range_cabine()
	_pile = []
	_page = Callable()
	ui.menu.visible = false
	Jeu.sauver()
	if ui._titre_ouvert:                               # retour à l'écran titre
		get_tree().paused = false
		_ecran()
		return
	get_tree().paused = false
	if not Jeu.manette: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	monde.heros.controle = false                       # (le bouton qui ferme ne doit pas faire sauter)
	await get_tree().create_timer(0.12).timeout
	if not monde.occupe and not ui._titre_ouvert and not monde.histoire.scene: monde.heros.controle = true

func entree(e: InputEvent) -> bool:                    # vrai : on s'en est servi
	if not ouvert(): return false
	if e.is_action_pressed("pause") and _pile.is_empty() and not ui._titre_ouvert: Jeu.son("menu", 0.8); ferme(); return true
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"): retour(); return true
	if _onglets > 1:
		var s := 0
		if e is InputEventJoypadButton and e.pressed: s = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(e.button_index, 0)
		if e is InputEventKey and e.pressed: s = {KEY_PAGEUP: -1, KEY_PAGEDOWN: 1, KEY_Q: -1, KEY_E: 1}.get(e.physical_keycode, 0)
		if s != 0: _onglet = _visibles[posmod(_visibles.find(_onglet) + s, _visibles.size())]; _choix = 0; Jeu.son("menu"); refait(); return true
	return false

# ------------------------------------------------------------------ les briques
func titre(s: String, sous := "") -> void:
	var t: Label = ui._etiquette(_tete, 31, ENCRE, 0)
	t.text = s
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Papeterie.titre(t)
	if sous == "": return
	var l := texte(sous, 22, ENCRE, _tete)                # deux lignes, toujours : la page ne bouge pas quand l'objectif change
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_format.x - 130, 58)
	l.add_theme_constant_override("line_spacing", -4)

func texte(s: String, taille := 21, c := ENCRE, ou: Node = null, droite := false) -> Label:
	var l: Label = ui._etiquette(ou if ou else _racine, taille, c, 0)
	l.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
	l.text = s
	if ou == null: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if droite: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

func bouton(s: String, f: Callable, desc := "", large := 520.0, taille := 23) -> Button:
	var b: Button = ui._bouton(s, f, _racine)
	b.custom_minimum_size = Vector2(large, 44 if taille > 20 else 34 if taille > 16 else 28)
	tient(b, large - 40.0, taille)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var i := _boutons.size()
	b.focus_entered.connect(func(): _choix = i; if _desc and is_instance_valid(_desc): _desc.text = desc)
	_boutons.append(b)
	return b

func reglage(nom: String, valeur: String, change: Callable, desc := "") -> void:      # gauche et droite changent la valeur, le bouton passe à la suivante
	var f := func(s: int): change.call(s); Jeu.son("menu"); refait()
	var b := bouton("", func(): f.call(1), desc, 720, 22)    # le nom à gauche ; à droite, la valeur, toujours à la même place
	b.set_meta("nom", nom); b.set_meta("valeur", valeur)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 26; h.offset_right = -20
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	for q in [[nom, 0, 22], ["‹", 24, 26], [valeur, 210, 22], ["›", 24, 26]]:
		var l: Label = ui._etiquette(h, q[2], ENCRE, 0)
		l.text = q[0]
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if q[1] == 0: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = q[1]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if q[1] > 100: tient(l, q[1], q[2])
	b.gui_input.connect(func(e: InputEvent):
		for q in [["ui_left", -1], ["ui_right", 1]]:
			if e.is_action_pressed(q[0]): b.accept_event(); f.call(q[1]); return)

func description() -> void:                            # deux lignes, en bas, qui expliquent le bouton choisi
	_desc = texte("", 20, Color("5a4a48"), _pied)
	_pied.move_child(_desc, 0)
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(_format.x - 150, 50 if _format != GRANDE else 34)
	_desc.add_theme_constant_override("line_spacing", -4)

func bas(s := "Retour", f := Callable()) -> Button:    # le dernier bouton, toujours au même endroit
	_racine = _pied
	var b := bouton(s, f if f.is_valid() else retour, "", 300, 21)
	_racine = _corps
	return b

var _visibles := []                                    # les onglets qu'on voit (le carnet gagne ses pages une à une)
func onglets(noms: Array, visibles := []) -> void:
	_onglets = noms.size()
	_visibles = visibles if not visibles.is_empty() else range(noms.size())
	var l := HBoxContainer.new()
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	l.add_theme_constant_override("separation", 5)
	_tete.add_child(l)
	texte("LB  ‹ " if Jeu.manette else "Page haut  ‹ ", 17, Papeterie.pale(), l).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in _visibles:
		var b: Button = ui._bouton(noms[i], func(): _onglet = i; _choix = 0; refait(), l)
		b.custom_minimum_size = Vector2(130 if _visibles.size() < 7 else 112, 36)
		tient(b, b.custom_minimum_size.x - 30.0, 19)
		b.focus_mode = Control.FOCUS_NONE
		Papeterie.onglet(b, i == _onglet, i)
	texte(" ›  RB" if Jeu.manette else " ›  Page bas", 17, Papeterie.pale(), l).size_flags_vertical = Control.SIZE_SHRINK_CENTER

func grille(colonnes: int, h := 12, v := 6) -> GridContainer:
	var g := GridContainer.new()
	g.columns = colonnes
	g.add_theme_constant_override("h_separation", h)
	g.add_theme_constant_override("v_separation", v)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_corps.add_child(g)
	return g

func confirme(question: String, oui: String, f: Callable, note := "") -> void:
	ouvre(func():
		_format = Vector2(720, 330)
		titre(question, note)
		bouton("Non, on ne touche à rien", retour, "", 460)
		bouton(oui, f, "", 460))

# ------------------------------------------------------------------ l'écran titre
func ouvre_titre() -> void:
	ui._titre_ouvert = true
	monde.heros.controle = false
	monde.heros.visible = false
	monde.plume.visible = false
	ui.tableau.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ecran()

func _ecran() -> void:
	if _titre: _titre.queue_free()
	_boutons = []
	_titre = Control.new()
	_titre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_titre)
	ui.move_child(_titre, ui.menu.get_index())
	var ombre := TextureRect.new()                       # un voile d'encre à gauche, pour lire
	var d := GradientTexture2D.new()
	d.gradient = Gradient.new()
	d.gradient.set_color(0, Color(0.10, 0.07, 0.16, 0.72)); d.gradient.set_color(1, Color(0.10, 0.07, 0.16, 0.0))
	ombre.texture = d
	ombre.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	ombre.offset_right = 760
	ombre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titre.add_child(ombre)
	# le titre : le mot « Couleurs » n'a que les couleurs déjà retrouvées
	var l0: Label = ui._etiquette(_titre, 44, Color("fff3df"), 14)
	l0.text = "Le Monde sans"
	l0.position = Vector2(76, 38)
	var x := 70.0
	var k := [0, 1, 2, 3, 4, 0, 1, 3]
	var neuf: bool = not Jeu.fait("nuit")
	for i in 8:
		var l: Label = ui._etiquette(_titre, 104, Color("cfc8ba"), 24)
		l.text = "Couleurs"[i]
		if neuf or Jeu.partie["pigments"].has(Jeu.PIGMENTS[k[i]]): l.add_theme_color_override("font_color", Histoire.TEINTES[Jeu.PIGMENTS[k[i]]].lightened(0.12))
		l.position = Vector2(x, 86 + 9.0 * sin(i * 1.9))
		l.rotation = 0.05 * sin(i * 2.7)
		x += l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 104).x + 1.0
	var v := VBoxContainer.new()
	v.position = Vector2(84, 268)
	v.add_theme_constant_override("separation", 9)
	_titre.add_child(v)
	_racine = v
	var p: Dictionary = Jeu.partie
	if Jeu.fait("accueil"):
		var b := bouton("Continuer", continuer, "", 400, 26)
		b.tooltip_text = resume(p)
		texte(resume(p), 21, Color("fff3df"), v)
	bouton("Nouvelle partie", _nouvelle, "", 400, 26)
	if range(1, 4).any(func(i): return not Jeu.fiche(i).is_empty()): bouton("Mes parties", func(): ouvre(_parties), "", 400, 26)
	bouton("Réglages", func(): ouvre(_reglages), "", 400, 26)
	bouton("Commandes", func(): ouvre(_commandes), "", 400, 26)
	if Jeu.reglages["atelier"]: bouton("L'atelier", func(): ouvre(_atelier), "", 400, 26)
	bouton("Quitter", func(): Jeu.sauver(); Jeu.ecrit_tout(); get_tree().quit(), "", 400, 26)
	if Jeu.rangees:                                        # une seule fois : une partie d'avant la refonte ne peut plus continuer
		Jeu.rangees = false
		texte("Les règles ont beaucoup changé : ton ancienne partie\nest rangée à côté, et l'aventure recommence.", 21, Color("ffd9a0"), v)
	_boutons[0].grab_focus()

func _process(dt: float) -> void:                      # derrière le titre, la caméra tourne doucement autour du lieu
	_guette(dt)
	if not ui._titre_ouvert or Jeu.essais and not Jeu.fait("vue_titre"): return
	_angle += 0.05 * dt
	var i: Dictionary = monde.infos
	var large: bool = monde.nom in ["bourg", "jardin"]
	var c := Vector3(0, 4.0, 0) if large else Vector3(i["arrivee"][0], i["arrivee"][1] + 2.0, i["arrivee"][2])
	var r: float = {"bourg": 34.0, "jardin": 26.0}.get(monde.nom, 9.0)
	var o := c + Vector3(sin(_angle) * r, 13.0 if large else 3.0, cos(_angle) * r)
	var t: Dictionary = monde.heros.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, o, 1))
	if not t.is_empty() and not large: o = c.lerp(t.position, 0.9)
	monde.cam.fixe = Transform3D(Basis.looking_at(c - o).rotated(Vector3.UP, 0.22), o)

func resume(p: Dictionary) -> String:
	var n := 0
	for q in p["eclats"]: n += p["eclats"][q].size()
	var t := int(p.get("temps", 0.0)) / 60
	var lieu: String = p["lieu"]
	for q in LIEUX: if q[0] == lieu: lieu = q[1]
	return "%s   -   %d éclat%s   -   %s" % [lieu, n, "s" if n > 1 else "", "%d h %02d" % [t / 60, t % 60] if t >= 60 else "%d min" % t]

func continuer() -> void:
	ui.menu.visible = false
	_pile = []
	_page = Callable()
	get_tree().paused = false
	ui._titre_ouvert = false
	if _titre: _titre.queue_free(); _titre = null
	ui.tableau.visible = true
	monde.heros.visible = true
	monde.cam.fixe = null
	Jeu.son("miroir")
	if not Jeu.manette: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	monde.plume.visible = Jeu.fait("plume")
	await get_tree().create_timer(0.15).timeout
	if Jeu.essais: monde.heros.controle = true; return
	if Jeu.fait("nuit") and not Jeu.fait("plume"):          # (partie quittée en pleine scène)
		Jeu.faire("plume")
		monde.plume.visible = true
	if not Jeu.fait("accueil"): await monde.histoire.ouverture()
	elif monde.histoire.a_une_arrivee(monde.region): await monde.histoire.arrivee(monde.region)      # une scène attendait encore ici
	monde.heros.controle = true

func _charge(i: int) -> void:                          # changer de partie
	Jeu.ouvrir(i)
	monde.charger(Jeu.partie["lieu"])
	Jeu.couleurs()
	monde.heros.remplir()
	monde.heros.modele.habille()
	continuer()

func _nouvelle() -> void:
	for i in [1, 2, 3]:
		if Jeu.fiche(i).is_empty(): _choisit(i); return
	ouvre(func():
		titre("Les trois parties sont prises", "Laquelle recommencer à zéro ?")
		for i in [1, 2, 3]: bouton("Partie %d   -   %s" % [i, resume(Jeu.fiche(i))], func(): confirme("Effacer la partie %d ?" % i, "Oui, tout recommencer", func(): _choisit(i)), "", 740, 21)
		bas("Aucune : retour")
		_choix = 3)

func _choisit(i: int) -> void:                         # la difficulté d'une nouvelle partie
	ouvre(func():
		_format = Vector2(1000, 560)
		titre("Comment veux-tu jouer ?", "Tu pourras changer quand tu veux, dans les réglages.")
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 22)
		_corps.add_child(h)
		for k in 3: _carte_niveau(h, k, func(): Jeu.ecrit_tout(); Jeu.partie_n = i; Jeu.effacer(); Jeu.partie["niveau"] = k; _charge(i))
		bas()
		_choix = 1, 1)

const DESSINS_NIVEAU := ["i_p_crayon", "i_p_", "i_p_plume"]
func _carte_niveau(ou: Control, k: int, f: Callable) -> void:      # trois cartes de la même taille, tout est écrit dessus
	var b := Button.new()
	var i := _boutons.size()
	b.custom_minimum_size = Vector2(280, 292)
	Papeterie.carte(b)
	b.pressed.connect(func(): Jeu.son("menu"); f.call())
	b.focus_entered.connect(func(): _choix = i)
	b.set_meta("nom", Jeu.NIVEAUX[k][0])
	ou.add_child(b)
	_boutons.append(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var p := TextureRect.new()
	p.texture = Papeterie.im(DESSINS_NIVEAU[k])
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size.y = 104
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(p)
	for q in [[Jeu.NIVEAUX[k][0], 27, ROUGE], [Jeu.NIVEAUX[k][1], 19, ENCRE]]:
		var l := texte(q[0], q[1], q[2], v)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_constant_override("line_spacing", -3)
func _parties() -> void:
	titre("Mes parties")
	for i in [1, 2, 3]:
		var f: Dictionary = Jeu.fiche(i)
		if f.is_empty(): bouton("Partie %d   -   vide" % i, func(): _choisit(i), "Commencer une partie ici", 740, 21)
		else: bouton("Partie %d   -   %s" % [i, resume(f)], func(): _charge(i), "Reprendre cette partie", 740, 21)
	for i in [1, 2, 3]:
		if not Jeu.fiche(i).is_empty(): bouton("Effacer la partie %d" % i, func(): confirme("Effacer la partie %d ?" % i, "Oui, l'effacer pour toujours", func():
			Jeu.supprimer(i)
			if Jeu.partie_n == i: monde.charger("jardin"); Jeu.couleurs()
			retour()), "Elle ne pourra pas revenir", 420, 18)
	bas()
	description()

# ------------------------------------------------------------------ la pause
func pause() -> void:
	_pile = []
	_onglet = 0
	_va(_pause)

func affaires() -> void:                               # le miroir, chez Ocre
	Jeu.faire("vu_affaires")
	_pile = []
	_onglet = 7
	_va(_carnet)

func _pause() -> void:
	titre("Pause  -  %s" % monde.titre(), monde.histoire.objectif())
	bouton("Reprendre", ferme)
	bouton("Le carnet", func(): ouvre(_carnet), "Ce que tu as trouvé, ce que tu as appris, et ceux que tu as rencontrés")
	bouton("Réglages", func(): ouvre(_reglages), "La caméra, l'image, le son")
	bouton("Commandes", func(): ouvre(_commandes), "Toutes les touches")
	var ici: bool = monde.nom in ["jardin", "bourg"]
	var retour_: String = monde.nom if ici else monde.infos.get("retour", "bourg")
	bouton("Recommencer ce lieu" if ici else ("Retourner au bourg" if retour_ == "bourg" else "Retourner à la Galerie"), func(): ferme(); monde.aller(retour_), "Rien de ce que tu as trouvé ne se perd")
	if Jeu.reglages["atelier"]: bouton("L'atelier", func(): ouvre(_atelier), "Se déplacer partout, tout débloquer, voir les collisions")
	bouton("Écran titre", au_titre, "La partie est enregistrée")
	bouton("Quitter le jeu", func(): Jeu.sauver(); Jeu.ecrit_tout(); get_tree().quit(), "La partie est enregistrée")
	description()

func au_titre() -> void:
	Jeu.sauver()
	_pile = []
	_page = Callable()
	ui.menu.visible = false
	get_tree().paused = false
	ouvre_titre()

# ------------------------------------------------------------------ le carnet
func _carnet() -> void:
	_format = GRANDE
	titre("Le carnet d'Ocre")
	var ici := pages_ouvertes()
	if not ici.has(_onglet): _onglet = ici[0]
	onglets(PAGES, ici)
	var lues: Array = Jeu.partie.get("pages_lues", [])
	for i in ici.size():                                  # un point rouge : une page toute neuve
		if ici[i] == _onglet and not lues.has(_onglet): lues.append(_onglet)
		if lues.has(ici[i]) or ici[i] in [1, 3]: continue
		var p := texte("•", 30, Color("e2492f"), _tete.get_child(1).get_child(i + 1))
		p.position = Vector2(4, -12)
	Jeu.partie["pages_lues"] = lues
	match _onglet:
		0: _c_eclats()
		1: _c_histoires()
		2: _c_croquis()
		3: _c_gestes()
		4: _c_promesses()
		5: _c_carte()
		6: _c_perles()
		7: etal(false)
	bas()

# les pages du carnet : elles viennent quand on en a besoin pour la première fois
const PAGES := ["Éclats", "Histoires", "Croquis", "Gestes", "Promesses", "Carte", "Perles", "Affaires"]
const PAGE_DIT := {0: "les éclats de couleur", 2: "les croquis perdus de Garance", 4: "ce que tu as promis", 5: "la carte de Sienne", 6: "les perles", 7: "tes affaires"}
func pages_ouvertes() -> Array:
	var p: Dictionary = Jeu.partie
	var l := [0, 1] if Jeu.total_eclats() > 0 else [1]
	if ObjetsB.croquis_trouves() > 0: l.append(2)
	l.append(3)
	if not _promesses().is_empty(): l.append(4)
	if Jeu.geste("carte"): l.append(5)
	if Jeu.fait("vu_perle") or int(p["bocal"]) > 0: l.append(6)
	if Jeu.fait("vu_affaires") or not p["achats"].is_empty(): l.append(7)
	return l
var _guet := 0.0
func _guette(dt: float) -> void:                       # « une page de plus dans ton carnet »
	_guet -= dt
	if _guet > 0.0: return
	_guet = 1.0
	if Jeu.vite or ui._titre_ouvert or ouvert() or monde.occupe or monde.histoire.scene or not monde.heros.controle: return
	var su: Array = Jeu.partie.get("pages", [])
	for i in pages_ouvertes():
		if su.has(i): continue
		su.append(i)
		Jeu.partie["pages"] = su
		if PAGE_DIT.has(i): Jeu.message.emit("Une page de plus dans ton carnet : %s" % PAGE_DIT[i], 3.2); return

static var _noms := {}
static func eclats_de(n: String) -> Array:             # [[numéro, nom]] : lus une fois dans le fichier du lieu
	if not _noms.has(n):
		var d := {}
		for o in JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % Regions.pays(n)))["objets"]: if o["genre"] == "eclat" and Regions.de(o, n): d[int(o["id"])] = o.get("nom", "?")
		var l := d.keys()
		l.sort()
		_noms[n] = l.map(func(i): return [i, d[i]])
	return _noms[n]

func _reste_coins(n: String) -> int: return Oublis.COINS.get(n, []).size() - Oublis.coins_faits(n)
func _c_eclats() -> void:                             # à gauche les lieux, à droite ce qu'on a trouvé dans celui qu'on regarde
	texte("%d éclats sur %d" % [Jeu.total_eclats(), Histoire.TOTAL], 24, ROUGE)
	var sous := texte(GrandPortrait.dit_carnet() + ("   " + Chantiers.dit_carnet() if Jeu.fait("vu_chantier") else "") if Jeu.fait("galerie") else "", 17, Color("5a4a48"))
	sous.custom_minimum_size.y = 22
	var d := _volets(2, 470, 386)
	var nom := _dans(d, 27, ROUGE)
	var combien := _dans(d, 19, ENCRE)
	var ba := Papeterie.Barre.new()                    # la part de ses couleurs que ce lieu a retrouvée
	ba.custom_minimum_size = Vector2(330, 15)
	ba.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d.add_child(ba)
	var part := _dans(d, 17, Color("5a4a48"))
	part.custom_minimum_size.y = 26
	var g := grille(1, 0, 1)
	g.reparent(d)
	for q in LIEUX:
		if q[0] in ["clocher", "galerie", "dernier_page"] or q[0].begins_with("maison"): continue
		var vu: bool = Jeu.fait("ici_" + q[0]) or Jeu.nombre("eclats", q[0]) > 0
		var l := eclats_de(q[0])
		var n: int = Jeu.nombre("eclats", q[0])
		var b := _ligne(q[1] if vu else "? ? ?", "%d / %d" % [n, l.size()] if vu else "", 286, vu, vu and n >= l.size())
		if q[0] == monde.region and _choix == 0: _choix = _boutons.size() - 1
		b.focus_entered.connect(func():
			nom.text = q[1] if vu else "Un lieu inconnu"
			combien.text = "%d éclat%s sur %d" % [n, "s" if n > 1 else "", l.size()] if vu else "Tu n'y es pas encore allé."
			var a_peindre: bool = vu and Jeu.a_repeindre(q[0])
			ba.modulate.a = 1.0 if a_peindre else 0.0
			ba.part = Jeu.part_couleurs(q[0]) if a_peindre else 0.0; ba.avant = ba.part; ba.queue_redraw()
			var reste := _reste_coins(q[0])
			part.text = "" if not a_peindre else ("Toutes ses couleurs !" if ba.part >= 1.0 else "%d %% de ses couleurs%s" % [roundi(ba.part * 100.0 - 0.49), "   (il reste %s à peindre)" % ("un coin" if reste == 1 else "%d coins" % reste) if Jeu.a_couleur("violet") and n >= l.size() else ""])
			for x in g.get_children(): g.remove_child(x); x.queue_free()
			for e in (l if vu else []):
				var a: bool = Jeu.a("eclats", q[0], e[0])
				texte(e[1] if a else "? ? ?", 19, ENCRE if a else Color("a89c92"), g).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER)

# une page en deux volets : la grille des noms à gauche, un volet qui ne change jamais de taille à droite
func _volets(colonnes: int, large: float, haut: float) -> VBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_corps.add_child(h)
	var g := GridContainer.new()
	g.columns = colonnes
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 5)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(g)
	var d := VBoxContainer.new()
	d.custom_minimum_size = Vector2(large, haut)
	d.add_theme_constant_override("separation", 4)
	h.add_child(d)
	_gauche = g
	return d
var _gauche: GridContainer
func _dans(d: Control, taille: int, c: Color) -> Label:  # un texte du volet de droite : centré, il passe à la ligne
	var l := texte("", taille, c, d)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = d.custom_minimum_size.x
	l.add_theme_constant_override("line_spacing", -2)
	return l
func _ligne(s: String, compte: String, large: float, vu: bool, fini := false) -> Button:      # un nom à gauche, un nombre à droite
	_racine = _gauche
	var b := bouton(s, func(): pass, "", large, 17)
	_racine = _corps
	b.custom_minimum_size.y = 33
	if compte != "":
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tient(b, large - 92.0, 17)
		var l := texte(compte, 17, Papeterie.vert() if fini else ROUGE, b, true)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -14
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not vu: b.modulate = Color(1, 1, 1, 0.5)
	return b

static var _infos := {}
static func infos_de(n: String) -> Dictionary:
	if not _infos.has(n): _infos[n] = {"objets": JSON.parse_string(FileAccess.get_file_as_string("res://assets/niveaux/%s.json" % Regions.pays(n)))["objets"].filter(func(o): return o["genre"] == "perle")}
	return _infos[n]
func _c_perles() -> void:                             # ce qui reste à trouver, lieu par lieu, pour les couleurs qu'on connaît
	texte("Tu as %d perles dans ta bourse. Elles servent à Mimosa, au marché." % int(Jeu.partie["bocal"]), 22, ROUGE)
	var g := grille(2, 26, 6)
	var maisons := {}
	for q in LIEUX:
		if infos_de(q[0])["objets"].is_empty(): continue
		var l: Array = Jeu.ROUE.map(func(k): return [k, monde.perles_de(infos_de(q[0]), q[0], k)]).filter(func(x): return x[1][1] > 0)
		if q[0].begins_with("maison"):
			for x in l: maisons[x[0]] = [maisons.get(x[0], [0, 0])[0] + x[1][0], maisons.get(x[0], [0, 0])[1] + x[1][1]]
			continue
		if Jeu.fait("ici_" + q[0]): _ligne_perles(g, q[1], l, true, q[0])
	if Jeu.fait("ici_bourg"): _ligne_perles(g, "Dans les maisons du bourg", maisons.keys().map(func(k): return [k, maisons[k]]), Jeu.fait("ici_bourg"))
	var coins := Oublis.coins_en_tout()
	texte("Au bout de la ligne : les coins oubliés, à colorier avec la couleur juste. %d sur %d dans le monde.%s" % (coins + [("  Gouttes sèches ouvertes : %d sur %d." % Oublis.seches_en_tout() if Jeu.fait("don_couteau") else "") + ("  Grosses huîtres : %d sur %d." % [Oublis.huitres(), Oublis.HUITRES.size()] if Jeu.fait("don_souffle") else "")]) if Jeu.a_couleur("violet") else "Une perle grise : il te manque encore sa couleur. Et il y en a d'autres, là où tu n'es pas encore allé.", 18, Color("5a4a48"), _corps).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func _ligne_perles(g: Control, nom: String, l: Array, vu: bool, cle := "") -> void:
	var b := HBoxContainer.new()
	b.custom_minimum_size = Vector2(500, 32)
	b.add_theme_constant_override("separation", 4)      # (six couleurs et les coins oubliés doivent tenir sur la ligne)
	g.add_child(b)
	texte(nom, 19, ENCRE if vu else Color("a89c92"), b).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not vu: return
	for x in l:
		var a: bool = Jeu.a_couleur(x[0])
		var p := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Objets.Goutte.TEINTES[x[0]] if a else Color("c9c0b2")
		s.border_color = ENCRE
		s.set_border_width_all(3)
		s.set_corner_radius_all(12)
		p.add_theme_stylebox_override("panel", s)
		p.custom_minimum_size = Vector2(21, 21)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_child(p)
		texte("%d/%d" % x[1] if a else "?", 19, Papeterie.vert() if a and x[1][0] == x[1][1] else ENCRE, b).custom_minimum_size.x = 35
	for x in [["tache2", Oublis.coins_faits(cle), Oublis.COINS.get(cle, []).size()]]:      # les coins oubliés (après le violet)
		if x[2] == 0 or not Jeu.a_couleur("violet"): continue
		var t := TextureRect.new()
		t.texture = Papeterie.im(x[0] if x[1] == x[2] else x[0] + "_crayon")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(27, 27)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.modulate = Color("6cb554") if x[1] == x[2] else ENCRE
		b.add_child(t)
		texte("%d/%d" % [x[1], x[2]], 19, Papeterie.vert() if x[1] == x[2] else ENCRE, b).custom_minimum_size.x = 38

# ------------------------------------------------------------------ l'étal de Mimosa, et les affaires d'Ocre : des cartes dessinées, et lui qui essaie
var cabine: Cabine
var _fiche := []                                       # le nom, ce que ça fait, le prix
var _content := false                                  # il vient d'acheter quelque chose
func _objet_etal(k: String) -> Array:                  # [k, nom, prix, combien, ce que ça fait], avec les mots de la collection pour les pinceaux
	var x: Array = ["pinceau:", "", 0, 0, ""]
	for q in ui.ETAL: if q[0] == k: x = q.duplicate()
	if k.begins_with("pinceau:"):
		var p: Dictionary = Pinceaux.TOUS[k.get_slice(":", 1)]
		x[1] = p["nom"]; x[4] = p["quoi"]
	return x
const INDICES := {"chapeau:papier": "Il faudra le plier soi-même. Huit plis.", "chapeau:chat": "Il y a une petite tache, dans un arbre du bourg...", "chapeau:copeau": "Un taille-crayon qui a honte, au Grand Pays...",
	"chapeau:casquette": "Un pêcheur qui tiendrait enfin son poisson...", "blouse:arc": "Cinq lieux à repeindre tout entiers."}
func etal(boutique: bool) -> void:
	var porte: Dictionary = Jeu.partie["porte"]
	if boutique:
		_format = GRANDE
		titre("Chez Mimosa")
		onglets(ui.RAYONS.map(func(q): return q[0]))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 26)
	_corps.add_child(h)
	# à gauche : Ocre, et la fiche de ce qu'on regarde
	var g := VBoxContainer.new()
	g.custom_minimum_size.x = 268
	g.add_theme_constant_override("separation", 2)
	h.add_child(g)
	if not is_instance_valid(cabine): cabine = Cabine.new(monde, Vector2i(268, 292))
	g.add_child(cabine)
	_fiche = [texte("", 23, ROUGE, g), texte("", 18, ENCRE, g), texte("", 18, Papeterie.pale(), g)]
	for q in _fiche:
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.custom_minimum_size.x = 268
	_fiche[1].custom_minimum_size.y = 46
	_fiche[2].custom_minimum_size.y = 46
	# à droite : la bourse et les cartes
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 8)
	h.add_child(d)
	var b := HBoxContainer.new()
	b.alignment = BoxContainer.ALIGNMENT_END
	b.add_theme_constant_override("separation", 7)
	d.add_child(b)
	var l := texte("Elle ne prend que les perles." if boutique else "Ce que tu as, et ce que tu portes.", 18, Papeterie.pale(), b)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if boutique:
		_perle(b, 30)
		texte(str(int(Jeu.partie["bocal"])), 27, ENCRE, b)
	var cles: Array = ui.RAYONS[_onglet][1] if boutique else ui.RAYONS[1][1] + ui.RAYONS[2][1].filter(func(k): return Jeu.partie["achats"].has(k))
	var c := GridContainer.new()
	c.columns = (5 if cles.size() > 8 else 4) if boutique else 6      # (deux rangées au plus : une troisième sortirait de l'écran)
	c.add_theme_constant_override("h_separation", 12)
	c.add_theme_constant_override("v_separation", 12)
	d.add_child(c)
	if boutique: d.custom_minimum_size = Vector2(4 * 150 + 36, 2 * 186 + 60)
	for k in cles: _carte_etal(c, k, boutique, porte)
	if boutique: bas("Au revoir, Mimosa !", ui.fermer_menu).focus_entered.connect(func(): _montre_etal("", boutique))

func _perle(ou: Control, t: float) -> void:
	var p := TextureRect.new()
	p.texture = Papeterie.im("i_perle")
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.custom_minimum_size = Vector2(t, t)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ou.add_child(p)

func _etat_etal(k: String, boutique := true) -> Dictionary:      # à soi ? porté ? à trouver ? son prix (le prix, c'est chez Mimosa : dans le carnet, ce qu'on n'a pas est « à trouver »)
	var x := _objet_etal(k)
	var n := int(Jeu.partie["achats"].get(k, 0))
	var t := k.split(":")
	var a: bool = n >= int(x[3])
	return {"x": x, "n": n, "tenue": t.size() > 1, "a": a, "porte": t.size() > 1 and a and Jeu.partie["porte"].get(t[0], "") == t[1], "cache": not a and (int(x[2]) == 0 or not boutique), "vendu": int(x[2]) > 0, "prix": int(x[2]) * (n + 1)}

func _carte_etal(ou: Control, k: String, boutique: bool, _porte: Dictionary) -> void:
	var e := _etat_etal(k, boutique)
	var x: Array = e["x"]
	var b := Button.new()
	var i := _boutons.size()
	b.custom_minimum_size = Vector2(150, 186) if boutique else Vector2(118, 150)
	Papeterie.carte(b, e["a"], e["porte"])
	b.set_meta("etal", k)
	ou.add_child(b)
	_boutons.append(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var p := TextureRect.new()
	p.texture = Papeterie.im("i_" + ("p_" + k.get_slice(":", 1) if k.begins_with("pinceau:") else k.replace(":", "_")))
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.custom_minimum_size.y = 96 if boutique else 70
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if e["cache"]: p.modulate = Color(0.10, 0.06, 0.14, 0.30)
	v.add_child(p)
	var l := texte("? ? ?" if e["cache"] else x[1], 17 if boutique else 15, ENCRE, v)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", -5)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.add_theme_constant_override("separation", 5)
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bas)
	if e["cache"]: texte("à trouver", 16, Papeterie.pale(), bas)
	elif e["porte"]: texte("en main" if k.begins_with("pinceau") else "porté", 17, Papeterie.vert(), bas)
	elif e["a"]: texte("prendre" if k.begins_with("pinceau") else ("mettre" if e["tenue"] else "à toi"), 17, Papeterie.pale() if e["tenue"] else Papeterie.vert(), bas)
	else:
		_perle(bas, 21)
		texte(str(e["prix"]) + ("   (%d / %d)" % [e["n"], int(x[3])] if int(x[3]) > 1 else ""), 20, ENCRE if int(Jeu.partie["bocal"]) >= e["prix"] else Color("a2958c"), bas)
	b.focus_entered.connect(func(): _choix = i; _montre_etal(k, boutique))
	b.pressed.connect(func():
		if e["cache"]: Jeu.son("menu", 0.5); _refuse(b); return
		var j: int = ui.ETAL.find_custom(func(q): return q[0] == k)
		var avant: bool = e["a"]
		var fait: bool = ui.acheter(j) if j >= 0 else ui.acheter_rien(k)
		_content = fait and not avant
		if fait: Jeu.son("menu"); refait()
		else: _refuse(b))

func _refuse(b: Button) -> void:                       # pas assez de perles : la carte fait non de la tête
	b.pivot_offset = b.size / 2
	var t := b.create_tween()
	for a in [0.05, -0.05, 0.03, 0.0]: t.tween_property(b, "rotation", a, 0.06)

func _montre_etal(k: String, boutique: bool) -> void:
	var porte: Dictionary = Jeu.partie["porte"].duplicate()
	if k == "":
		_fiche[0].text = ""; _fiche[1].text = "Les perles restent invisibles tant que tu ne connais pas leur couleur."; _fiche[2].text = ""
		cabine.montre(porte); return
	var e := _etat_etal(k, boutique)
	var x: Array = e["x"]
	_fiche[0].text = "? ? ?" if e["cache"] else x[1]
	_fiche[1].text = "On en vend peut-être quelque part, au bourg..." if e["cache"] and e["vendu"] else Pinceaux.TOUS[k.get_slice(":", 1)].get("indice", "") if e["cache"] and k.begins_with("pinceau:") else (INDICES.get(k, "Il se mérite, celui-là.") if e["cache"] else x[4])
	_fiche[2].text = ""
	if e["cache"]: _fiche[2].text = "" if e["vendu"] else "Celui-là ne s'achète pas."
	elif not e["a"]:
		var manque: int = e["prix"] - int(Jeu.partie["bocal"])
		_fiche[2].text = "Il te manque %d perle%s." % [manque, "s" if manque > 1 else ""] if manque > 0 else "Il l'essaie... Tu le prends ?" if e["tenue"] else "Tu as de quoi le prendre."
	elif e["porte"] and k != "pinceau:": _fiche[2].text = "Encore une fois pour le ranger."
	if e["a"] and k.begins_with("pinceau:") and not e["cache"]:
		var n := k.get_slice(":", 1)
		_fiche[2].text = "Trait de %s à %s m. En peignant : %s." % [Pinceaux.en_metres(Pinceaux.mini_(n)), Pinceaux.en_metres(Pinceaux.maxi_(n)), "la croix" if Jeu.manette else "la molette"] if Pinceaux.reglable(n) else "Trait de %s m, pour l'instant." % Pinceaux.en_metres(Pinceaux.maxi_(n))
	var geste := ""
	if e["tenue"] and not e["cache"]:
		var t := k.split(":")
		porte[t[0]] = t[1]
		if t[0] == "chapeau" or t[0] == "beret" and porte.get("chapeau", "") != "": porte["chapeau"] = t[1] if t[0] == "chapeau" else ""
		if t[0] == "pinceau": geste = "peint"
	elif k == "brosse": geste = "peint"
	if _content: geste = "content"; _content = false
	cabine.montre(porte, geste)

# les histoires de chacun (scripts/recits.gd) : les noms à gauche, à droite celui qu'on lit
var _figure: Cabine.Figurine
var _lit := ""                                         # la dernière histoire lue
func _c_histoires() -> void:
	texte("Les histoires de chacun : %d finie%s sur %d.  Un point rouge : il y a du nouveau." % [Recits.finies(monde), "s" if Recits.finies(monde) > 1 else "", Recits.TOUS.size()], 20)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_corps.add_child(h)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 4)      # (douze rangées : la page garde sa taille)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(g)
	var d := VBoxContainer.new()
	d.custom_minimum_size = Vector2(400, 440)
	d.add_theme_constant_override("separation", 3)
	h.add_child(d)
	_figure = Cabine.Figurine.new(Vector2i(200, 196))
	_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d.add_child(_figure)
	var nom := texte("", 25, ROUGE, d)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var corps := texte("", 18, ENCRE, d)
	corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corps.custom_minimum_size.x = 400
	corps.add_theme_constant_override("line_spacing", -2)
	var neuves := Recits.neuves(monde)
	var pilote: Button = null
	for f in Recits.TOUS:
		var vu := Recits.connue(f, monde)
		_racine = g
		var b := bouton("? ? ?" if not vu else Recits.nom(f), func(): pass, "", 164, 16)
		_racine = _corps
		b.custom_minimum_size.y = 30
		b.clip_text = true
		b.set_meta("recit", f["k"])
		if not vu: b.modulate = Color(1, 1, 1, 0.5)
		if neuves.has(f):
			var p := texte("•", 30, Color("e2492f"), b)
			p.position = Vector2(3, -13)
			b.set_meta("point", p)
		b.focus_entered.connect(func():
			_lit = f["k"]
			_figure.montre(Recits.corps(f), vu, f["k"] == "roi")
			nom.text = Recits.nom(f) if vu else "? ? ?"
			var l := Recits.lignes(f, monde)
			corps.text = "\n".join(l) + ("\n...  la suite reste à vivre." if l.size() < Recits.total(f) else "") if vu else "Quelqu'un que tu n'as pas encore rencontré."
			if vu: Recits.lue(f, monde)
			if b.has_meta("point") and is_instance_valid(b.get_meta("point")): b.get_meta("point").queue_free(); b.remove_meta("point"))
		if f["k"] == _lit: pilote = b
	if pilote: _choix = _boutons.find(pilote)
	elif not neuves.is_empty() and _choix == 0: _choix = Recits.TOUS.find(neuves[0])

func _c_croquis() -> void:
	texte("Les croquis perdus de Garance : %d sur %d.  Tous les quatre, ton trait s'élargit." % [ObjetsB.croquis_trouves(), ObjetsB.CROQUIS.size()], 21)
	var g := grille(6, 14, 6)
	for i in ObjetsB.CROQUIS.size():
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 0)
		g.add_child(b)
		var p := TextureRect.new()
		p.texture = load("res://assets/croquis/c_%d.png" % i)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.custom_minimum_size = Vector2(150, 168)
		var a: bool = ObjetsB.a_croquis(i)
		if not a: p.modulate = Color(0.25, 0.2, 0.3, 0.16)
		b.add_child(p)
		var t := texte(ObjetsB.CROQUIS[i][0] if a else "? ? ?", 16, ENCRE, b)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(150, 40)

static func a_geste(g: Array) -> bool:
	if g[4].begins_with("don:"): return Jeu.geste(g[4].get_slice(":", 1))
	if g[4].begins_with("fait:"): return Jeu.fait(g[4].get_slice(":", 1))
	if g[4].begins_with("couteau_blanc:"): return Jeu.fait("couteau_blanc")
	return g[4] == "" or Jeu.couleurs_a_soi().has(g[4])
func _c_gestes() -> void:                             # à gauche les gestes, à droite comment on fait
	texte("Ce qu'Ocre sait faire : %d gestes.  Les autres viendront avec les couleurs, et avec les gens." % GESTES.filter(a_geste).size(), 20)
	var d := _volets(3, 430, 396)
	d.alignment = BoxContainer.ALIGNMENT_CENTER
	d.add_theme_constant_override("separation", 14)
	var nom := _dans(d, 31, ROUGE)
	var touches := _dans(d, 23, ENCRE)
	var quoi := _dans(d, 20, Color("5a4a48"))
	for q in GESTES:
		var a := a_geste(q)
		_ligne(q[0] if a else "? ? ?", "", 200, a).focus_entered.connect(func():
			nom.text = q[0] if a else "? ? ?"
			touches.text = (q[2] if Jeu.manette else q[1]) if a else ""
			var i: String = q[4].get_slice(":", q[4].get_slice_count(":") - 1) if ":" in q[4] else Jeu.bouche(q[4]) + " manque à ta palette"
			quoi.text = q[3] if a else i.left(1).to_upper() + i.substr(1) + ".")

var _lieu_carte := ""
func _c_carte() -> void:                               # la carte de Sienne : d'abord l'endroit où l'on est
	if not Jeu.geste("carte") and not Jeu.essais:
		texte("Tu n'as pas de carte. On dit qu'une cartographe est partie par la porte du nord du bourg, et qu'elle s'est arrêtée au premier carrefour.", 21)
		return
	var l := LIEUX.filter(func(q): return Carte.existe(q[0]) and (Jeu.fait("ici_" + q[0]) or q[0] == monde.nom)).map(func(q): return q[0])
	if l.is_empty(): texte("Il n'y a pas encore de carte d'ici.", 21); return
	if not l.has(_lieu_carte): _lieu_carte = monde.nom if l.has(monde.nom) else l[0]
	var i := l.find(_lieu_carte)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 26)
	_corps.add_child(g)
	g.add_child(Carte.new(monde, _lieu_carte))
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 250
	v.add_theme_constant_override("separation", 7)
	g.add_child(v)
	var inf := Carte.lire(_lieu_carte)
	texte(inf["titre"], 25, ROUGE, v).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for r in Regions.toutes(_lieu_carte):
		var regions := Regions.toutes(_lieu_carte).size() > 1
		if not Oublis.ECLATS.has(r) or regions and not Jeu.fait("ici_" + r): continue
		texte("%s : %d / %d" % ["Éclats" if not regions else "Éclats, ici" if r == _lieu_carte else inf["regions"][r]["titre"], Jeu.nombre("eclats", r), Oublis.ECLATS[r]], 20, ENCRE, v)
	if not Carte.points(inf).is_empty():
		texte("Points de vue : %d / %d" % [Habitants.trouves("sienne"), inf["vues"].size()], 20, ENCRE, v)
		var t := texte("Fanion rouge : un point de vue à trouver.\nFanion vert : c'est dessiné.\nCristal blanc : un éclat t'attend par là.\nRond bleu : un chemin vers ailleurs.", 18, Color("5a4a48"), v)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 250
	if l.size() > 1:
		_racine = v
		var b := bouton("‹  Autre carte  ›", func(): _lieu_carte = l[(i + 1) % l.size()]; Jeu.son("menu"); refait(), "", 240, 20)
		b.gui_input.connect(func(e: InputEvent):
			for q in [["ui_left", -1], ["ui_right", 1]]:
				if e.is_action_pressed(q[0]): b.accept_event(); _lieu_carte = l[posmod(i + q[1], l.size())]; Jeu.son("menu"); refait(); return)
		_racine = _corps

func _promesses() -> Array:                            # [ce qu'on lit, la couleur, le détail]
	var l := []
	for q in Habitants.QUETES:
		if not Jeu.fait("vu_" + q): continue
		var fini: bool = Jeu.fait("q_" + q)
		var d: Dictionary = Habitants.QUETES[q]
		l.append(["%s  -  %s : %d / %d%s" % [Histoire.NOMS[q], d["quoi"], Habitants.trouves(q), d["nb"], "   (promesse tenue)" if fini else ("   (à lui rapporter)" if Habitants.trouves(q) >= int(d["nb"]) else "")], Papeterie.vert() if fini else ROUGE, "" if fini else d["debut"][1]])
	if Jeu.partie["etapes"].has("ici_bourg") and not Jeu.fait("miel") and Jeu.pigment("jaune") and Jeu.fait("nuit"): l.append(["Miel  -  ses amis perdus : %d trouvé%s, %d ramené%s, sur 5" % [Ribambelle.trouves(), "s" if Ribambelle.trouves() > 1 else "", Ribambelle.rendus(), "s" if Ribambelle.rendus() > 1 else ""], ROUGE, ""])
	if Jeu.fait("ardoise_lue") and not Jeu.fait("phare_bourg"): l.append(["Le petit phare de la jetée  -  %d / 3" % Port.trouvees(), ROUGE, "Il manque %s." % Port.manque() if Port.trouvees() < 3 else "Tout est trouvé : il n'y a plus qu'à monter."])
	if Jeu.fait("cadre_puits") and not Jeu.fait("vu_puits"):
		l.append(["Le vieux puits  -  " + ("recoller le tableau, tout au fond" if Jeu.fait("a_coin") else "le ballon, à donner à Miel" if Jeu.fait("a_ballon") else "un ballon de Vermeil, contre la moitié de tableau de Miel" if Jeu.fait("veut_ballon") else "une toile à qui il manque la moitié"), ROUGE, ""])
	return l
func _c_promesses() -> void:
	var g := grille(1, 0, 8)
	for q in _promesses():
		texte(q[0], 20, q[1], g)
		if q[2] == "": continue
		var t := texte(q[2], 17, ENCRE, g)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 960

# ------------------------------------------------------------------ les réglages
const FINESSES := [0.5, 0.65, 0.8, 1.0]
const CADENCES := [30, 60, 120, 0]
func _reglages() -> void:
	var r: Dictionary = Jeu.reglages
	var pc := func(x) -> String: return "%d %%" % roundi(float(x) * 100)
	_format = Vector2(960, 560)
	titre("Réglages")
	onglets(["La partie", "L'image", "Le son"])
	match _onglet:
		0:
			if Jeu.fait("accueil"): reglage("Difficulté de cette partie", Jeu.NIVEAUX[Jeu.niveau()][0], func(s): Jeu.partie["niveau"] = posmod(Jeu.niveau() + s, 3); monde.heros.vie = mini(monde.heros.vie, monde.heros.vie_pleine()); Jeu.compte_change.emit(), Jeu.NIVEAUX[Jeu.niveau()][1])
			reglage("Vitesse de la caméra", pc.call(r["sensibilite"]), func(s): r["sensibilite"] = clampf(r["sensibilite"] + 0.1 * s, 0.3, 2.5), "Au stick droit et à la souris")
			reglage("Caméra qui suit", ["non", "un peu", "normal", "beaucoup"][clampi(roundi(float(r["suivi"]) * 2.0), 0, 3)], func(s): r["suivi"] = posmod(roundi(float(r["suivi"]) * 2.0) + s, 4) / 2.0, "Elle se replace derrière Ocre quand tu ne touches pas au stick droit")
			reglage("Caméra haut / bas", "inversée" if r["inverse_y"] else "normale", func(_s): r["inverse_y"] = not r["inverse_y"])
			reglage("Culbute de la caméra, au Reflet", "oui" if r["retournement"] > 0.5 else "non", func(_s): r["retournement"] = 0.0 if r["retournement"] > 0.5 else 1.0, "Non : la caméra reste droite quand on traverse l'eau")
		1:
			reglage("Plein écran", "oui" if r["plein"] else "non", func(_s): r["plein"] = not r["plein"]; Jeu.regler_image())
			reglage("Dessin", "complet" if r["dessin"] > 0.5 else "léger", func(_s): r["dessin"] = 0.0 if r["dessin"] > 0.5 else 1.0; monde.dessin(), "Léger : ombres plus courtes et pas de petite herbe, si le jeu rame")
			reglage("Finesse de l'image", pc.call(r["finesse"]), func(s): r["finesse"] = FINESSES[posmod(_rang(FINESSES, r["finesse"]) + s, 4)]; Jeu.regler_image(), "Plus bas : plus rapide, un peu plus flou")
			reglage("S'allège toute seule", "oui" if r["souple"] else "non", func(_s): r["souple"] = not r["souple"]; Jeu.allege = 1.0; Jeu.souple_repart(); Jeu.regler_image(), "Si le jeu ralentit, l'image devient un peu moins fine, le temps qu'il faut")
			reglage("Images par seconde", "sans limite" if int(r["cadence"]) == 0 else str(int(r["cadence"])), func(s): r["cadence"] = CADENCES[posmod(_rang(CADENCES, r["cadence"]) + s, 4)]; Jeu.regler_image())
		2:
			reglage("Musique", pc.call(r["musique"]), func(s): r["musique"] = clampf(r["musique"] + 0.1 * s, 0.0, 1.0); Jeu.regler_musique())
			reglage("Bruitages", pc.call(r["sons"]), func(s): r["sons"] = clampf(r["sons"] + 0.1 * s, 0.0, 1.0); Jeu.regler_musique())
	bas()
	description()

func _rang(l: Array, x) -> int:
	for i in l.size(): if is_equal_approx(float(l[i]), float(x)): return i
	return l.size() - 1

func _commandes() -> void:
	_format = GRANDE
	titre("Commandes")
	var g := grille(3, 40, 4)
	for t in ["", "Manette", "Clavier et souris"]: texte(t, 21, ROUGE, g)
	for q in COMMANDES:
		texte(q[0], 20, ENCRE, g); texte(q[1], 20, Color("5a4a48"), g); texte(q[2], 20, Color("5a4a48"), g)
	bas()

# ------------------------------------------------------------------ l'atelier : tout ce qu'il faut pour essayer le jeu
func _petit(g: Control, s: String, f: Callable, desc := "", large := 330.0, taille := 18) -> void:
	_racine = g
	bouton(s, f, desc, large, taille)
	_racine = _corps

func _atelier() -> void:
	_format = GRANDE
	titre("Atelier du développeur")
	onglets(["Lieux", "Histoire 1", "Histoire 2", "Donner", "Gestes", "Pouvoirs", "Aller voir"])
	var t: Dictionary = Jeu.triche
	var oui := func(k: String) -> String: return "oui" if t[k] else "non"
	var bascule := func(k: String): t[k] = not t[k]; refait()
	var g := grille(4 if _onglet == 0 else 3, 10, 1 if _onglet < 1 else 3)
	match _onglet:
		0:
			for q in LIEUX: _petit(g, q[1], func(): _pars(q[0]), "Y aller tout de suite, avec la partie en cours", 268, 16)
		1, 2:
			for i in (range(SUITE) if _onglet == 1 else range(SUITE, MOMENTS.size())): _petit(g, MOMENTS[i][0], func(): moment(i), "Remplace la partie en cours par ce moment de l'histoire", 350, 16)
		3:
			for k in Jeu.ROUE:
				_petit(g, "%s %s" % ["Rendre" if Jeu.partie["pigments"].has(k) else "Donner", Jeu.bouche(k)], func():
					if not Jeu.fait("nuit"): for e in MOMENTS[1][2]: Jeu.partie["etapes"][e] = 1
					if Jeu.partie["pigments"].has(k): Jeu.partie["pigments"].erase(k)
					else: Jeu.partie["pigments"].append(k)
					_rafraichis(), "La couleur revient ou repart, avec ses pouvoirs")
			_petit(g, "Vie et pots pleins", func(): monde.heros.remplir(); monde.heros.remplir_pots(); Jeu.compte_change.emit())
			_petit(g, "50 perles de plus", func(): Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) + 50; Jeu.faire("vu_perle"); Jeu.compte_change.emit(); Jeu.son("vermillon"))
			_petit(g, "Tous les éclats de ce lieu", func():
				if FileAccess.file_exists("res://assets/niveaux/%s.json" % monde.nom): for r in Regions.toutes(monde.nom): for e in eclats_de(r): Jeu.noter("eclats", r, e[0])
				_rafraichis())
			_petit(g, "5 éclats de plus", func(): donne_eclats(Jeu.total_eclats() + 5); _rafraichis(), "Pour lever les voiles de la Galerie")
			_petit(g, "Tous les pinceaux", func(): for p in Pinceaux.TOUS: Pinceaux.trouve(p); Pinceaux.trouve("stylo"); monde.heros.modele.habille(), "Même le stylo en relief, qui ne vient qu'à la fin. On les change au carnet, page Affaires")
			_petit(g, "Tous les croquis", func(): for i in ObjetsB.CROQUIS.size(): if not ObjetsB.a_croquis(i): Jeu.partie["croquis"].append(i))
			_petit(g, "Enlever les éclats de ce lieu", func():
				for r in Regions.toutes(monde.nom): Jeu.partie["eclats"].erase(r)
				_rafraichis(), "Pour les reprendre")
			_petit(g, "Finir les quêtes trouvées", func(): for q in Habitants.QUETES: for i in int(Habitants.QUETES[q]["nb"]): Jeu.faire("t_%s_%d" % [q, i]), "Il ne reste qu'à parler à chacun")
		4:
			_petit(g, "Tous les gestes", func(): donne_gestes(true, true), "Et toutes les couleurs, puisque la plupart des gestes viennent avec elles", 330, 17)
			_petit(g, "Les cadeaux seulement", func(): donne_gestes(true, false), "Tous les gestes que quelqu'un t'apprend, sans toucher aux couleurs du monde", 330, 17)
			_petit(g, "Plus aucun geste", func(): donne_gestes(false, false), "Comme au début. Les couleurs restent", 330, 17)
			for q in gestes_a_donner():
				var a: bool = a_geste(q)
				var coul: String = q[4] if not ":" in q[4] else ""
				_petit(g, "%s : %s" % [q[0], "oui" if a else "non"], func(): regle_geste(q, not a); _rafraichis(), ("Il vient avec une couleur : ça donne ou ça reprend %s" % Jeu.bouche(coul)) if coul != "" else "%s   (%s)" % [q[3].left(90), q[2] if Jeu.manette else q[1]], 330, 16)
		5:
			_petit(g, "Voler partout : %s" % oui.call("vol"), func(): bascule.call("vol"), "Stick : avancer, A : monter, LB : descendre. Rien ne t'arrête.   (F3)")
			_petit(g, "Rien ne fait mal : %s" % oui.call("intouchable"), func(): bascule.call("intouchable"))
			_petit(g, "Peinture sans fin : %s" % oui.call("peinture"), func(): bascule.call("peinture"))
			_petit(g, "Sauter en l'air : %s" % oui.call("sauts"), func(): bascule.call("sauts"), "Autant de fois qu'on veut")
			_petit(g, "Vitesse du jeu : %d %%" % roundi(Engine.time_scale * 100), func(): Engine.time_scale = {0.25: 0.5, 0.5: 1.0, 1.0: 2.0, 2.0: 0.25}.get(Engine.time_scale, 1.0); refait(), "25, 50, 100 ou 200 %")
			_petit(g, "Infos à l'écran : %s" % oui.call("infos"), func(): bascule.call("infos"), "Les codes du manuel : où tu es, ce que tu regardes, ce qui est tout près.   (F5 ; F6 : une photo)")
			_petit(g, "Voir les collisions : %s" % oui.call("collisions"), func():
				bascule.call("collisions")
				get_tree().debug_collisions_hint = t["collisions"]
				_rafraichis(), "Recharge le lieu et dessine ce qui est solide")
			_petit(g, "Ennemis : %s" % ("partis" if t["paix"] else "là"), func(): bascule.call("paix"); _rafraichis())
			_petit(g, "Recharger ce lieu", _rafraichis, "Tout revient à sa place")
		6:
			texte("Chaque appui emmène à la suivante   (F4 : le prochain éclat)", 19, Color("5a4a48"), _corps).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_corps.move_child(_corps.get_child(-1), g.get_index())
			for q in [["Éclat suivant", "eclats"], ["Croquis suivant", "croquis"], ["Objet perdu suivant", "trouvailles"], ["Habitant suivant", "pantins"], ["Chose à peindre suivante", "peignables"], ["Perle suivante", "perles"], ["Ennemi suivant", "ennemis"]]:
				_petit(g, q[0], func(): ferme(); suivant(q[1]))
			_petit(g, "Le début du lieu", func(): ferme(); monde.heros.placer(Vector3(monde.infos["arrivee"][0], monde.infos["arrivee"][1] + 0.3, monde.infos["arrivee"][2]), 0.0))
	bas()
	description()

# les gestes qui s'apprennent : ceux du carnet, et les petits cadeaux qui n'y ont pas leur ligne
static func gestes_a_donner() -> Array:
	var l := GESTES.filter(func(q): return q[4] != "")
	for k in ["ricochet", "biscuit", "secrets"]: l.append([ObjetsK.DONS[k]["nom"], ObjetsK.DONS[k]["touches"][0], ObjetsK.DONS[k]["touches"][1], ObjetsK.DONS[k]["quoi"], "don:%s:" % k])
	return l
static func regle_geste(q: Array, oui: bool) -> void:
	if not Jeu.fait("nuit"): for e in MOMENTS[1][2]: Jeu.partie["etapes"][e] = 1
	if not ":" in q[4]:
		if oui and not Jeu.partie["pigments"].has(q[4]): Jeu.partie["pigments"].append(q[4])
		elif not oui: Jeu.partie["pigments"].erase(q[4])
		return
	var e: String = {"don": "don_" + q[4].get_slice(":", 1), "fait": q[4].get_slice(":", 1)}.get(q[4].get_slice(":", 0), q[4].get_slice(":", 0))
	if oui: Jeu.partie["etapes"][e] = 1
	else: Jeu.partie["etapes"].erase(e)
func donne_gestes(oui: bool, couleurs: bool) -> void:
	for q in gestes_a_donner(): if couleurs or ":" in q[4]: regle_geste(q, oui)
	if couleurs: for k in Jeu.ROUE: if not Jeu.partie["pigments"].has(k): Jeu.partie["pigments"].append(k)
	_rafraichis()

func _rafraichis() -> void:                           # le lieu se recharge sans bouger Ocre
	var p: Vector3 = monde.heros.global_position
	var c: float = monde.heros.cap
	monde.charger(monde.nom)
	Jeu.couleurs()
	monde.heros.placer(p + Vector3.UP * 0.1, c)
	if ui._titre_ouvert: monde.heros.visible = false; monde.plume.visible = false
	Jeu.compte_change.emit()
	Jeu.son("miroir", 1.3)
	if ouvert(): refait()

func _pars(n: String) -> void:
	if not Jeu.fait("accueil"): moment(1, n); return
	Jeu.partie["etapes"]["ici_" + n] = 1
	monde.charger(n)
	Jeu.couleurs()
	continuer()

static func donne_eclats(n: int) -> void:             # des éclats, dans l'ordre des lieux, jusqu'à n
	for q in ["jardin", "bourg", "vallee", "collines", "mine", "fete", "coulisses", "reve", "iles", "cuisine", "bibliotheque", "reflet", "puits", "nuit", "livre", "sepia", "dernier", "dernier_nuit", "dernier_crayon"]:
		for e in eclats_de(q):
			if Jeu.total_eclats() >= n: return
			if e[1].begins_with("Les perles"): continue
			if not Jeu.a("eclats", q, e[0]):
				if not Jeu.partie["eclats"].has(q): Jeu.partie["eclats"][q] = []
				Jeu.partie["eclats"][q].append(e[0])

func moment(i: int, ou := "") -> void:                # un moment de l'histoire : tout ce qui vient avant est fait
	var temps = Jeu.partie.get("temps", 0.0)
	Jeu.effacer()
	Jeu.partie["temps"] = temps
	for k in i + 1:
		for e in MOMENTS[k][2]: Jeu.partie["etapes"][e] = 1
		for c in MOMENTS[k][3]: if not Jeu.partie["pigments"].has(c): Jeu.partie["pigments"].append(c)
	if Jeu.fait("rayon_vallee"): for m in 3: Jeu.noter("miroirs", "vallee", m)      # (seulement après les trois aventures : avant, il faut les réveiller)
	donne_eclats(MOMENTS[i][4])
	monde.heros.remplir()
	monde.heros.remplir_pots()
	Galerie.deja()
	monde.charger(ou if ou != "" else MOMENTS[i][1])
	if ou == "" and MOMENTS[i].size() > 5: monde.heros.placer(Vector3(MOMENTS[i][5][0], MOMENTS[i][5][1], MOMENTS[i][5][2]), PI); monde.cam.derriere()      # (tout près de ce qu'on veut essayer)
	if ou == "" and MOMENTS[i].size() > 6 and monde.couches: monde.couches.met(MOMENTS[i][6])
	Jeu.couleurs()
	Jeu.sauver()
	continuer()

var _suivants := {}
func suivant(groupe: String) -> void:
	var l := get_tree().get_nodes_in_group(groupe).filter(func(x): return is_instance_valid(x) and x is Node3D and x.is_inside_tree() and x.is_visible_in_tree())
	if l.is_empty(): Jeu.message.emit("Il n'y en a plus ici", 1.5); return
	var i: int = _suivants.get(groupe, -1) + 1
	_suivants[groupe] = i
	var x: Node3D = l[i % l.size()]
	var d := Vector3(0, 0.6, 2.2)
	if monde.heros.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(x.global_position, x.global_position + d, 1)): d = Vector3(0, 0.8, 0.0) if groupe != "pantins" else Vector3(0, 2.4, 0)
	monde.heros.placer(x.global_position + d, PI)
	monde.cam.derriere()
	Jeu.message.emit("%s   (%d / %d)" % [str(x.get("titre") if x.get("titre") else (x.get("qui") if x.get("qui") else groupe)), i % l.size() + 1, l.size()], 2.0)

# le code secret, à l'écran titre ou en pause, aux flèches ou à la croix : haut, haut, bas, bas, gauche, droite, gauche, droite. Il ouvre l'atelier pour de bon.
const CODE := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT]
var _tape_ := []
func _ecoute(e: InputEvent) -> void:
	if Jeu.reglages["atelier"] or not e.is_pressed() or not (ui._titre_ouvert or ouvert() and _page == Callable(self, "_pause")): return
	var k := 0
	if e is InputEventKey: k = e.physical_keycode
	elif e is InputEventJoypadButton: k = {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT}.get(e.button_index, 0)
	if k == 0: return
	_tape_.append(k)
	if _tape_.size() > CODE.size(): _tape_.pop_front()
	if _tape_ != CODE: return
	_tape_ = []; Jeu.reglages["atelier"] = true; Jeu.ecrit_tout(); Jeu.son("cadeau")
	_rouvre.call_deferred()
func _rouvre() -> void:
	if ui._titre_ouvert and _pile.is_empty(): ouvre_titre()
	elif ouvert(): refait()

func raccourci(e: InputEvent) -> bool:                # F1 : le carnet ; F2 : l'atelier ; F3 : voler ; F4 : le prochain éclat ; F5 : les codes du manuel ; F6 : une photo
	_ecoute(e)
	if e is InputEventJoypadButton and e.pressed and not ouvert() and Input.is_action_pressed("peindre") and e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
		if monde.heros.regle_trait(1 if e.button_index == JOY_BUTTON_DPAD_UP else -1): return true
	if e.is_action_pressed("aide") and not ui._titre_ouvert:
		if ouvert(): ferme()
		elif not monde.occupe and not monde.histoire.scene and not ui.boite.visible: _pile = []; _onglet = 0; _va(_carnet)
		return true
	if e.is_action_pressed("carte") and not ui._titre_ouvert and (not ouvert() or _page == Callable(self, "_carnet") and _onglet == 5):
		if ouvert():
			if e is InputEventJoypadButton: return false         # (dans le carnet, la croix sert à choisir)
			ferme()
		elif not monde.occupe and not monde.histoire.scene and not ui.boite.visible and (Jeu.geste("carte") or Jeu.essais):
			_pile = []; _onglet = 5; _lieu_carte = ""; Jeu.son("carte", 1.1, 0.7); _va(_carnet)
		return true
	if not (e is InputEventKey and e.pressed) or ui._titre_ouvert or not Jeu.outils_ouverts(): return false
	match e.physical_keycode:
		KEY_F2:
			if ouvert(): ferme()
			elif not monde.occupe and not monde.histoire.scene and not ui.boite.visible: _pile = []; _onglet = 0; _va(_atelier)
		KEY_F3: Jeu.triche["vol"] = not Jeu.triche["vol"]; Jeu.message.emit("Vol libre : %s" % ("oui" if Jeu.triche["vol"] else "non"), 1.2)
		KEY_F4: if not ouvert(): suivant("eclats")
		KEY_F5: Jeu.triche["infos"] = not Jeu.triche["infos"]
		KEY_F6: ui.reperes.signale()
		_: return false
	return true
