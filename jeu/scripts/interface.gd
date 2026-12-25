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
var nuit: ColorRect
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
var menus: Menus
var loupe: Loupe
var reperes: Reperes              # (F5 : les codes du manuel, la position, la cadence)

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
	get_tree().node_added.connect(func(n: Node):          # les menus et les messages perdent aussi leurs couleurs (une fois posée la matière qu'ils ont peut-être à eux)
		if not n is CanvasItem: return
		var i := n.get_instance_id()
		(func():
			var x = instance_from_id(i)
			if x: Papeterie.filtrer(x)).call_deferred())
	menus = Menus.new()
	menus.ui = self
	menus.monde = monde
	add_child(menus)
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
	loupe = Loupe.new()
	loupe.monde = monde
	add_child(loupe)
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
	reperes = Reperes.new(monde)
	add_child(reperes)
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
	nuit = ColorRect.new()                                # derrière la page : la nuit (violette, quand on a le violet)
	nuit.set_anchors_preset(Control.PRESET_FULL_RECT)
	nuit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nuit.visible = false
	add_child(nuit)
	menu = PanelContainer.new()
	menu.visibility_changed.connect(func(): nuit.visible = menu.visible)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_boutons = VBoxContainer.new()
	menu_boutons.add_theme_constant_override("separation", 7)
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
	var pas := 33.0
	_boite(Vector2(20, 18), Vector2(28 + np * pas, 50), ENCRE, 25)
	_boite(Vector2(25, 23), Vector2(18 + np * pas, 40), Color("d9a56c"), 20)
	for i in np:
		var p := Vector2(51 + i * pas, 43)
		var c := Color("e2762e")
		t.draw_circle(p, 13.5 * (k if i == h.vie - 1 else 1.0), ENCRE, true, -1, true)
		t.draw_circle(p, 10.5 * (k if i == h.vie - 1 else 1.0), Color("f7ecd6"), true, -1, true)
		if i == h.vie and h.quarts > 0:                       # les quarts rendus par les gouttes : une part de plus à chacune
			var part := PackedVector2Array([p])
			for j in 6 * h.quarts + 1: part.append(p + Vector2(0, -10.5).rotated(TAU * j / 24.0))
			t.draw_colored_polygon(part, c)
			for j in h.quarts + 1: t.draw_line(p, p + Vector2(0, -10.5).rotated(TAU * j / 4.0), ENCRE, 1.8, true)
		if i < h.vie:
			t.draw_circle(p, 10.5 * (k if i == h.vie - 1 else 1.0), c if h.vie > 1 or Time.get_ticks_msec() % 600 < 380 else Color("e23a2a"), true, -1, true)
			t.draw_circle(p + Vector2(-3, -4), 3, Color(1, 1, 1, 0.65), true, -1, true)
	# les bocaux, tous sur la même ligne : ils grandissent pour de vrai (un trait par goutte) ; ceux qui servent à la couleur choisie ont un contour clair
	var hb := 1.75 * Jeu.pot_plein() + 9.0               # (30 au début, 72 à la fin)
	var miens: Array = Jeu.pots_a_soi()
	var sert: Dictionary = Jeu.MELANGES.get(h.couleur, {})
	for i in miens.size():
		var pot: String = miens[i]
		var plein: float = clampf(float(Jeu.partie["pots"][pot]) / Jeu.pot_plein(), 0.0, 1.0)
		var o := Vector2(28.0 + 48.0 * i, 80.0)
		var c: Color = Histoire.TEINTES[pot]
		var e := 0.0                                      # ce qu'on vient de renverser : la place vide clignote, le temps qu'on le ramasse
		if _renverse.has(pot): e = maxf(0.0, 1.0 - (Time.get_ticks_msec() - _renverse[pot][1]) / 1400.0)
		o.x += sin(e * 40.0) * 3.0 * e
		if sert.has(pot): _boite(o - Vector2(4, 8), Vector2(44, hb + 24), PAPIER, 14)
		_boite(o, Vector2(36, hb + 12), ENCRE, 10)
		_boite(o + Vector2(4, 8), Vector2(28, hb), Color("eef3ee"), 6)
		if e > 0.0: _boite(o + Vector2(4, 8 + hb * (1.0 - minf(1.0, plein + _renverse[pot][0] / Jeu.pot_plein()))), Vector2(28, hb * minf(plein + _renverse[pot][0] / Jeu.pot_plein(), 1.0)), Color(c.lightened(0.45), e), 6)
		if plein > 0.02: _boite(o + Vector2(4, 8 + hb * (1.0 - plein)), Vector2(28, hb * plein), c, mini(6, int(0.5 * hb * plein)))
		for j in range(1, int(Jeu.pot_plein() / 3.0)):
			var y := 8.0 + hb * (1.0 - 3.0 * j / Jeu.pot_plein())
			t.draw_line(o + Vector2(24, y), o + Vector2(32, y), Color(ENCRE, 0.45), 1.6, true)
		_boite(o + Vector2(3, -4), Vector2(30, 10), ENCRE, 4)
		_boite(o + Vector2(6, -1.5), Vector2(24, 5), c.darkened(0.12), 2)
		t.draw_line(o + Vector2(10, 14), o + Vector2(10, hb - 2), Color(1, 1, 1, 0.55), 3.0, true)
	if Jeu.fait("nuit") or not miens.is_empty(): _roue(t, Vector2(80, 166 + hb if not miens.is_empty() else 142), h.couleur, h.couleur_vive())

