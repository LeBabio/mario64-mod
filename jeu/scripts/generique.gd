class_name Generique
extends Control
# Les noms de la fin : une carte postale par lieu, et ceux qu'on y a rencontrés. Un bouton fait passer à la suivante.

signal fini
const CARTES := [["jardin", "Le Jardin de l'Atelier", "Garance, peintre\nOcre, apprenti, un peu de travers\nPlume, le coin d'un tableau"],
	["bourg", "Bourg-Palette", "Mimosa, boulangère     Safran, gardien de la Galerie\nBasile, facteur     Ambre, allumeuse de lanternes\nOlive     Cerise, fleuriste     Miel"],
	["vallee", "La Vallée du Miroir", "Indigo, pêcheur\nAzur, mousse"], ["puits", "Le Puits", "Outremer, debout\nUne sépiole\nGarance, six ans"], ["nuit", "La Nuit étoilée", "Cobalt, astronome\nMouchette, qui souffle les lampes\nRémige, de la même feuille"], ["reflet", "Le Reflet", "Aube, le matin\nBrune, le soir\nToutes les deux, à midi"], ["collines", "Les Collines", "Pistache, jardinier\nSienne, cartographe\nLe Roi des taches"],
	["mine", "La Mine de Cristal", "Carmin, forgeronne"], ["fete", "La Fête Foraine", "Vermeil, forain\nPrune, musicienne\nTous les ballons"],
	["coulisses", "Les Coulisses", "Fusain, qui passait par là\nLilas, tailleur\nLes brouillons sous la scène"], ["sepia", "Sépia", "Muscade, boulangère     Bistre, horloger\nCannelle, lavandière     Noisette"]]

const AUTEUR := "Théo Gilbert"

var police := preload("res://assets/polices/patrick-hand-latin-400-normal.woff2")
var _carte: Control
var _passe := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := ColorRect.new()
	f.color = Color(0.09, 0.06, 0.16, 0.30)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	_joue()

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("saut") or e.is_action_pressed("parler") or e is InputEventMouseButton and e.pressed: _passe = true

func _ligne(p: Control, s: String, taille: int, y: float, x: float, l: float, c := Color("fff6e4"), manuscrit := true) -> Label:
	var t := Label.new()
	t.text = s
	t.add_theme_font_size_override("font_size", taille)
	if manuscrit: t.add_theme_font_override("font", police)
	t.add_theme_color_override("font_color", c)
	t.add_theme_color_override("font_outline_color", Color("20182c"))
	t.add_theme_constant_override("outline_size", 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(x, y)
	t.size.x = l
	p.add_child(t)
	return t

func _pause(s: float) -> void:
	_passe = false
	var r := 0.03 if Jeu.vite else s
	while r > 0.0 and not _passe:
		await get_tree().process_frame
		r -= get_process_delta_time()

func _entre(c: Control, de: Vector2) -> void:
	c.modulate.a = 0.0
	var b := c.position
	c.position = b + de
	var tw := create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, 0.05 if Jeu.vite else 0.8)
	tw.tween_property(c, "position", b, 0.05 if Jeu.vite else 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func _sort(c: Control) -> void:
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.05 if Jeu.vite else 0.5)
	await tw.finished
	c.queue_free()

func _joue() -> void:
	var a := Control.new()
	add_child(a)
	_ligne(a, "Le Monde sans Couleurs", 92, 240, 0, 1280, Color("ffe28a"), false)
	_entre(a, Vector2.ZERO)
	await _pause(3.4)
	await _sort(a)
	var b := Control.new()
	add_child(b)
	_ligne(b, "un jeu imaginé par", 40, 226, 0, 1280)
	_ligne(b, AUTEUR, 84, 282, 0, 1280, Color("ffe28a"))
	_ligne(b, "avec, par ordre d'apparition", 40, 470, 0, 1280)
	_entre(b, Vector2(0, 24))
	await _pause(4.4)
	await _sort(b)
	for i in CARTES.size():
		var q: Array = CARTES[i]
		if q[0] in ["sepia", "puits", "nuit"] and not Jeu.fait("nuit_vue" if q[0] == "nuit" else q[0]): continue
		var n := Control.new()
		add_child(n)
		var gauche := i % 2 == 0
		var c := _postale(q[0], q[1])
		c.position = Vector2(96 if gauche else 664, 150)
		c.rotation = -0.05 if gauche else 0.045
		n.add_child(c)
		var y: float = 322.0 - 26.0 * str(q[2]).count("\n")
		_ligne(n, q[2], 40, y, 640 if gauche else 40, 600)
		_entre(n, Vector2(-70 if gauche else 70, 0))
		Jeu.son("carte", 1.0, 0.5)
		await _pause(5.2)
		await _sort(n)
	var z := Control.new()
	add_child(z)
	_ligne(z, "Et toi.", 84, 200, 0, 1280, Color("ffe28a"))
	_ligne(z, "%d éclats sur %d     %d perles" % [Jeu.total_eclats(), Histoire.TOTAL, Jeu.perles_trouvees()], 40, 344, 0, 1280)
	_entre(z, Vector2(0, 30))
	await _pause(5.0)
	await _sort(z)
	var m := Control.new()
	add_child(m)
	_ligne(m, "Une chose finie et de travers\nvaut mieux qu'une chose parfaite qui n'existe pas.", 50, 236, 0, 1280)
	_ligne(m, "Merci d'avoir joué.", 40, 414, 0, 1280, Color("ffe28a"))
	_entre(m, Vector2.ZERO)
	await _pause(7.0)
	await _sort(m)
	fini.emit()

func _postale(lieu: String, nom: String) -> Control:
	var c := Panel.new()
	c.size = Vector2(520, 424)
	c.pivot_offset = c.size / 2
	var s := StyleBoxFlat.new()
	s.bg_color = Color("fffaf0")
	s.set_corner_radius_all(6)
	s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 16; s.shadow_offset = Vector2(4, 8)
	c.add_theme_stylebox_override("panel", s)
	var i := TextureRect.new()
	i.texture = load("res://assets/textures/toile_%s.png" % lieu)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	i.position = Vector2(20, 20)
	i.size = Vector2(480, 340)
	c.add_child(i)
	var t := _ligne(c, nom, 32, 366, 0, 520, Color("3b2b4a"))
	t.add_theme_constant_override("outline_size", 0)
	return c
