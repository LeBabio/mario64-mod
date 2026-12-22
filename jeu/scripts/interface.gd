extends CanvasLayer
# L'affichage : palette de vie, compteurs, dialogues, titre, pause, changement de lieu.

const ENCRE := Color("20182c")
const PAPIER := Color("f7ecd6")
const PALETTE := [Color("d8402b"), Color("f08a2c"), Color("f2c233"), Color("6eb23a"), Color("1f8a8c"), Color("7a62c9")]

var monde
var tableau: Control            # dessiné à la main
var texte_centre: Label
var boite: PanelContainer
var boite_texte: Label
var boite_suite: Label
var menu: PanelContainer
var menu_boutons: VBoxContainer
var ecran_titre: Control
var voile: ColorRect
var eau: ColorRect
var bandeau: Label
var bandeau2: Label
var _pages := []
var _lettres := 0.0
var _t_msg := 0.0
var _invite: Node3D
var _t_invite := 0
var _bat := 0.0
var _titre_ouvert := false

func _style(fond: Color, bord := ENCRE, ep := 4, marge := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(18)
	s.set_content_margin_all(marge)
	return s

func _etiquette(parent: Node, taille: int, c := PAPIER, contour := 10) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", ENCRE)
	l.add_theme_constant_override("outline_size", contour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	eau = ColorRect.new()
	eau.set_anchors_preset(Control.PRESET_FULL_RECT)
	eau.color = Color(0.05, 0.4, 0.55, 0.34)
	eau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(eau)
	tableau = Control.new()
	tableau.set_anchors_preset(Control.PRESET_FULL_RECT)
	tableau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tableau.draw.connect(_dessine)
	add_child(tableau)
	texte_centre = _etiquette(self, 40)
	texte_centre.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	texte_centre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texte_centre.offset_top = 128
	texte_centre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau = _etiquette(self, 54, Color("ffe28a"), 14)
	bandeau.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bandeau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau.offset_top = -210
	bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau2 = _etiquette(self, 30)
	bandeau2.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bandeau2.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau2.offset_top = -130
	bandeau2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# les dialogues
	boite = PanelContainer.new()
	boite.add_theme_stylebox_override("panel", _style(PAPIER))
	boite.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boite.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boite.grow_vertical = Control.GROW_DIRECTION_BEGIN
	boite.offset_bottom = -36
	var v := VBoxContainer.new()
	boite.add_child(v)
	boite_texte = _etiquette(v, 25, ENCRE, 0)
	boite_texte.custom_minimum_size = Vector2(840, 104)
	boite_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boite_suite = _etiquette(v, 18, Color("a82c1e"), 0)
	boite_suite.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.visible = false
	add_child(boite)
	# la pause
	menu = PanelContainer.new()
	menu.add_theme_stylebox_override("panel", _style(PAPIER))
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_boutons = VBoxContainer.new()
	menu_boutons.add_theme_constant_override("separation", 8)
	menu.add_child(menu_boutons)
	menu.visible = false
	add_child(menu)
	voile = ColorRect.new()
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rideau.gdshader")
	voile.material = m
	voile.visible = false
	add_child(voile)
	Jeu.message.connect(dire)
	Jeu.compte_change.connect(func(): _bat = 1.0)
	for a in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = a[1]
		e.device = -1
		InputMap.action_add_event(a[0], e)

# --- la palette et les compteurs
func _dessine() -> void:
	if monde == null or _titre_ouvert: return
	var t := tableau
	var c := Vector2(92, 78)
	var k := 1.0 + 0.06 * _bat
	t.draw_set_transform(c, -0.12, Vector2(k * 1.25, k))
	t.draw_circle(Vector2.ZERO, 58, ENCRE, true, -1, true)
	t.draw_circle(Vector2.ZERO, 53, Color("c98a52"), true, -1, true)
	t.draw_circle(Vector2(-22, 24), 11, ENCRE, true, -1, true)
	for i in 6:
		var a := -2.95 + i * 0.80
		var p := Vector2(cos(a), sin(a)) * Vector2(36, 35)
		var plein: bool = i < monde.heros.vie
		t.draw_circle(p, 13, ENCRE, true, -1, true)
		t.draw_circle(p, 10, PALETTE[i] if plein else Color("9c6a3c"), true, -1, true)
		if plein: t.draw_circle(p + Vector2(-3, -4), 3, Color(1, 1, 1, 0.7), true, -1, true)
	t.draw_set_transform(Vector2.ZERO)
	var l := t.size.x
	var n: int = Jeu.nombre("eclats", monde.nom)
	_compte(Vector2(l - 58, 52), "%d / %d" % [n, int(monde.infos["eclats"])], "eclat")
	_compte(Vector2(l - 58, 108), str(monde.gouttes), "goutte")
	if monde.vermillons > 0: _compte(Vector2(l - 58, 162), "%d / 8" % monde.vermillons, "vermillon")
	if is_instance_valid(_invite) and Time.get_ticks_msec() - _t_invite < 120 and not boite.visible:
		var p3: Vector3 = _invite.global_position + Vector3.UP * 2.45
		if not monde.cam.oeil.is_position_behind(p3):
			var p: Vector2 = monde.cam.oeil.unproject_position(p3)
			_mot(p, Jeu.touche("parler") + " : parler", 24, true)

func _mot(p: Vector2, s: String, taille: int, centre := false, droite := false) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	if centre: p.x -= larg / 2
	if droite: p.x -= larg
	tableau.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 11, ENCRE)
	tableau.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, PAPIER)