var _renverse := {}                                      # bocal -> [ce qui est tombé, quand]
func bocal_renverse(pot: String, q: float) -> void: _renverse[pot] = [q, Time.get_ticks_msec()]

# la palette : trois couleurs primaires, et entre deux, leur mélange. Un « ? » bat quand on a les deux couleurs, mais pas encore la recette
func _roue(t: Control, c: Vector2, choisie: String, vive: Color) -> void:
	var s := Time.get_ticks_msec() * 0.001
	var ou := func(i: int, r := 38.0) -> Vector2: return c + Vector2(0, -r).rotated(TAU * i / 6.0)
	t.draw_circle(c, 56, ENCRE, true, -1, true)
	t.draw_circle(c, 51, Color("d9a56c"), true, -1, true)
	t.draw_circle(c, 47, Color("e3b47c"), true, -1, true)
	for i in 6:                                          # les traits de crayon : qui se mélange avec qui
		if i % 2: t.draw_line(ou.call(i - 1), ou.call(i + 1), Color(ENCRE, 0.28), 3.0, true)
	for i in 6:
		var k: String = Jeu.ROUE[i]
		var r := 13.0 if i % 2 == 0 else 10.5
		var p: Vector2 = ou.call(i)
		if k == choisie: r += 2.5; t.draw_circle(p, r + 5.5, PAPIER, true, -1, true)
		t.draw_circle(p, r + 3.0, ENCRE, true, -1, true)
		if Jeu.couleurs_a_soi().has(k):
			t.draw_circle(p, r, Objets.Goutte.TEINTES[k], true, -1, true)
			t.draw_circle(p + Vector2(-0.3, -0.4) * r, r * 0.26, Color(1, 1, 1, 0.7), true, -1, true)
		elif Jeu.pressent(k):
			t.draw_circle(p, r, Color("fff6dd").lerp(Objets.Goutte.TEINTES[k], 0.12 + 0.12 * sin(s * 4.0)), true, -1, true)
			_mot(p + Vector2(0, 7), "?", int(19 + 2.5 * sin(s * 4.0)), true)
		else: t.draw_circle(p, r, Color("cabda4"), true, -1, true)
	if Jeu.fait("couleur_juste"):                         # la couleur juste : un anneau des six couleurs, au milieu
		t.draw_circle(c, 23.5 if choisie == "ocre" else 21.0, PAPIER if choisie == "ocre" else ENCRE, true, -1, true)
		for i in 6: t.draw_arc(c, 17.5, TAU * (i - 0.5) / 6.0 - PI / 2, TAU * (i + 0.55) / 6.0 - PI / 2, 8, Objets.Goutte.TEINTES[Jeu.ROUE[i]], 5.0, true)
	if Jeu.geste("eau"):                                  # l'eau claire : une goutte, au bord de la palette
		var p := c + Vector2(56, -20)
		var r := 11.5 if choisie == "eau" else 9.0
		for q in [[3.0, PAPIER if choisie == "eau" else ENCRE], [0.0, Heros.EAU]]:
			t.draw_circle(p, r + q[0], q[1], true, -1, true)
			t.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.80 - q[0], -r * 0.45), p + Vector2(0, -r * 1.9 - q[0] * 1.4), p + Vector2(r * 0.80 + q[0], -r * 0.45)]), q[1])
		t.draw_circle(p + Vector2(-0.3, 0.1) * r, r * 0.24, Color(1, 1, 1, 0.85), true, -1, true)
	t.draw_circle(c, 15, ENCRE, true, -1, true)            # au milieu, le pinceau trempé dans la couleur choisie
	t.draw_circle(c, 12, vive, true, -1, true)
	t.draw_line(c + Vector2(13, -13), c, ENCRE, 9, true)
	t.draw_line(c + Vector2(12, -12), c + Vector2(2, -2), Color("c98a52"), 4.5, true)
	if Jeu.couleurs_a_soi().size() > 1: _mot(c + Vector2(48, 50), Jeu.touche("couleur"), 16)

# Sépia : les trois couches, empilées ; celle où l'on est ressort
var _t_couche := -9999
func couche(_c: int) -> void: _t_couche = Time.get_ticks_msec()
func _pile_de_couches(t: Control) -> void:
	var ici: int = monde.couches.ici
	var e := maxf(0.0, 1.0 - (Time.get_ticks_msec() - _t_couche) / 420.0)
	var c := Vector2(196, 206)
	var a_soi: bool = Jeu.fait("don_couches")
	for i in 3:                                          # de l'esquisse (en bas) au blanc (en haut)
		var q := i + 1
		var la := q == ici
		var o := c + Vector2((14.0 + 12.0 * e) if la else 0.0, 26.0 - 26.0 * i)
		var p := PackedVector2Array([o + Vector2(-34, 0), o + Vector2(0, -17), o + Vector2(34, 0), o + Vector2(0, 17)])
		var g := PackedVector2Array(Array(p).map(func(x): return o + (x - o) * Vector2(1.17, 1.26)))
		t.draw_colored_polygon(g, ENCRE)
		t.draw_colored_polygon(p, [Color("e9d9b6"), Color("d8934f"), Color("fbfaf4")][i].darkened(0.0 if la else 0.28))
		if i == 0:
			for k in 3: t.draw_line(o + Vector2(-18 + 9 * k, -4 + 4.5 * k), o + Vector2(-2 + 9 * k, -12 + 4.5 * k), Color(ENCRE, 0.55), 1.8, true)
		if la: _mot(o + Vector2(44, 6), Couches.NOMS[q].to_lower(), 18)
	if a_soi: _mot(c + Vector2(-34, 66), Jeu.touche("gratter") + " : gratter", 16)

