extends CanvasLayer
# L'affichage : palette de vie, compteurs, dialogues, titre, pause, changement de lieu.

const ENCRE := Color("20182c")
const PAPIER := Color("f7ecd6")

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
var boite_nom: Label
var nom_fond: PanelContainer
var bandes: Array[ColorRect] = []
var feuille: ColorRect              # une page de papier, ou le Blanc
var feuille_texte: Label
var _pages := []
signal dialogue_fini
var _lettres := 0.0
var _t_msg := 0.0
var _invite: Node3D
var _verbe := "parler"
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
	for i in 2:                                   # les bandes des scènes
		var b := ColorRect.new()
		b.color = ENCRE
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		bandes.append(b)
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
	texte_centre.custom_minimum_size.x = 960                            # (les longs messages passent à la ligne)
	texte_centre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte_centre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	texte_centre.offset_top = 128
	texte_centre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau = _etiquette(self, 54, Color("ffe28a"), 14)
	bandeau.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bandeau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau.offset_top = -205
	bandeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bandeau2 = _etiquette(self, 30)
	bandeau2.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bandeau2.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau2.offset_top = -128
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
	boite_nom = _etiquette(v, 21, Color("a82c1e"), 0)
	boite_texte = _etiquette(v, 26, ENCRE, 0)
	boite_texte.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
	boite_texte.add_theme_font_size_override("font_size", 31)
	boite_texte.custom_minimum_size = Vector2(860, 92)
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
	feuille = ColorRect.new()
	feuille.set_anchors_preset(Control.PRESET_FULL_RECT)
	feuille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	feuille.color = Color("f6eedd")
	feuille.visible = false
	add_child(feuille)
	feuille_texte = _etiquette(feuille, 44, ENCRE, 0)
	feuille_texte.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
	feuille_texte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 170)
	feuille_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feuille_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feuille_texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Jeu.message.connect(dire)
	Jeu.compte_change.connect(func(): _bat = 1.0)
	for a in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = a[1]
		e.device = -1
		InputMap.action_add_event(a[0], e)

# --- la vie (des points d'ocre sur une planchette), les pots de peinture et le pinceau
func _boite(p: Vector2, d: Vector2, c: Color, r := 8) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	tableau.draw_style_box(b, Rect2(p, d))

func _vie_et_pots(t: Control) -> void:
	var h: Heros = monde.heros
	var np := h.vie_pleine()
	var k := 1.0 + 0.10 * _bat
	_boite(Vector2(20, 18), Vector2(28 + np * 33, 50), ENCRE, 25)
	_boite(Vector2(25, 23), Vector2(18 + np * 33, 40), Color("d9a56c"), 20)
	for i in np:
		var p := Vector2(51 + i * 33, 43)
		t.draw_circle(p, 13.5 * (k if i == h.vie - 1 else 1.0), ENCRE, true, -1, true)
		t.draw_circle(p, 10.5 * (k if i == h.vie - 1 else 1.0), Color("f7ecd6"), true, -1, true)
		if i < h.vie:
			t.draw_circle(p, 10.5 * (k if i == h.vie - 1 else 1.0), Color("e2762e") if h.vie > 1 or Time.get_ticks_msec() % 600 < 380 else Color("e23a2a"), true, -1, true)
			t.draw_circle(p + Vector2(-3, -4), 3, Color(1, 1, 1, 0.65), true, -1, true)
		elif i == h.vie and h.forces > 0:                # les quarts déjà ramassés
			var q := PackedVector2Array([p])
			for j in 13: q.append(p + Vector2(0, -10.5).rotated(TAU * h.forces / 4.0 * j / 12.0))
			t.draw_colored_polygon(q, Color("eba468"))
	var miens: Array = Jeu.pots_a_soi()
	var sert: Dictionary = Jeu.MELANGES.get(h.couleur, {})
	var x := 26.0
	for pot in miens:
		var plein: float = clampf(float(Jeu.partie["pots"][pot]) / Jeu.pot_plein(), 0.0, 1.0)
		var o := Vector2(x, 78.0 - (3.0 if sert.has(pot) else 0.0))
		var c: Color = Histoire.TEINTES[pot]
		if sert.has(pot): _boite(o - Vector2(4, 4), Vector2(44, 56), PAPIER, 13)
		_boite(o, Vector2(36, 48), ENCRE, 10)
		_boite(o + Vector2(4, 8), Vector2(28, 36), Color("eef3ee"), 6)
		if plein > 0.02: _boite(o + Vector2(4, 8 + 36.0 * (1.0 - plein)), Vector2(28, 36.0 * plein), c, mini(6, int(18.0 * plein)))
		_boite(o + Vector2(3, -3), Vector2(30, 9), ENCRE, 4)
		_boite(o + Vector2(6, -1), Vector2(24, 5), c.darkened(0.12), 2)
		t.draw_line(o + Vector2(10, 14), o + Vector2(10, 32), Color(1, 1, 1, 0.55), 3.0, true)
		x += 46.0
	# le pinceau, trempé dans la couleur choisie
	var q := Vector2(x + 16, 112)
	t.draw_line(q + Vector2(28, -28), q, ENCRE, 12, true)
	t.draw_line(q + Vector2(27, -27), q + Vector2(3, -3), Color("c98a52"), 6, true)
	for e in [[15.0, ENCRE], [11.0, h.couleur_vive()]]: t.draw_colored_polygon(PackedVector2Array(range(20).map(func(i): return q + Vector2(cos(TAU * i / 20), sin(TAU * i / 20)) * e[0] * (1.45 if i == 7 or i == 8 else 1.0))), e[1])
	if Jeu.couleurs_a_soi().size() > 1: _mot(q + Vector2(24, 14), Jeu.touche("couleur"), 16)