func _compte(p: Vector2, s: String, icone: String) -> void:
	var t := tableau
	if icone == "eclat":
		var h := Time.get_ticks_msec() * 0.0002
		var pts := [Vector2(0, -24), Vector2(15, -2), Vector2(0, 24), Vector2(-15, -2)]
		t.draw_colored_polygon(PackedVector2Array(pts.map(func(q): return p + q * 1.28)), ENCRE)
		for i in 4:
			t.draw_colored_polygon(PackedVector2Array([p + pts[i], p + pts[(i + 1) % 4], p + Vector2(0, -3)]), Color.from_hsv(fmod(h + i * 0.2, 1.0), 0.6, 1.0))
	else:
		var c := Color("f4b81f") if icone == "goutte" else Color("e23a2a")
		for e in [[1.22, ENCRE], [1.0, c]]:
			var pts := PackedVector2Array()
			for i in 28:
				var a := TAU * i / 28.0
				pts.append(p + Vector2(0, 2) + Vector2(18.0 * sin(a) * pow(absf(sin(a / 2)), 1.3), -20.0 * cos(a)) * e[0])
			t.draw_colored_polygon(pts, e[1])
		t.draw_circle(p + Vector2(-5, 9), 3.4, Color(1, 1, 1, 0.75))
	_mot(p + Vector2(-32, 11), s, 32, false, true)

func invite(q: Node3D) -> void:
	_invite = q
	_t_invite = Time.get_ticks_msec()

func dire(s: String, duree: float) -> void:
	texte_centre.text = s
	_t_msg = duree

func eclat(titre_: String, nouveau: bool, n: int, total: int) -> void:
	bandeau.text = titre_
	bandeau2.text = "Éclat de couleur  %d / %d" % [n, total] if nouveau else "Déjà trouvé"
	for b in [bandeau, bandeau2]:
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(b, "modulate:a", 1.0, 0.25)
		tw.tween_interval(2.4)
		tw.tween_property(b, "modulate:a", 0.0, 0.5)

func rideau(but: float, duree: float) -> void:
	voile.visible = true
	voile.material.set_shader_parameter("rapport", tableau.size.x / tableau.size.y)
	var tw := create_tween()
	tw.tween_method(func(x): voile.material.set_shader_parameter("couvre", x), 1.0 - but, but, duree).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if but == 0.0: voile.visible = false

# --- dialogues
func dialogue(s: String) -> void:
	_pages = Array(s.split("\n"))
	monde.heros.controle = false
	boite.visible = true
	_page()

func _page() -> void:
	boite_texte.text = _pages.pop_front()
	boite_texte.visible_characters = 0
	_lettres = 0.0
	boite_suite.text = " "

func _suite() -> void:
	if boite_texte.visible_characters >= 0 and boite_texte.visible_characters < boite_texte.text.length():
		_lettres = 9999.0
		return
	Jeu.son("menu")
	if _pages.size() > 0:
		_page()
		return
	boite.visible = false
	await get_tree().create_timer(0.12).timeout
	monde.heros.controle = true

func _process(dt: float) -> void:
	_bat = move_toward(_bat, 0.0, dt * 4.0)
	_t_msg = maxf(0.0, _t_msg - dt)
	texte_centre.modulate.a = clampf(_t_msg * 3.0, 0.0, 1.0)
	if monde and monde.lieu:
		var p: Vector3 = monde.cam.oeil.global_position
		eau.visible = monde.eau_a(p) > p.y
	tableau.queue_redraw()
	if boite.visible:
		_lettres += dt * 55.0
		var n := boite_texte.text.length()
		var fini := _lettres >= n
		boite_texte.visible_characters = -1 if fini else int(_lettres)
		boite_suite.text = Jeu.touche("saut") + (" : suite" if _pages.size() > 0 else " : fermer") if fini else " "

func _input(e: InputEvent) -> void:
	if e.is_echo(): return
	if _titre_ouvert:
		if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed():
			get_viewport().set_input_as_handled()
			_fermer_titre()
		return
	if boite.visible:
		if e.is_action_pressed("saut") or e.is_action_pressed("parler") or e.is_action_pressed("coup"):
			get_viewport().set_input_as_handled()
			_suite()
		return
	if e.is_action_pressed("pause") and not monde.occupe:
		get_viewport().set_input_as_handled()
		if menu.visible: fermer_menu()
		else: ouvrir_menu()
	elif e is InputEventMouseButton and e.pressed and not menu.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and not Jeu.essais and is_inside_tree() and not _titre_ouvert and not menu.visible and not boite.visible:
		ouvrir_menu()