# la lumière : les trois verres de la lanterne ; celui qu'on tient est devant
var _t_lumiere := -9999
func lumiere(_v: int) -> void: _t_lumiere = Time.get_ticks_msec()
func signe(t: Control, p: Vector2, bits: int, r: float, c: Color) -> void:      # le signe gravé : triangle, carré, rond
	var l := [1, 2, 4].filter(func(b): return bits & b)
	for i in l.size():
		var o := p + Vector2((i - (l.size() - 1) * 0.5) * r * 2.3, 0)
		match l[i]:
			1: t.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, r * 0.8), o + Vector2(-r, r * 0.8)]), c)
			2: t.draw_rect(Rect2(o - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), c)
			4: t.draw_circle(o, r * 0.92, c, true, -1, true)
func _trois_verres(t: Control) -> void:
	var l: Eclairage = monde.lumiere
	var a_moi: Array = Eclairage.a_soi()
	if a_moi.is_empty(): return
	var e := maxf(0.0, 1.0 - (Time.get_ticks_msec() - _t_lumiere) / 380.0)
	var c := Vector2(202, 190)
	for k in ["rouge", "vert", "bleu"]:
		var b: int = Eclairage.VERRES[k]
		var i: int = [1, 2, 4].find(b)
		var p := c + Vector2(0, -34).rotated(TAU * i / 3.0)
		var la: bool = l.verre == b
		var r := 21.0 + 6.0 * e if la else 15.0
		t.draw_circle(p, r + 4.0, ENCRE, true, -1, true)
		if not Jeu.fait("verre_" + k): t.draw_circle(p, r, Color("cabda4"), true, -1, true); continue
		t.draw_circle(p, r, Eclairage.TEINTES[b] if la else Eclairage.TEINTES[b].darkened(0.42), true, -1, true)
		if la: t.draw_circle(p, r + 2.0, Color("fff6dd"), false, 3.0, true)
		signe(t, p, b, r * 0.42, Color(1, 1, 1, 0.92 if la else 0.45))
	if a_moi.size() > 1: _mot(c + Vector2(-34, 66), Jeu.touche("gratter") + " : changer de verre", 16)

var _t_perle := -9999
func perle_prise() -> void: _t_perle = Time.get_ticks_msec()