# --- les compteurs
func _dessine() -> void:
	if monde == null or _titre_ouvert or monde.histoire == null or monde.histoire.scene: return
	var t := tableau
	_vie_et_pots(t)
	var l := t.size.x
	var n: int = Jeu.nombre("eclats", monde.nom)
	if int(monde.infos["eclats"]) > 0 and Jeu.fait("nuit"): _compte(Vector2(l - 58, 52), "%d / %d" % [n, int(monde.infos["eclats"])], "eclat")
	for i in Jeu.PIGMENTS.size():                    # les pigments retrouvés
		if not Jeu.fait("nuit"): break
		var q := Vector2(l / 2 + (i - 2) * 34, 34)
		t.draw_circle(q, 13, ENCRE, true, -1, true)
		t.draw_circle(q, 9.5, Histoire.TEINTES[Jeu.PIGMENTS[i]] if Jeu.pigment(Jeu.PIGMENTS[i]) else Color("cfc4ae"), true, -1, true)
	_compte(Vector2(l - 58, 108), str(int(Jeu.partie["bocal"])), "bocal")
	if monde.vermillons > 0: _compte(Vector2(l - 58, 162), "%d / 8" % monde.vermillons, "vermillon")
	if is_instance_valid(_invite) and Time.get_ticks_msec() - _t_invite < 120 and not boite.visible:
		var p3: Vector3 = _invite.global_position + Vector3.UP * 2.45
		if not monde.cam.oeil.is_position_behind(p3):
			var p: Vector2 = monde.cam.oeil.unproject_position(p3)
			_mot(p, Jeu.touche("parler") + " : " + _verbe, 24, true)

	elif Time.get_ticks_msec() - _t_mur < 120 and not boite.visible and not monde.occupe:
		var p3 := _mur + Vector3.UP * 1.3
		if not monde.cam.oeil.is_position_behind(p3): _mot(monde.cam.oeil.unproject_position(p3), Jeu.touche("peindre") + " : " + _mur_texte, 22, true)

var _mur := Vector3.ZERO
var _t_mur := -1000
var _mur_texte := ""
func invite_mur(p: Vector3, texte := "repeindre la maison") -> void:
	_mur = p
	_mur_texte = texte
	_t_mur = Time.get_ticks_msec()

