class_name Mines
extends RefCounted
# Les expressions d'Ocre (et de Fusain) : ce que fait chaque trait du visage, et le passage en douceur de l'une à l'autre.
# Les réglages sont ceux de shaders/visage.gdshader ; ce qui n'est pas écrit est à zéro.

const NEUTRE := {"sourire": 0.7, "bouche": 0.0, "humeur": 0.0, "paup": 0.0, "bas_p": 0.0, "ecarquille": 0.0, "grimace": 0.0, "clin_oeil": 0.0, "brille": 0.0, "larme": 0.0,
	"sourcil_h": 0.0, "sourcil_b": 0.0, "rond": 0.0, "dents": 0.0, "langue": 0.0, "coin": 0.0, "gonfle": 0.0, "ampleur": 0.0}
const MINES := {
	"calme": {},
	"content": {"sourire": 1.05, "bas_p": 0.16, "sourcil_h": 0.25, "ampleur": 0.20},
	"rit": {"sourire": 1.35, "bouche": 0.85, "sourcil_h": 0.55, "ampleur": 0.45},
	"emerveille": {"sourire": 0.95, "bouche": 0.75, "brille": 1.0, "ecarquille": 0.8, "sourcil_h": 0.85, "ampleur": 0.40},
	"curieux": {"sourire": 0.55, "ecarquille": 0.35, "sourcil_h": 0.55, "sourcil_b": 0.55, "coin": 0.3},
	"pensif": {"sourire": 0.0, "coin": 1.0, "sourcil_b": 0.9, "paup": 0.16, "yeux": Vector2(0.75, 0.75)},
	"malin": {"sourire": 0.95, "coin": 1.0, "clin_oeil": 1.0, "sourcil_b": -0.6, "sourcil_h": 0.2, "ampleur": 0.20},
	"applique": {"sourire": 0.55, "langue": 1.0, "humeur": 0.45, "paup": 0.20, "sourcil_h": -0.30, "sourcil_b": 0.35, "yeux": Vector2(0, -0.55), "ampleur": 0.15},
	"decide": {"sourire": 0.55, "humeur": 0.75, "paup": 0.18, "sourcil_h": -0.35, "coin": 0.35, "ampleur": 0.15},
	"fonce": {"sourire": 0.4, "humeur": 1.0, "dents": 1.0, "paup": 0.18, "sourcil_h": -0.45, "ampleur": 0.40},
	"effort": {"dents": 1.0, "humeur": 0.35, "paup": 0.16, "bas_p": 0.24, "sourcil_h": -0.15, "sourcil_b": 0.3, "ampleur": 0.40},
	"apnee": {"gonfle": 1.0, "sourire": 0.0, "ecarquille": 0.35, "sourcil_h": 0.45},
	"aie": {"grimace": 1.0, "dents": 1.0, "humeur": -0.7, "sourcil_h": -0.25, "ampleur": 0.50},
	"inquiet": {"sourire": -0.55, "humeur": -1.0, "sourcil_h": 0.25, "ecarquille": 0.2, "ampleur": 0.10},
	"peur": {"sourire": -0.8, "bouche": 0.75, "humeur": -1.0, "ecarquille": 1.0, "sourcil_h": 0.7, "ampleur": 0.35},
	"surpris": {"rond": 1.0, "bouche": 0.75, "ecarquille": 1.0, "sourcil_h": 1.0, "ampleur": 0.45},
	"oh": {"rond": 1.0, "bouche": 0.15, "ecarquille": 0.5, "sourcil_h": 0.6, "humeur": -0.3},
	"triste": {"sourire": -0.85, "humeur": -1.0, "paup": 0.26, "larme": 1.0, "yeux": Vector2(0, -0.5), "ampleur": 0.20},
	"fatigue": {"sourire": -0.35, "humeur": -0.75, "paup": 0.42, "sourcil_h": 0.1},
	"baille": {"rond": 1.0, "bouche": 1.0, "paup": 0.62, "sourcil_h": 0.8, "larme": 0.6, "ampleur": 0.60},
	"leger": {"sourire": 1.1, "bouche": 0.5, "ecarquille": 0.4, "sourcil_h": 0.6, "ampleur": 0.35},
}
const VITES := ["aie", "surpris", "peur", "fonce"]     # celles-là arrivent d'un coup ; les autres se posent

var peau: Corps
var ici := {}                       # où en est chaque trait
var nom := "calme"
var yeux := Vector2.ZERO
func _init(p: Corps) -> void:
	peau = p
	ici = NEUTRE.duplicate()

func vers(m: String, regard: Vector2, dt: float, plus := {}) -> void:
	nom = m if MINES.has(m) else "calme"
	var but: Dictionary = MINES[nom]
	var k := 1.0 - exp(-(30.0 if nom in VITES else 11.0) * dt)
	for x in NEUTRE:
		var b: float = plus.get(x, but.get(x, NEUTRE[x]))
		var a: float = ici[x]
		if a == b: continue
		a = lerpf(a, b, k)
		if absf(a - b) < 0.004: a = b
		ici[x] = a
		if x != "bouche" or peau.parle <= 0.0: peau.mine(x, a)
	yeux = yeux.lerp(but.get("yeux", regard), 1.0 - exp(-16.0 * dt))
	peau.mine("regard", yeux)

# ce qu'Ocre pense de ce qu'on lui dit, quand la scène ne le précise pas
static func ecoute(texte: String) -> String:
	var t := texte.to_lower()
	for x in [["merci", "content"], ["bravo", "rit"], ["attention", "inquiet"], ["prends garde", "inquiet"], ["ha ha", "rit"], ["hélas", "triste"], ["disparu", "inquiet"], ["cadeau", "emerveille"]]: if x[0] in t: return x[1]
	if t.begins_with("oh !") or t.begins_with("oh... ") or t.begins_with("oh. "): return "surpris"
	if t.ends_with("?"): return "curieux"
	if t.ends_with("!"): return "content"
	if t.ends_with("..."): return "pensif"
	return ""