# --- les compteurs
func _dessine() -> void:
	if monde == null or _titre_ouvert or menu.visible or monde.histoire == null or monde.histoire.scene: return
	var t := tableau
	_vie_et_pots(t)
	if monde.couches: _pile_de_couches(t)
	if monde.lumiere: _trois_verres(t)
	var l := t.size.x
	var n: int = Jeu.nombre("eclats", monde.region)
	var en_tout: int = monde.eclats_de(monde.region)
	if en_tout > 0 and Jeu.fait("nuit") and (n > 0 or Jeu.pigment("jaune")): _compte(Vector2(l - 58, 52), "%d / %d" % [n, en_tout], "eclat")
	var perles := [0, 0]                                # les perles : ce qu'il y a dans la bourse, et ce lieu
	for q in Jeu.couleurs_a_soi():
		var x: Array = monde.perles_de(monde.infos, monde.region, q)
		perles[0] += x[0]; perles[1] += x[1]
	if Jeu.fait("vu_perle") or int(Jeu.partie["bocal"]) > 0: _compte(Vector2(l - 58, 108), str(int(Jeu.partie["bocal"])), "perle")
	if perles[1] > 0 and not Jeu.veille() and (perles[0] < perles[1] or Time.get_ticks_msec() - _t_perle < 5000): _mot(Vector2(l - 34, 152), "ici : %d / %d" % perles, 19, false, true)
	if monde.heros.wagon and monde.heros.wagon.chrono > 0.0:      # la grande descente de la Mine : le temps qui passe, et le meilleur
		var c := Vector2(l * 0.5, 46)
		var r := float(Jeu.partie.get("descente", 0.0))
		_boite(c - Vector2(92, 26), Vector2(184, 52), ENCRE, 24)
		_boite(c - Vector2(87, 21), Vector2(174, 42), PAPIER, 20)
		_mot(c + Vector2(0, 11), "%.1f" % monde.heros.wagon.chrono, 30, true)
		if r > 0.0: _mot(c + Vector2(0, 48), "meilleur : %.1f" % r, 18, false)
	if is_instance_valid(_duel) and _duel.mode in ["compte", "joue", "fini"]:      # le duel : une barre, deux camps, et le temps
		var c := Vector2(l * 0.5, 44)
		var n0: float = _duel.combien[0]; var n1: float = _duel.combien[1]
		var tous: float = maxf(1.0, _duel.paves.size())
		_boite(c - Vector2(236, 18), Vector2(472, 36), ENCRE, 18)
		_boite(c - Vector2(231, 13), Vector2(462, 26), Color("f3ead6"), 13)
		if n0 > 0.0: _boite(c - Vector2(231, 13), Vector2(maxf(26.0, 462.0 * n0 / tous), 26), monde.heros.couleur_vive(), 13)
		if n1 > 0.0: _boite(Vector2(c.x + 231 - maxf(26.0, 462.0 * n1 / tous), c.y - 13), Vector2(maxf(26.0, 462.0 * n1 / tous), 26), Rival.CHARBON, 13)
		_mot(c + Vector2(-212, 8), str(int(n0)), 22, true); _mot(c + Vector2(212, 8), str(int(n1)), 22, true)
		t.draw_circle(c, 29, ENCRE, true, -1, true); t.draw_circle(c, 25, PAPIER, true, -1, true)
		_mot(c + Vector2(0, 9), str(ceili(_duel.reste)), 26, true)
		for i in 4:                                       # les manches gagnées
			var p := c + Vector2([-262, -288, 262, 288][i], 0)
			t.draw_circle(p, 11, ENCRE, true, -1, true)
			t.draw_circle(p, 7.5, (Color("ffd84a") if i < 2 else Color("8f8a9e")) if _duel.points[0 if i < 2 else 1] > i % 2 else Color("cabda4"), true, -1, true)
	if Engine.get_physics_frames() - _t_coin < 16 and is_instance_valid(_coin) and (Jeu.fait("couleur_juste") or Jeu.fait("vu_coin")):      # un coin oublié : combien il en reste à colorier
		var c := Vector2(l * 0.5, 66)
		var p: float = clampf(_coin.part / _coin.ASSEZ, 0.0, 1.0)
		t.draw_circle(c, 34, ENCRE, true, -1, true)
		t.draw_circle(c, 29, Color("e9e1d2"), true, -1, true)
		for i in 48:
			if i / 48.0 < p: t.draw_arc(c, 23, -PI / 2 + TAU * i / 48.0, -PI / 2 + TAU * (i + 1.15) / 48.0, 3, Color.from_hsv(i / 48.0, 0.62, 1.0), 11.0, true)
		t.draw_circle(c, 15, PAPIER, true, -1, true)
		_mot(c + Vector2(0, 58), "coin oublié" if monde.heros.couleur == "ocre" else "il faut la couleur juste" if Jeu.fait("couleur_juste") else "jaune + bleu + rouge, au même endroit", 19, true)
	if is_instance_valid(_invite) and Engine.get_physics_frames() - _t_invite < 8 and not boite.visible:
		var p3: Vector3 = _invite.invite_en() if _invite.has_method("invite_en") else _invite.global_position + Vector3.UP * 2.45
		if not monde.cam.oeil.is_position_behind(p3):
			var p: Vector2 = monde.cam.oeil.unproject_position(p3)
			_mot(p, Jeu.touche("parler") + " : " + _verbe, 24, true)

	elif Engine.get_process_frames() - _t_geste < 3 and not boite.visible and not monde.occupe:
		if not monde.cam.oeil.is_position_behind(_geste[0]): _mot(monde.cam.oeil.unproject_position(_geste[0]), Jeu.touche(_geste[1]) + " : " + _geste[2], 22, true)
	elif Engine.get_physics_frames() - _t_mur < 8 and not boite.visible and not monde.occupe:
		var p3 := _mur + Vector3.UP * 1.3
		if not monde.cam.oeil.is_position_behind(p3): _mot(monde.cam.oeil.unproject_position(p3), Jeu.touche(_mur_touche) + " : " + _mur_texte, 22, true)

var _duel
func duel(x) -> void: _duel = x
var _coin
var _t_coin := -1000
func coin(x) -> void: _coin = x; _t_coin = Engine.get_physics_frames()
func souvenir(mot: String, sous: String) -> void:      # ce que Garance avait écrit là, sur un bout de papier
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Papeterie.Page.new(Vector2(34, 30), false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	var a := _etiquette(v, 19, Papeterie.pale(), 0)
	a.text = sous
	var b := _etiquette(v, 25, ENCRE, 0)
	b.text = "« %s »" % mot
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 620
	for x in [a, b]: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(p)
	p.size = p.get_combined_minimum_size()
	p.position = Vector2((tableau.size.x - p.size.x) * 0.5, tableau.size.y - p.size.y - 46)
	p.pivot_offset = p.size / 2
	p.rotation = -0.012
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.5)
	tw.tween_interval(0.1 if Jeu.vite else 5.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)

