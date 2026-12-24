class_name Papeterie
# Le papier des menus (les images viennent de outils/papeterie.py et outils/icones.gd). Au début, tout est au crayon ;
# chaque couleur retrouvée en peint une partie : le rouge les titres, le jaune ce qu'on choisit, le bleu les onglets,
# le vert la guirlande, l'orange les étiquettes, le violet la nuit derrière la page.

const ENCRE := Color("20182c")
const CRAYON := Color("5b525f")
const TONS := {"jaune": Color("ffcb3a"), "bleu": Color("58ace8"), "rouge": Color("e8523c"), "vert": Color("6cb554"), "orange": Color("ffd9a6"), "violet": Color("9a78dc")}

static func vraie(k: String) -> bool: return not Jeu.fait("nuit") or Jeu.a_couleur(k)       # (la veille de la Nuit Blanche, tout est en couleurs)
static func ton(k: String, gris := CRAYON) -> Color: return TONS[k] if vraie(k) else gris
static func rouge() -> Color: return Color("a82c1e") if vraie("rouge") else Color("4d4450")  # les petits titres
static func vert() -> Color: return Color("4f7f3a") if vraie("vert") else Color("4d4450")
# tout ce qui s'écrit ou se dessine à l'écran passe par le même filtre que le monde. Sauf les fenêtres où l'on voit Ocre
static var _filtre: ShaderMaterial
static func filtre() -> ShaderMaterial:
	if _filtre == null:
		_filtre = ShaderMaterial.new()
		_filtre.shader = load("res://shaders/ui.gdshader")
	return _filtre
static func filtrer(n: Node) -> void:
	if n is CanvasItem and not n is SubViewportContainer and n.material == null: n.material = filtre()
static func pale() -> Color: return Color("6b5c58")

static var _im := {}
static func im(n: String) -> Texture2D:
	if not _im.has(n): _im[n] = load("res://assets/menu/%s.png" % n)
	return _im[n]

# une pile d'images étirées par le milieu : [image, marge, couleur, de combien elle déborde]
class Pile extends StyleBox:
	var couches := []
	func _init(c: Array, mx := 18.0, my := 8.0) -> void:
		couches = c
		content_margin_left = mx; content_margin_right = mx; content_margin_top = my + 2.0; content_margin_bottom = my - 2.0       # (les lettres sont posées un peu haut dans la police)
	func _draw(ci: RID, r: Rect2) -> void:
		for c in couches:
			var t: Texture2D = Papeterie.im(c[0])
			var q: Rect2 = r.grow(c[3] if c.size() > 3 else 0.0)
			var m: Vector2 = c[1] if c[1] is Vector2 else Vector2(c[1], c[1])
			m = m.min(q.size * 0.5)
			RenderingServer.canvas_item_add_nine_patch(ci, q, Rect2(Vector2.ZERO, t.get_size()), t.get_rid(), m, m, RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, c[2])

# la page : la feuille, et ce que chaque couleur y a peint (ou, au crayon, ce qui l'attend)
class Page extends StyleBox:
	var orne := true
	func _init(marge := Vector2(44, 28), o := true) -> void:
		content_margin_left = marge.x; content_margin_right = marge.x; content_margin_top = marge.y; content_margin_bottom = marge.y + 6
		orne = o
	func _image(ci: RID, n: String, r: Rect2, c: Color, a := 0.0) -> void:
		var t := Papeterie.im(n)
		if a != 0.0:
			RenderingServer.canvas_item_add_set_transform(ci, Transform2D(a, r.get_center()))
			r = Rect2(-r.size * 0.5, r.size)
		RenderingServer.canvas_item_add_texture_rect(ci, r, t.get_rid(), false, c)
		if a != 0.0: RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)
	func _draw(ci: RID, r: Rect2) -> void:
		var f := Papeterie.im("feuille")
		RenderingServer.canvas_item_add_nine_patch(ci, r.grow(22), Rect2(Vector2.ZERO, f.get_size()), f.get_rid(), Vector2(64, 64), Vector2(64, 64))
		if not orne: return
		var a := r.position; var b := r.end
		for q in [["jaune", 0, Vector2(a.x - 26, a.y - 30), 118.0, 0.3], ["bleu", 1, Vector2(b.x - 84, a.y - 34), 112.0, 0.0], ["rouge", 2, Vector2(b.x - 92, b.y - 92), 126.0, 1.1], ["orange", 1, Vector2(a.x - 30, b.y - 84), 108.0, 2.4], ["violet", 0, Vector2(a.x - 38, a.y + r.size.y * 0.42), 66.0, 1.9]]:
			var v := Papeterie.vraie(q[0])
			var c: Color = Papeterie.TONS[q[0]] if q[0] != "orange" else Color("ff9d4a")
			_image(ci, "tache%d%s" % [q[1], "" if v else "_crayon"], Rect2(q[2], Vector2.ONE * q[3]), c if v else Color(Papeterie.CRAYON, 0.75), q[4])
		var v := Papeterie.vraie("vert")
		var g := Papeterie.TONS["vert"] if v else Color(Papeterie.CRAYON, 0.85)
		if r.size.x > 620:
			_image(ci, "feuillage" if v else "feuillage_crayon", Rect2(a.x + 74, b.y - 30, 230, 46), g)
			_image(ci, "feuillage" if v else "feuillage_crayon", Rect2(b.x - 330, b.y - 29, 230, 46), g)