func _mot(p: Vector2, s: String, taille: int, centre := false, droite := false) -> void:
	var f := preload("res://assets/polices/grandstander-latin-700-normal.woff2")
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
	elif icone == "bocal":                             # les gouttes en trop, gardées dans un bocal
		for e in [[Vector2(-19, -17), Vector2(38, 42), ENCRE], [Vector2(-15, -13), Vector2(30, 34), Color("dff0ee")], [Vector2(-15, 1), Vector2(30, 20), Color("cfc6b4")], [Vector2(-14, -25), Vector2(28, 10), ENCRE], [Vector2(-11, -23), Vector2(22, 6), Color("c98a52")]]:
			var b := StyleBoxFlat.new()
			b.bg_color = e[2]; b.set_corner_radius_all(9 if e[1].y > 15 else 3)
			t.draw_style_box(b, Rect2(p + e[0], e[1]))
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

func invite_active() -> bool: return is_instance_valid(_invite) and Time.get_ticks_msec() - _t_invite < 120
func invite(q: Node3D, verbe := "parler") -> void:
	_verbe = verbe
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

func montre_croquis(i: int) -> void:                 # la page trouvée, en grand, un instant
	bandeau.text = ObjetsB.CROQUIS[i][0]
	bandeau2.text = "Croquis perdu  %d / %d" % [ObjetsB.croquis_trouves(), ObjetsB.CROQUIS.size()]
	var p := TextureRect.new()
	p.texture = load("res://assets/croquis/c_%d.png" % i)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.custom_minimum_size = Vector2(300, 388)
	p.size = p.custom_minimum_size
	p.pivot_offset = p.size / 2
	p.position = Vector2(tableau.size.x / 2 - 150, tableau.size.y * 0.42 - 194)
	p.rotation = -0.05
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tableau.add_child(p)
	p.scale = Vector2.ONE * 0.05
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
	for b in [bandeau, bandeau2]:
		b.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(b, "modulate:a", 1.0, 0.25)
		t.tween_interval(2.6)
		t.tween_property(b, "modulate:a", 0.0, 0.4)

func rideau(but: float, duree: float) -> void:
	voile.visible = true
	voile.material.set_shader_parameter("rapport", tableau.size.x / tableau.size.y)
	var tw := create_tween()
	tw.tween_method(func(x): voile.material.set_shader_parameter("couvre", x), 1.0 - but, but, duree).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if but == 0.0: voile.visible = false

# --- les scènes : bandes noires, pages de papier, le Blanc
func cinema(oui: bool) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(bandes[0], "offset_bottom", 74.0 if oui else 0.0, 0.5)
	tw.tween_property(bandes[1], "offset_top", -74.0 if oui else 0.0, 0.5)

func blanc(a: float, d: float) -> void:
	feuille.visible = true
	feuille_texte.text = ""
	feuille.modulate.a = 1.0 - a
	var tw := create_tween()
	tw.tween_property(feuille, "modulate:a", a, 0.05 if Jeu.vite else d)
	await tw.finished
	feuille.visible = a > 0.0

func cartes(textes: Array, ferme := false) -> void:
	feuille.visible = true
	feuille.modulate.a = 1.0
	for s in textes:
		feuille_texte.text = s
		feuille_texte.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(feuille_texte, "modulate:a", 1.0, 0.05 if Jeu.vite else 0.7)
		await tw.finished
		_passe = false
		var reste: float = 0.05 if Jeu.vite else (3.0 if auto > 0.0 else 1.2 + s.length() * 0.052)
		while reste > 0.0 and not _passe:
			await get_tree().process_frame
			reste -= get_process_delta_time()
		tw = create_tween()
		tw.tween_property(feuille_texte, "modulate:a", 0.0, 0.05 if Jeu.vite else 0.4)
		await tw.finished
	feuille_texte.text = ""
	if ferme or monde.occupe or voile.visible: feuille.visible = false
	elif not Jeu.fait("accueil"):
		voile.material.set_shader_parameter("couvre", 1.0)
		voile.visible = true
		feuille.visible = false