var _mur := Vector3.ZERO
var _t_mur := -1000
var _mur_texte := ""
var _mur_touche := "coup"
func invite_mur(p: Vector3, texte := "repeindre la maison", touche := "coup") -> void:
	_mur = p
	_mur_touche = touche
	_mur_texte = texte
	_t_mur = Engine.get_physics_frames()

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
	else:                                              # une perle, dans son anneau
		var e := 1.0 + 0.35 * maxf(0.0, 1.0 - (Time.get_ticks_msec() - _t_perle) / 350.0)
		var c: Color = Color("f7ecd6") if Jeu.couleurs_a_soi().is_empty() else Objets.Goutte.TEINTES[Jeu.couleurs_a_soi()[int(Time.get_ticks_msec() * 0.0005) % Jeu.couleurs_a_soi().size()]]
		t.draw_circle(p, 17.5 * e, ENCRE, true, -1, true)
		t.draw_circle(p, 14.0 * e, c, true, -1, true)
		t.draw_circle(p + Vector2(-5, -5) * e, 4.0 * e, Color(1, 1, 1, 0.85), true, -1, true)
		t.draw_set_transform(p, -0.45, Vector2(1.0, 0.36))
		t.draw_arc(Vector2.ZERO, 22.0 * e, -0.25, PI + 0.25, 24, ENCRE, 9.0, true)
		t.draw_arc(Vector2.ZERO, 22.0 * e, -0.2, PI + 0.2, 24, Color("ffd766"), 4.5, true)
		t.draw_set_transform(Vector2.ZERO)
	_mot(p + Vector2(-32, 11), s, 32, false, true)

func invite_active() -> bool: return is_instance_valid(_invite) and Engine.get_physics_frames() - _t_invite < 8
func invite(q: Node3D, verbe := "parler") -> void:
	_verbe = verbe
	_invite = q
	_t_invite = Engine.get_physics_frames()

var _geste := []                                     # [où, quelle touche, quel mot] : un geste, plutôt que « parler »
var _t_geste := -99
func invite_geste(p: Vector3, touche: String, mot: String) -> void:
	_geste = [p, touche, mot]
	_t_geste = Engine.get_process_frames()

func dire(s: String, duree: float) -> void:
	texte_centre.text = s
	_t_msg = duree

func eclat(titre_: String, nouveau: bool, n: int, total: int, ou: String) -> void:
	lieu(titre_, "Éclat de couleur  %d / %d" % [n, total] if nouveau else "Déjà trouvé")
	if nouveau and Jeu.a_repeindre(ou): _couleurs_rendues(ou)
func _couleurs_rendues(ou: String) -> void:                      # sous le nom de l'éclat : la part de ses couleurs que ce lieu a retrouvée
	var b := Papeterie.Barre.new()
	b.part = Jeu.part_couleurs(ou)
	b.avant = b.part - 1.0 / (Oublis.ECLATS[ou] + Oublis.COINS.get(ou, []).size())
	b.size = Vector2(300, 18)
	b.position = Vector2((tableau.size.x - 300) * 0.5, bandeau2.position.y + 50)
	b.modulate.a = 0.0
	add_child(b)
	var tw := b.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(b, "modulate:a", 1.0, 0.25)
	tw.tween_method(func(k): b.monte = k; b.queue_redraw(), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_property(b, "modulate:a", 0.0, 0.5)
	tw.tween_callback(b.queue_free)
func lieu(titre_: String, sous := "") -> void:               # deux lignes, en grand : un éclat, ou l'endroit où l'on arrive
	bandeau.text = titre_
	bandeau2.text = sous
	for b in [bandeau, bandeau2]:
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(b, "modulate:a", 1.0, 0.25)
		tw.tween_interval(2.4)
		tw.tween_property(b, "modulate:a", 0.0, 0.5)

# --- un geste ou un outil de plus : une petite carte glisse sur le côté, sans rien interrompre
var _cartes := []
var carte: PanelContainer
func nouveau(genre: String, nom: String, touches: String, quoi: String) -> void:
	_cartes.append([genre, nom, touches, quoi])
	if carte == null: _carte_suivante()
func _carte_suivante() -> void:
	if _cartes.is_empty(): carte = null; return
	var q: Array = _cartes.pop_front()
	carte = PanelContainer.new()
	carte.add_theme_stylebox_override("panel", _style(PAPIER, ENCRE, 4, 18))
	carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	carte.add_child(v)
	var a := _etiquette(v, 18, Color("8a6a2a"), 0); a.text = q[0]
	var b := _etiquette(v, 30, Color("a82c1e"), 0); b.text = q[1]
	var c := _etiquette(v, 21, ENCRE, 0); c.text = q[2]
	var d := _etiquette(v, 19, Color("5a4a48"), 0); d.text = q[3]
	for x in [c, d]: x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.custom_minimum_size.x = 380
	add_child(carte)
	Jeu.son("cadeau", 1.0, 0.8)
	carte.position = Vector2(-460, 276)                     # (sous la palette)
	var tw := create_tween()
	tw.tween_property(carte, "position:x", 24.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.1 if Jeu.vite else 6.5)
	tw.tween_property(carte, "position:x", -460.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): carte.queue_free(); carte = null; _carte_suivante())
func gestes_de(k: String) -> void:                  # tous ceux qu'une couleur apprend
	for g in Menus.GESTES: if g[4] == k: nouveau("Nouveau geste", g[0], g[2] if Jeu.manette else g[1], g[3])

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