static func bouton(b: Button, graine := 0) -> void:
	var i := posmod(graine, 3)
	var fond := ton("orange", Color("fffaf0"))
	var trait_ := Color(ENCRE, 0.92)
	var n := Vector2(26, 22)
	var choisi := [["touche%d" % i, Vector2(60, 30), TONS["jaune"], 3.0]] if vraie("jaune") else [["hachure", Vector2(30, 16), Color(CRAYON, 0.75), -4.0]]
	var bords := [["bouton%d_trait" % i, n, Color("a82c1e") if vraie("rouge") else ENCRE]]
	for e in ["normal", "hover"]: b.add_theme_stylebox_override(e, Pile.new([["bouton%d_fond" % i, n, fond], ["bouton%d_trait" % i, n, trait_]]))
	_survol(b)
	for e in ["focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(e, Pile.new([["bouton%d_fond" % i, n, Color("fffaf0")]] + choisi + bords))
	b.add_theme_stylebox_override("disabled", Pile.new([["bouton%d_fond" % i, n, Color(1, 1, 1, 0.5)], ["bouton%d_trait" % i, n, Color(CRAYON, 0.5)]]))

static func onglet(b: Button, choisi: bool, graine := 0) -> void:
	var i := posmod(graine, 3)
	var p := Pile.new([], 14, 5)
	if choisi: p.couches = [["touche%d" % i, Vector2(60, 30), TONS["bleu"], 5.0]] if vraie("bleu") else [["hachure", Vector2(30, 16), Color(CRAYON, 0.9), 1.0]]
	else: p.couches = [["bouton%d_trait" % i, Vector2(26, 22), Color(CRAYON, 0.55)]]
	var q := Pile.new(p.couches + [["bouton%d_trait" % i, Vector2(26, 22), ENCRE]], 14, 5)
	b.add_theme_stylebox_override("normal", p)
	for e in ["hover", "focus", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(e, q)

static func _survol(b: Button) -> void:               # la souris choisit, comme les flèches : une seule case en couleur à la fois
	b.mouse_entered.connect(func(): if not b.disabled and b.focus_mode != Control.FOCUS_NONE: b.grab_focus())

static func carte(b: Button, a_soi := false, porte := false) -> void:
	var n := Vector2(40, 40)
	var fond := Color("fffaf0")
	if porte: fond = Color("d9efc6") if vraie("vert") else Color("e6e0d4")
	elif a_soi: fond = ton("orange", Color("fffaf0")).lerp(Color("fffaf0"), 0.35)
	var c := [["carte_fond", n, fond], ["carte_trait", n, Color(ENCRE, 0.85)]]
	for e in ["normal", "hover"]: b.add_theme_stylebox_override(e, Pile.new(c, 6, 6))
	_survol(b)
	var j := TONS["jaune"] if vraie("jaune") else Color("d8d0c4")
	for e in ["focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(e, Pile.new([["carte_fond", n, j, 7.0], ["carte_fond", n, fond.lerp(Color.WHITE, 0.3)], ["carte_trait", n, Color("a82c1e") if vraie("rouge") else ENCRE, 7.0]], 6, 6))

static func titre(l: Label) -> void:                   # un grand coup de pinceau rouge derrière le titre (au crayon, avant)
	var v := vraie("rouge")
	l.add_theme_stylebox_override("normal", Pile.new([["touche1", Vector2(70, 34), TONS["rouge"], 4.0] if v else ["hachure", Vector2(40, 20), Color(CRAYON, 0.55), 0.0]], 54, 5))
	l.add_theme_color_override("font_color", Color("fff8ea") if v else ENCRE)
	if v:
		l.add_theme_constant_override("outline_size", 9)
		l.add_theme_color_override("font_outline_color", Color("7a1c12"))
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

# la barre des couleurs d'un lieu : six teintes qui se remplissent l'une après l'autre
class Barre extends Control:
	var part := 0.0
	var avant := 0.0
	var monte := 1.0
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var k := clampf(lerpf(avant, part, monte), 0.0, 1.0)
		draw_rect(r, Color("f4ecdc"))
		for i in 6:
			var a := clampf(k * 6.0 - i, 0.0, 1.0)
			if a > 0.0: draw_rect(Rect2(size.x * i / 6.0, 0, size.x / 6.0 * a, size.y), Objets.Goutte.TEINTES[Jeu.ROUE[i]])
		draw_rect(r, Color("3a2c2e"), false, 2.5)