# --- la pause
func _bouton(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(520, 46)
	b.add_theme_font_size_override("font_size", 23)
	for e in [["normal", Color("ecd9b4"), ENCRE], ["hover", Color("f2c233"), ENCRE], ["focus", Color("f2c233"), Color("a82c1e")], ["pressed", Color("e0a92e"), ENCRE]]:
		b.add_theme_stylebox_override(e[0], _style(e[1], e[2], 3, 6))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, ENCRE)
	b.pressed.connect(func(): Jeu.son("menu"); f.call())
	menu_boutons.add_child(b)
	return b

func ouvrir_menu() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.visible = true
	_remplir(0)

func fermer_menu() -> void:
	menu.visible = false
	get_tree().paused = false
	Jeu.sauver()
	if not Jeu.manette: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	monde.heros.controle = false                    # (le bouton qui ferme ne doit pas faire sauter)
	await get_tree().create_timer(0.12).timeout
	if not monde.occupe: monde.heros.controle = true

func _remplir(ou: int) -> void:
	for c in menu_boutons.get_children():
		menu_boutons.remove_child(c)
		c.queue_free()
	var r: Dictionary = Jeu.reglages
	var t := _etiquette(menu_boutons, 32, Color("a82c1e"), 0)
	t.text = "Pause  -  %s" % monde.infos["titre"]
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := [
		_bouton("Reprendre", fermer_menu),
		_bouton("Vitesse de la caméra : %d %%" % roundi(r["sensibilite"] * 100), func(): r["sensibilite"] = 0.5 if r["sensibilite"] >= 2.0 else r["sensibilite"] + 0.25; _remplir(1)),
		_bouton("Caméra haut / bas : %s" % ("inversée" if r["inverse_y"] else "normale"), func(): r["inverse_y"] = not r["inverse_y"]; _remplir(2)),
		_bouton("Musique : %d %%" % roundi(r["musique"] * 100), func(): r["musique"] = 0.0 if r["musique"] > 0.95 else minf(1.0, r["musique"] + 0.1); Jeu.regler_musique(); _remplir(3)),
		_bouton("Plein écran : %s" % ("oui" if get_window().mode == Window.MODE_FULLSCREEN else "non"), func():
			get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			_remplir(4)),
		_bouton("Recommencer ce lieu" if monde.nom == "jardin" else "Retourner au jardin", func(): fermer_menu(); monde.aller("jardin")),
		_bouton("Effacer la partie", func(): _confirmer()),
		_bouton("Quitter le jeu", func(): Jeu.sauver(); get_tree().quit()),
	]
	b[ou].grab_focus()
	var a := _etiquette(menu_boutons, 17, Color("5a4a48"), 0)
	a.text = _aide()
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _confirmer() -> void:
	for c in menu_boutons.get_children():
		menu_boutons.remove_child(c)
		c.queue_free()
	var t := _etiquette(menu_boutons, 28, Color("a82c1e"), 0)
	t.text = "Effacer tous les éclats trouvés ?"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bouton("Non, garder ma partie", func(): _remplir(6)).grab_focus()
	_bouton("Oui, tout effacer", func(): Jeu.effacer(); fermer_menu(); monde.aller("jardin"))

func _aide() -> String:
	if Jeu.manette:
		return "A : saut     X ou B : pinceau (plongeon en courant)     LB ou LT : s'accroupir, attaque au sol en l'air\nstick droit : caméra     RB : caméra derrière     Y : parler"
	return "ZQSD ou flèches : courir     Espace : saut     clic gauche ou J : pinceau (plongeon en courant)\nMaj : s'accroupir, attaque au sol en l'air     souris : caméra     R : caméra derrière     E : parler"

# --- l'écran titre
func titre() -> void:
	_titre_ouvert = true
	monde.heros.controle = false
	ecran_titre = Control.new()
	ecran_titre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ecran_titre)
	for d in [["Le Monde sans Couleurs", 82, PRESET_HAUT, 90, Color("ffe28a"), 22], ["prototype", 26, PRESET_HAUT, 200, PAPIER, 10],
			["Appuie sur une touche", 34, PRESET_BAS, -170, PAPIER, 12], [_aide(), 19, PRESET_BAS, -100, PAPIER, 8]]:
		var l := _etiquette(ecran_titre, d[1], d[4], d[5])
		l.text = d[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(d[2])
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.offset_top = d[3]

const PRESET_HAUT := Control.PRESET_CENTER_TOP
const PRESET_BAS := Control.PRESET_CENTER_BOTTOM

func _fermer_titre() -> void:
	_titre_ouvert = false
	ecran_titre.queue_free()
	Jeu.son("miroir")
	if not Jeu.manette: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().create_timer(0.15).timeout
	monde.heros.controle = true