func montre_feuille(image: Texture2D, titre_: String, sous := "") -> void:      # une image au mur, qu'on regarde de près
	bandeau.text = titre_
	bandeau2.text = sous
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Papeterie.Page.new(Vector2(18, 18), false))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var im := TextureRect.new()
	im.texture = image
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	im.custom_minimum_size = Vector2(600, 450)
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(im)
	tableau.add_child(p)
	p.size = p.get_combined_minimum_size()
	p.position = Vector2((tableau.size.x - p.size.x) / 2, tableau.size.y * 0.42 - p.size.y / 2)
	p.pivot_offset = p.size / 2
	p.rotation = -0.02
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	for x in [p, bandeau, bandeau2]: x.modulate.a = 0.0; tw.tween_property(x, "modulate:a", 1.0, 0.25)
	await tw.finished
	var t := 0.1 if Jeu.vite else 4.0
	while t > 0.0:
		await get_tree().process_frame
		t -= get_process_delta_time()
		if t < 3.4 and ["saut", "coup", "parler", "bas"].any(func(a): return Input.is_action_just_pressed(a)): break
	tw = create_tween().set_parallel()
	for x in [p, bandeau, bandeau2]: tw.tween_property(x, "modulate:a", 0.0, 0.3)
	await tw.finished
	p.queue_free()

# une tache jaune vient de s'allumer devant nous : tout devient clair, puis ça revient doucement
var _clair: ColorRect
func eblouir(force := 0.93) -> void:
	if _clair == null:
		_clair = ColorRect.new()
		_clair.set_anchors_preset(Control.PRESET_FULL_RECT)
		_clair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clair); move_child(_clair, 0)             # (sous les pastilles et les bocaux)
	_clair.color = Color(1.0, 0.97, 0.86, 0.0)
	var tw := _clair.create_tween()
	tw.tween_property(_clair, "color:a", force, 0.22)
	tw.tween_interval(0.35 * Jeu.allure())
	tw.tween_property(_clair, "color:a", 0.0, 1.5 * Jeu.allure()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func rideau(but: float, duree: float) -> void:
	voile.visible = true
	voile.material.set_shader_parameter("rapport", tableau.size.x / tableau.size.y)
	var tw := create_tween()
	tw.tween_method(func(x): voile.material.set_shader_parameter("couvre", x), 1.0 - but, but, duree).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if but == 0.0: voile.visible = false

# la dernière image reste devant, le temps d'ouvrir le lieu suivant ; puis elle s'efface
func fige() -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	fondu(-1.0)
	await get_tree().process_frame
func degele(d: float) -> void:
	if not is_instance_valid(_vieille): return
	var v := _vieille
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 0.0, d).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(v.queue_free)

func couvert() -> bool: return voile.visible and voile.material.get_shader_parameter("couvre") != null and float(voile.material.get_shader_parameter("couvre")) > 0.6 or feuille.visible and feuille.modulate.a > 0.6
var _vieille: TextureRect                              # la dernière image d'avant la coupe, qui s'efface
func fondu(d := 0.45) -> void:
	if DisplayServer.get_name() == "headless": return
	var i := get_viewport().get_texture().get_image()
	if i == null or i.is_empty(): return
	if _vieille: _vieille.queue_free()
	_vieille = TextureRect.new()
	_vieille.texture = ImageTexture.create_from_image(i)
	_vieille.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vieille.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vieille.stretch_mode = TextureRect.STRETCH_SCALE
	_vieille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vieille)
	move_child(_vieille, 0)                             # (sous les textes)
	if d < 0.0: return
	var v := _vieille
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", 0.0, d).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): v.queue_free(); if _vieille == v: _vieille = null)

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

