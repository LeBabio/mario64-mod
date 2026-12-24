class_name Pinceaux
# La collection de pinceaux : chacun a son modèle (outils/personnages.py, collection), son trait au sol (shaders/couleurs.gdshaderinc) et sa largeur.
# Certains s'achètent chez Mimosa, les plus beaux se trouvent. Le stylo ne vient qu'à la toute fin.

const TOUS := {
	"": {"nom": "Le pinceau d'apprenti", "quoi": "Ton premier pinceau. Un trait tout rond.", "trait": 0, "large": 1.0},
	"plate": {"nom": "La brosse plate", "quoi": "On voit passer chaque poil. Un peu plus large, un peu plus gourmande.", "trait": 1, "large": 1.22},
	"craie": {"nom": "La grosse craie", "quoi": "Un trait plein de grains, comme au tableau noir.", "trait": 2, "large": 1.0},
	"crayon": {"nom": "Le crayon de couleur", "quoi": "Il hachure, bien serré, bien penché.", "trait": 3, "large": 1.0, "indice": "On raconte qu'un taille-crayon a avalé quelque chose de jaune, au Grand Pays."},
	"plume": {"nom": "La plume", "quoi": "De l'encre légère, qui sèche en faisant un bord foncé.", "trait": 4, "large": 1.0, "indice": "Quelqu'un l'a laissée entre les pages d'un livre."},
	"eventail": {"nom": "L'éventail", "quoi": "Des rayures fines, et une zone bien plus large. Il boit beaucoup !", "trait": 5, "large": 1.40, "indice": "Un pinceau en queue de paon... je l'ai vu en rêve, je crois."},
	"fusain": {"nom": "Le bâton de Fusain", "quoi": "Plus grand que toi. Même une couleur, il la dessine au charbon.", "trait": 2, "large": 1.12, "indice": "Celui-là, il a déjà quelqu'un. Il faudrait qu'il te le prête."},
	"or": {"nom": "Le pinceau de Garance", "quoi": "De la poussière d'or reste dans chaque trait. Le plus large de tous.", "trait": 6, "large": 1.55, "indice": "Le sien. Il ne reviendra qu'à celui qui n'oublie aucun coin."},
	"stylo": {"nom": "Le stylo en relief", "quoi": "En l'air, il dessine une planche sous tes pieds. Et elle tient.", "trait": 7, "large": 1.0, "indice": "Je n'en ai vu qu'un seul. C'était dans un dessin pas encore fini."},
}
static func mien() -> String:
	var n: String = Jeu.partie["porte"].get("pinceau", "")
	return n if TOUS.has(n) else ""
static func a(n: String) -> bool: return n == "" or int(Jeu.partie["achats"].get("pinceau:" + n, 0)) > 0
static func trouve(n: String) -> void: Jeu.partie["achats"]["pinceau:" + n] = 1; Jeu.partie["porte"]["pinceau"] = n
static func modele(n: String) -> String: return "fusain_baton" if n == "fusain" else "pinceau" + ("" if n == "" else "_" + n)
static func trait_() -> int: return TOUS[mien()]["trait"]
# Le trait est tout fin au début, et il s'élargit en route : chaque couleur retrouvée (la première est celle d'où l'on part), quatre croquis de Garance, les poils plus longs
# de Mimosa, et le pinceau qu'on a en main. Plus il est large, plus il boit : tout ce que coûte un gros pinceau, et la moitié de ce qu'Ocre a gagné lui-même.
const FIN := 0.6
const CRAN := 0.08
static func acquis() -> float: return minf(1.0, FIN + CRAN * maxi(0, Jeu.partie["pigments"].size() - 1))
static func appris() -> float: return (1.25 if Jeu.partie["achats"].has("brosse") else 1.0) * (1.0 + 0.07 * (Jeu.partie["croquis"].size() / 4))
static func outil() -> float: return TOUS[mien()]["large"] * appris()                 # (la grande toile et le duel ont leur propre mesure)
static func large() -> float: return outil() * acquis()
static func cout() -> float: return TOUS[mien()]["large"] * sqrt(appris() * acquis() / FIN)
static func metres() -> int: return roundi(Jeu.pot_plein() / Heros.COUT_METRE / cout())      # ce qu'on peint avec un bocal plein