func banniere(s: String, c: Color) -> void:
	bandeau.text = s
	bandeau2.text = "revient dans le monde !"
	for b in [bandeau, bandeau2]:
		var tw := create_tween()
		tw.tween_property(b, "modulate:a", 1.0, 0.3)
		tw.tween_interval(3.0)
		tw.tween_property(b, "modulate:a", 0.0, 0.5)
	bandeau.add_theme_color_override("font_color", c.lightened(0.35))

# --- dialogues : une liste de [qui parle, texte]
var _passe := false
var _choisit := false               # une question attend sa réponse
var _reponse := 0
var _attente := 0.0
var auto := 0.0                    # la démonstration filmée tourne les pages toute seule
var dialogues := 0                 # (compté pour les essais)
func dialogue(pages: Array) -> void:
	dialogues += 1
	_pages = pages.duplicate()
	monde.heros.controle = false
	boite.visible = true
	_page()
	await dialogue_fini
	if not monde.histoire.scene: monde.heros.controle = true

func choix(qui: String, question: String, reponses: Array) -> int:      # une question, et deux ou trois réponses : on choisit au bouton ou au stick
	if Jeu.vite and Jeu.passe_dialogues: dialogues += 1; return int(Jeu.reponse)
	dialogues += 1
	monde.heros.controle = false
	_pages = []
	boite.visible = true
	_pages = [[qui, question]]
	_page()
	_choisit = true
	_reponse = 0
	var l := VBoxContainer.new()
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	l.add_theme_constant_override("separation", 10)
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fini := [-1]
	var bs := []
	for i in reponses.size():
		var b := _bouton(reponses[i], func(): fini[0] = i, l)
		b.focus_entered.connect(func(): _reponse = i)
		bs.append(b)
	await get_tree().create_timer(0.35).timeout
	bs[0].grab_focus()
	while fini[0] < 0: await get_tree().process_frame
	l.queue_free()
	boite.visible = false
	_choisit = false
	if not Jeu.manette: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().create_timer(0.12).timeout
	if not monde.histoire.scene: monde.heros.controle = true
	return fini[0]

func _qui(q: String) -> Corps:
	if q == "plume": return monde.plume.corps
	for x in monde.lieu.get_children(): if x is Objets.Pantin and x.qui == q: return x.corps
	return null

func _page() -> void:
	var p: Array = _pages.pop_front()
	boite_nom.text = Histoire.NOMS.get(p[0], "")
	boite_nom.visible = p[0] != ""
	boite_texte.text = p[1]
	boite_texte.visible_characters = 0
	_lettres = 0.0
	boite_suite.text = " "
	var c := _qui(p[0])
	if c: c.parle = p[1].length() / 48.0
	if p[0] != "": Jeu.son("parle", {"plume": 1.7, "garance": 0.85, "miel": 1.45, "enfant": 1.5, "safran": 0.75}.get(p[0], 1.0))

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
	dialogue_fini.emit()

func _process(dt: float) -> void:
	_bat = move_toward(_bat, 0.0, dt * 4.0)
	_t_msg = maxf(0.0, _t_msg - dt)
	texte_centre.modulate.a = clampf(_t_msg * 3.0, 0.0, 1.0)
	if monde and monde.lieu:
		var p: Vector3 = monde.cam.oeil.global_position
		eau.visible = monde.eau_a(p) > p.y
	tableau.queue_redraw()
	if boite.visible:
		if Jeu.vite and Jeu.passe_dialogues: _lettres = 9999.0
		_lettres += dt * 48.0
		var n := boite_texte.text.length()
		var fini := _lettres >= n
		boite_texte.visible_characters = -1 if fini else int(_lettres)
		boite_suite.text = " " if _choisit or not fini else Jeu.touche("saut") + (" : suite" if _pages.size() > 0 else " : fermer")
		if _choisit: return
		if fini and auto > 0.0 or Jeu.vite and Jeu.passe_dialogues:
			_attente += dt
			if _attente > (auto if auto > 0.0 else 0.02): _attente = 0.0; _suite()