# les pages du carnet : le crayon trace, la couleur s'étale (outils/pages.py). [image, légende] ; avec une deuxième légende, la couleur s'en va entre les deux
var _dessin: TextureRect
var _legende: Label
func pages(liste: Array) -> void:
	if _dessin == null:
		_dessin = TextureRect.new()
		_dessin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dessin.offset_top = 10.0; _dessin.offset_bottom = -118.0
		_dessin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_dessin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dessin.material = ShaderMaterial.new()
		_dessin.material.shader = preload("res://shaders/page.gdshader")
		feuille.add_child(_dessin)
		_legende = _etiquette(feuille, 34, ENCRE, 0)
		_legende.add_theme_font_override("font", preload("res://assets/polices/patrick-hand-latin-400-normal.woff2"))
		_legende.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_legende.offset_left = 130.0; _legende.offset_right = -130.0; _legende.offset_top = -124.0; _legende.offset_bottom = -20.0
		_legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_legende.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feuille.visible = true
	feuille.modulate.a = 1.0
	feuille_texte.text = ""
	_dessin.visible = true; _legende.visible = true
	for x in liste:
		var deja: bool = x.size() > 2
		_dessin.texture = load("res://assets/recits/page_%s_t.webp" % x[0])
		_dessin.material.set_shader_parameter("couleur", load("res://assets/recits/page_%s_c.webp" % x[0]))
		_dessin.material.set_shader_parameter("dessin", 1.0 if deja else 0.0)
		_dessin.material.set_shader_parameter("lavis", 1.0 if deja else 0.0)
		_dessin.material.set_shader_parameter("parti", 0.0)
		_legende.text = x[1]
		_legende.modulate.a = 0.0
		_passe = false
		if deja:
			await _anime(func(k): _dessin.modulate.a = k; _legende.modulate.a = k, 0.8)
			await _anime(func(k): pass, 0.8)
			Jeu.son("neige", 0.8)
			await _anime(func(k): _dessin.material.set_shader_parameter("parti", k), 3.4)
			await _anime(func(k): pass, 0.6)
			await _anime(func(k): _legende.modulate.a = 1.0 - k, 0.4)
			_legende.text = x[2]
			await _anime(func(k): _legende.modulate.a = k, 0.6)
		else:
			_dessin.modulate.a = 1.0
			Jeu.son("crayon")
			await _anime(func(k): _dessin.material.set_shader_parameter("dessin", k); _legende.modulate.a = clampf(k * 2.0 - 0.8, 0.0, 1.0), 2.0)
			await _anime(func(k): _dessin.material.set_shader_parameter("lavis", 1.0 - pow(1.0 - k, 1.7)), 1.9)
		_passe = false                                       # (la première pression finit le dessin, la suivante tourne la page)
		await _anime(func(k): pass, 3.4 if auto > 0.0 else 0.6 + (x[-1] as String).length() * 0.042)
		_passe = false
		await _anime(func(k): _dessin.modulate.a = 1.0 - k; _legende.modulate.a = 1.0 - k, 0.45)
	_dessin.visible = false; _legende.visible = false
	if monde.occupe or voile.visible: feuille.visible = false
	elif not Jeu.fait("accueil"):
		voile.material.set_shader_parameter("couvre", 1.0)
		voile.visible = true
		feuille.visible = false
func _anime(f: Callable, d: float) -> void:                   # de 0 à 1, sauf si on est pressé
	var t := 0.0
	d = 0.05 if Jeu.vite else d
	while t < d and not _passe:
		f.call(t / d)
		await get_tree().process_frame
		t += get_process_delta_time()
	f.call(1.0)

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

func generique() -> void:                            # les noms de la fin
	var g := Generique.new()
	add_child(g)
	await g.fini
	g.queue_free()

func banniere(s: String, c: Color, dessous := "revient dans le monde !") -> void:
	bandeau.text = s
	bandeau2.text = dessous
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
		b.custom_minimum_size.x = 620
		Menus.tient(b, 580.0, 23)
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
	for x in monde.lieu.get_children(): if (x is Objets.Pantin or x is ObjetsU.Outremer) and x.qui == q: return x.corps
	if q == "marine" and ObjetsD.marine(monde): return ObjetsD.marine(monde).corps
	for x in get_tree().get_nodes_in_group("parleurs"): if x.qui == q: return x.corps            # (les brouillons, le chien : scripts/objets_recits.gd)
	return null

func _page() -> void:
	var p: Array = _pages.pop_front()
	boite_nom.text = Recits.nom_roi() if p[0] == "roi" else Histoire.NOMS.get(p[0], "")
	boite_nom.visible = p[0] != ""
	boite_texte.text = p[1]
	boite_texte.visible_characters = 0
	_lettres = 0.0
	boite_suite.text = " "
	monde.heros.modele.montre(p[2] if p.size() > 2 else Mines.ecoute(p[1]), 60.0)       # (ce qu'Ocre en pense se lit sur son visage)
	var c := _qui(p[0])
	if c: c.parle = p[1].length() / 48.0
	if p[0] != "": Jeu.son("parle", {"plume": 1.7, "garance": 0.85, "miel": 1.45, "enfant": 1.5, "grain": 1.4, "bulle": 1.65, "ficelle": 1.5, "noyau": 1.75, "mousse": 1.55, "safran": 0.75, "fusain": 0.8, "outremer": 0.45, "marine": 0.62, "cobalt": 0.95, "grenat": 0.8, "mouchette": 1.9, "remige": 0.7}.get(p[0], 1.0))

func _suite() -> void:
	if boite_texte.visible_characters >= 0 and boite_texte.visible_characters < boite_texte.text.length():
		_lettres = 9999.0
		return
	Jeu.son("menu")
	if _pages.size() > 0:
		_page()
		return
	boite.visible = false
	monde.heros.modele.montre("", 0.0)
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
	if menus.raccourci(e) or menus.entree(e): get_viewport().set_input_as_handled(); return
	if _titre_ouvert: return
	if feuille.visible and (e.is_action_pressed("saut") or e.is_action_pressed("parler") or e.is_action_pressed("coup")): _passe = true
	if boite.visible and not _choisit:
		if e.is_action_pressed("saut") or e.is_action_pressed("parler") or e.is_action_pressed("coup"):
			get_viewport().set_input_as_handled()
			_suite()
		return
	if e.is_action_pressed("pause") and not monde.occupe and not monde.histoire.scene:
		get_viewport().set_input_as_handled()
		ouvrir_menu()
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
	Papeterie.bouton(b, s.length() + (ou if ou else menu_boutons).get_child_count())
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, ENCRE)
	b.pressed.connect(func(): Jeu.son("menu"); f.call())
	(ou if ou else menu_boutons).add_child(b)
	return b