func _input(e: InputEvent) -> void:
	if e.is_echo(): return
	if _titre_ouvert:
		if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed():
			get_viewport().set_input_as_handled()
			_fermer_titre()
		return
	if feuille.visible and (e.is_action_pressed("saut") or e.is_action_pressed("parler") or e.is_action_pressed("coup")): _passe = true
	if boite.visible and not _choisit:
		if e.is_action_pressed("saut") or e.is_action_pressed("parler") or e.is_action_pressed("coup"):
			get_viewport().set_input_as_handled()
			_suite()
		return
	if e.is_action_pressed("pause") and not monde.occupe and not monde.histoire.scene:
		get_viewport().set_input_as_handled()
		if menu.visible: fermer_menu()
		else: ouvrir_menu()
	elif e is InputEventMouseButton and e.pressed and not menu.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT and not Jeu.essais and is_inside_tree() and not _titre_ouvert and not menu.visible and not boite.visible and monde.histoire and not monde.histoire.scene:
		ouvrir_menu()

# --- la pause
func _bouton(s: String, f: Callable, ou: Node = null) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(520, 46)
	b.add_theme_font_size_override("font_size", 23)
	for e in [["normal", Color("ecd9b4"), ENCRE], ["hover", Color("f2c233"), ENCRE], ["focus", Color("f2c233"), Color("a82c1e")], ["pressed", Color("e0a92e"), ENCRE]]:
		b.add_theme_stylebox_override(e[0], _style(e[1], e[2], 3, 6))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, ENCRE)
	b.pressed.connect(func(): Jeu.son("menu"); f.call())
	(ou if ou else menu_boutons).add_child(b)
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
	var o := _etiquette(menu_boutons, 26, ENCRE, 0)
	o.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
	o.text = monde.histoire.objectif()
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := [
		_bouton("Reprendre", fermer_menu),
		_bouton("Vitesse de la caméra : %d %%" % roundi(r["sensibilite"] * 100), func(): r["sensibilite"] = 0.5 if r["sensibilite"] >= 2.0 else r["sensibilite"] + 0.25; _remplir(1)),
		_bouton("Caméra haut / bas : %s" % ("inversée" if r["inverse_y"] else "normale"), func(): r["inverse_y"] = not r["inverse_y"]; _remplir(2)),
		_bouton("Musique : %d %%" % roundi(r["musique"] * 100), func(): r["musique"] = 0.0 if r["musique"] > 0.95 else minf(1.0, r["musique"] + 0.1); Jeu.regler_musique(); _remplir(3)),
		_bouton("Plein écran : %s" % ("oui" if get_window().mode == Window.MODE_FULLSCREEN else "non"), func():
			get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			_remplir(4)),
		_bouton("Dessin : %s" % ("complet" if r["dessin"] > 0.5 else "léger (si le jeu rame)"), func(): r["dessin"] = 0.0 if r["dessin"] > 0.5 else 1.0; monde.dessin(); _remplir(5)),
		_bouton("Recommencer ce lieu" if monde.nom in ["jardin", "bourg"] else "Retourner au bourg", func(): fermer_menu(); monde.aller(monde.nom if monde.nom in ["jardin", "bourg"] else "bourg")),
		_bouton("Effacer la partie", func(): _confirmer()),
		_bouton("Quitter le jeu", func(): Jeu.sauver(); get_tree().quit()),
	]
	b[ou].grab_focus()
	var a := _etiquette(menu_boutons, 17, Color("5a4a48"), 0)
	a.text = _aide()
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# --- la boutique de Mimosa : ce que contient le bocal sert ici, et à rien d'autre
const ETAL := [["palette", "Un point de vie de plus", 40, 2], ["pot", "Des pots plus grands", 45, 2], ["brosse", "Une brosse large : la traînée double", 50, 1],
	["beret:2f5fb8", "Béret de minuit", 15, 1], ["beret:4f8f3a", "Béret des bois", 15, 1], ["beret:3a3540", "Béret d'encre", 15, 1],
	["blouse:7a4fb0", "Blouse de théâtre", 25, 1], ["blouse:e08a2c", "Blouse de carnaval", 25, 1]]
func ouvrir_boutique() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.visible = true
	_etaler(0)