func ouvrir_menu() -> void: menus.pause()

func fermer_menu() -> void: await menus.ferme()

# --- la boutique de Mimosa : elle ne prend que les perles. [nom, titre, prix, combien, ce que ça fait]
const ETAL := [["pot", "Des bocaux plus grands", 5, 2, "Chaque bocal garde un peu plus de peinture"], ["medium", "L'huile lente", 6, 2, "Ta peinture sèche moins vite : son pouvoir dure plus longtemps"],
	["brosse", "Des poils plus longs", 8, 1, "Tous tes pinceaux savent peindre un quart plus large"], ["aimant", "Le foulard aimanté", 8, 1, "Les gouttes viennent à toi quand tu passes à côté"],
	["grelot", "Le grelot à perles", 6, 1, "Il tinte près d'une perle : plus c'est vite, plus c'est près"],
	["beret:2f5fb8", "Béret de minuit", 3, 1, "Bleu comme juste avant les étoiles"], ["beret:4f8f3a", "Béret des bois", 3, 1, "On dirait un petit buisson"], ["beret:3a3540", "Béret d'encre", 3, 1, "Les taches le regardent avec respect"],
	["blouse:7a4fb0", "Blouse de théâtre", 4, 1, "Elle a déjà joué trois pièces"], ["blouse:e08a2c", "Blouse de carnaval", 4, 1, "Elle sent encore la barbe à papa"], ["blouse:arc", "Blouse arc-en-ciel", 0, 1, "Cinq lieux ont retrouvé toutes leurs couleurs"],
	["pinceau:plate", "La brosse plate", 6, 1, ""], ["pinceau:craie", "La grosse craie", 4, 1, ""], ["pinceau:crayon", "Le crayon de couleur", 0, 1, ""], ["pinceau:plume", "La plume", 0, 1, ""],
	["pinceau:eventail", "L'éventail", 0, 1, ""], ["pinceau:fusain", "Le bâton de Fusain", 0, 1, ""], ["pinceau:or", "Le pinceau de Garance", 0, 1, ""], ["pinceau:stylo", "Le stylo en relief", 0, 1, ""],
	["chapeau:chat", "Les oreilles de chat", 0, 1, "Celles que Pâté s'était faites pour s'entraîner"], ["chapeau:copeau", "Le copeau enroulé", 0, 1, "Il sent le crayon neuf"],
	["chapeau:casquette", "La casquette du père d'Indigo", 0, 1, "Un tour parfait, et pas une bouée de manquée"], ["chapeau:papier", "Chapeau de papier", 0, 1, "Huit cocottes, huit plis"]]
const RAYONS := [["Utile", ["pot", "medium", "brosse", "aimant", "grelot"]], ["Pinceaux", ["pinceau:", "pinceau:plate", "pinceau:craie", "pinceau:crayon", "pinceau:plume", "pinceau:eventail", "pinceau:fusain", "pinceau:or", "pinceau:stylo"]],
	["Tenues", ["beret:2f5fb8", "beret:4f8f3a", "beret:3a3540", "chapeau:papier", "chapeau:chat", "chapeau:copeau", "chapeau:casquette", "blouse:7a4fb0", "blouse:e08a2c", "blouse:arc"]]]
func ouvrir_boutique() -> void:
	Jeu.faire("vu_affaires")
	menus.ouvre(_etaler)
func _etaler() -> void: menus.etal(true)

func acheter(i: int) -> bool:
	var x: Array = ETAL[i]
	var n := int(Jeu.partie["achats"].get(x[0], 0))
	var tenue: PackedStringArray = x[0].split(":")
	if x[2] == 0 and n < x[3]:                        # ça ne s'achète pas : ça se trouve
		Jeu.son("menu", 0.5)
		return false
	if n >= x[3]:                                     # une tenue déjà à soi : on la met ou on l'enlève
		if tenue.size() > 1: Jeu.partie["porte"][tenue[0]] = "" if Jeu.partie["porte"].get(tenue[0], "") == tenue[1] else tenue[1]
	elif int(Jeu.partie["bocal"]) < x[2] * (n + 1):
		Jeu.son("menu", 0.5)
		return false
	else:
		Jeu.partie["bocal"] = int(Jeu.partie["bocal"]) - x[2] * (n + 1)
		Jeu.partie["achats"][x[0]] = n + 1
		if tenue.size() > 1: Jeu.partie["porte"][tenue[0]] = tenue[1]
		if x[0] == "pot": monde.heros.remplir_pots()
		Jeu.son("vermillon")
	monde.heros.modele.habille()
	Jeu.sauver()
	return true

func acheter_rien(k: String) -> bool:                 # le premier pinceau : on l'a toujours, on le reprend
	Jeu.partie["porte"][k.get_slice(":", 0)] = ""
	monde.heros.modele.habille()
	Jeu.sauver()
	return true

# --- l'écran titre (voir menus.gd)
func titre() -> void: menus.ouvre_titre()
func _fermer_titre() -> void: menus.continuer()