func _etaler(ou: int) -> void:
	for c in menu_boutons.get_children():
		menu_boutons.remove_child(c)
		c.queue_free()
	var t := _etiquette(menu_boutons, 32, Color("a82c1e"), 0)
	t.text = "Chez Mimosa  -  ton bocal : %d gouttes" % int(Jeu.partie["bocal"])
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := []
	for i in ETAL.size():
		var x: Array = ETAL[i]
		var n := int(Jeu.partie["achats"].get(x[0], 0))
		var prix: int = x[2] * (n + 1)
		var suite := "%d gouttes" % prix
		var tenue: PackedStringArray = x[0].split(":")
		if n >= x[3]: suite = "à toi" if tenue.size() == 1 else ("porté" if Jeu.partie["porte"].get(tenue[0], "") == tenue[1] else "mettre")
		b.append(_bouton("%s   -   %s" % [x[1], suite], func(): acheter(i); _etaler(i)))
	b.append(_bouton("Au revoir, Mimosa !", fermer_menu))
	b[ou].grab_focus()

func acheter(i: int) -> bool:
	var x: Array = ETAL[i]
	var n := int(Jeu.partie["achats"].get(x[0], 0))
	var tenue: PackedStringArray = x[0].split(":")
	if n >= x[3]:                                     # une tenue déjà à soi : on la met ou on l'enlève
		if tenue.size() > 1: Jeu.partie["porte"][tenue[0]] = "" if Jeu.partie["porte"].get(tenue[0], "") == tenue[1] else tenue[1]
	elif int(Jeu.partie["bocal"]) < x[2] * (n + 1):
		Jeu.son("menu", 0.5)
		return false
	else:
		Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) - x[2] * (n + 1)
		Jeu.partie["achats"][x[0]] = n + 1
		if tenue.size() > 1: Jeu.partie["porte"][tenue[0]] = tenue[1]
		if x[0] == "palette": monde.heros.remplir()
		if x[0] == "pot": monde.heros.remplir_pots()
		Jeu.son("vermillon")
	monde.heros.modele.habille()
	Jeu.sauver()
	return true

func _confirmer() -> void:
	for c in menu_boutons.get_children():
		menu_boutons.remove_child(c)
		c.queue_free()
	var t := _etiquette(menu_boutons, 28, Color("a82c1e"), 0)
	t.text = "Recommencer toute l'histoire ?"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bouton("Non, garder ma partie", func(): _remplir(6)).grab_focus()
	_bouton("Oui, tout effacer", func(): Jeu.effacer(); get_tree().paused = false; get_tree().reload_current_scene())

func _aide() -> String:
	if Jeu.manette:
		return "A : saut     X ou B : pinceau (plongeon en courant)     LB ou LT : s'accroupir, attaque au sol en l'air\nRT : peindre     croix : changer de couleur     A tenu en l'air : planer (avec le rouge)\nstick droit : caméra     RB : caméra derrière     clic du stick droit : voir par ses yeux     Y : parler"
	return "ZQSD ou flèches : courir     Espace : saut     clic gauche ou J : pinceau (plongeon en courant)\nMaj : s'accroupir, attaque au sol en l'air     clic droit ou K : peindre     C : changer de couleur\nsouris : caméra     R : caméra derrière     V : voir par ses yeux     E : parler     Espace tenu en l'air : planer (avec le rouge)"

# --- l'écran titre
func titre() -> void:
	_titre_ouvert = true
	monde.heros.controle = false
	ecran_titre = Control.new()
	ecran_titre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ecran_titre)
	for d in [["Le Monde sans Couleurs", 82, PRESET_HAUT, 90, Color("ffe28a"), 22], ["chapitres 1 à 4", 28, PRESET_HAUT, 200, PAPIER, 10],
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
	if Jeu.essais:
		monde.heros.controle = true
		return
	if Jeu.fait("nuit") and not Jeu.fait("plume"):          # (partie quittée en pleine scène)
		Jeu.faire("plume")
		monde.plume.visible = true
	if not Jeu.fait("accueil"): await monde.histoire.ouverture()
	elif monde.nom == "bourg" and not Jeu.fait("bourg") and Jeu.fait("nuit"): await monde.histoire.arrivee_bourg()
	monde.heros.controle = true
