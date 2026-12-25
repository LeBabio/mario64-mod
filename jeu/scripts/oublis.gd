class_name Oublis
# Ce qui attend ceux qui reviennent, lieu par lieu (l'objet : objets_oublis.gd).
# COINS : [centre, rayon, ce que Garance avait écrit au dos]. Un coin reste au crayon tant qu'on ne l'a pas colorié avec la « couleur juste ».
# SECHES : [pied, couleur, "perles" ou "souffle", combien de perles, hauteur du souffle]. Une grosse goutte sèche s'ouvre au couteau à palette.
# (Les places viennent de : godot -- --places <lieu>)

# combien d'éclats par lieu (vérifié par les essais)
const ECLATS := {"jardin": 8, "bourg": 10, "vallee": 7, "grandpays": 8, "collines": 7, "mine": 7, "fete": 7, "coulisses": 8, "reve": 6, "livre": 7, "sepia": 7, "iles": 2, "cuisine": 2, "bibliotheque": 2, "reflet": 7, "puits": 7, "nuit": 5, "dernier": 3, "dernier_nuit": 3, "dernier_crayon": 3}
const COINS := {
	"jardin": [[Vector3(25, 0, -9), 4.4, "Ici, j'ai renversé mon thé. La tache avait la forme d'un chat. Je l'ai laissée."],
		[Vector3(-24.2, 0, -21.8), 4.4, "Le premier arbre que j'ai réussi. J'avais oublié ses racines, alors j'ai mis de l'herbe par-dessus."],
		[Vector3(9, -0.2, 30), 4.4, "Un coin pour ne rien faire. C'est le plus difficile à peindre."]],
	"bourg": [[Vector3(-9, 0, 41), 4.2, "À l'entrée d'un bourg, il faut une couleur qui dise bonjour. J'en ai essayé onze."],
		[Vector3(-35.6, 1.7, -24.2), 4.4, "Derrière les maisons, personne ne regarde. J'ai peint quand même."],
		[Vector3(28, 3.2, -27.5), 4.2, "D'ici, on voit tous les toits. J'y montais pour compter les cheminées."]],
	"vallee": [[Vector3(36, 1.4, -22), 4.6, "Un lac ne sait peindre qu'à l'envers. Je lui ai laissé ce coin-là à l'endroit."],
		[Vector3(-50, 1.1, 22), 4.6, "Le vent passait par là, le jour où j'ai fait la vallée. Je lui ai laissé la place."],
		[Vector3(14, 6.3, -56), 4.2, "Trop de vert. Pas assez de vert. Trop de vert. J'ai fini par fermer les yeux."]],
	"collines": [[Vector3(-66.5, 3, 28.8), 4.6, "Ici poussera quelque chose. Je ne sais pas encore quoi."],
		[Vector3(36.4, 3.6, 48.4), 4.6, "Une colline, c'est une ligne qui respire."],
		[Vector3(-44, 3.4, -37), 4.6, "J'aimais bien me perdre, avant. Alors j'ai peint de quoi."]],
	"mine": [[Vector3(46, 0.1, 10), 4.2, "J'ai eu peur du noir, alors j'y ai mis des cristaux."],
		[Vector3(-12, 4, -50), 4.2, "Le wagonnet ne devait servir qu'une fois. Ils en ont fait trois tours, puis cent."],
		[Vector3(28.1, 0, 50.1), 4.0, "On ne voit jamais le fond d'une mine. C'est bien pratique, quand on peint mal les fonds."]],
	"fete": [[Vector3(38.4, 0.1, 32.6), 4.6, "J'avais mangé trop de barbe à papa pour peindre ce coin. Ça se voit."],
		[Vector3(-40, 0, 14), 4.6, "Le bruit, ça ne se peint pas. J'ai mis plus de rouge."],
		[Vector3(6, 1, -52), 4.4, "Une fête est finie quand on a rangé les chaises. Je n'ai jamais peint les chaises."]],
	"coulisses": [[Vector3(31.7, 0, 10.1), 4.2, "Personne ne viendra jusqu'ici. C'est pour ça que c'est mon coin préféré."],
		[Vector3(-32, 0, 2), 4.0, "Un clou, une corde, un seau. Un décor, ça tient à ça."],
		[Vector3(-18.2, 0, -18.3), 4.2, "J'ai effacé ce coin quatre fois. La première était la bonne."]],
	"grandpays": [[Vector3(90, 3.5, 46), 5.0, "Au bord de la table, les couleurs tombent. Il suffit de les ramasser."],
		[Vector3(-57.5, 3.5, -46.9), 5.0, "Ma règle est trop courte pour ce pays. Tant mieux."],
		[Vector3(52.2, 3.6, -70.9), 5.0, "Ici, j'ai posé ma tête sur la table et j'ai dormi. Ça a laissé un pli."],
		[Vector3(-24.4, 3.1, 81.4), 5.0, "Un crayon neuf, c'est un peu triste. Il n'a encore rien vu."]],
	"reve": [[Vector3(0, 4.77, 42), 4.2, "Dans un rêve, personne ne vérifie les proportions. J'y dormais très bien."]],
	"livre": [[Vector3(7.5, 0, 1.5), 4.4, "La couverture était plus belle que l'histoire. J'ai donc continué l'histoire."],
		[Vector3(-5.5, 0, -27), 4.4, "J'ai sauté cette page. J'y reviendrai. (Je n'y suis pas revenue.)"]],
	"reflet": [[Vector3(0.4, 0.99, 47), 4.4, "De ce côté-ci, il est toujours un peu trop tôt."],
		[Vector3(35.3, 1.2, -56.7), 4.4, "Si on se penche trop, on tombe dans le soir."],
		[Vector3(60.7, 1.72, 14.8), 4.4, "J'ai peint deux fois la même berge. Je n'ai pas réussi à choisir."]],
	"nuit": [[Vector3(5.8, 20, -100.6), 3.8, "La nuit, les couleurs ne s'en vont pas. Elles se reposent."],
		[Vector3(-39.6, 24, -42.2), 3.0, "Je n'arrivais pas à dormir. J'ai compté les étoiles, et puis j'en ai ajouté."]],
	"iles": [[Vector3(1.2, 0, -0.2), 3.8, "Le ciel, c'est ce qui reste quand on a fini le sol. Alors j'ai remis du sol."]],
	"cuisine": [[Vector3(12.5, 0, 6), 4.4, "J'ai renversé le sucre ici. Les fourmis étaient très contentes."]],
	"bibliotheque": [[Vector3(-2.3, 0, -7.8), 4.2, "Chut. J'ai peint ce coin pendant que tout le monde lisait."]],
}
# LES LIEUX RENDUS : quand un lieu a tous ses éclats et tous ses coins, il retrouve toutes ses couleurs. Un arc-en-ciel y reste, trois perles,
# et la blouse arc-en-ciel au cinquième. L'arc : [centre, rayon] ; sans rien, il est au nord, loin derrière.
const ARCS := {"mine": [Vector3(0, -1, 4), 19.0], "coulisses": [Vector3(0, 0, -18), 26.0], "cuisine": [Vector3(0, 0, -14), 24.0], "bibliotheque": [Vector3(0, 0, -10), 18.0],
	"iles": [Vector3(0, 30, -90), 110.0], "puits": [Vector3(0, 20, 0), 20.0], "nuit": [Vector3(0, 4, -150), 96.0], "livre": [Vector3(20, -10, -190), 120.0], "reve": [Vector3(0, -6, -190), 110.0]}
const BLOUSE_A := 5
static func rendus() -> int: return ECLATS.keys().filter(func(n): return Jeu.fait("rendu_lieu_" + n)).size()
const SECHES := {
	"jardin": [[Vector3(-9, 0.36, 31), "violet", "perles", 2]],
	"bourg": [[Vector3(20.9, 0.06, 17.2), "violet", "souffle", 2, 11.0], [Vector3(10.5, 0.99, -31.5), "vert", "perles", 2]],
	"vallee": [[Vector3(33.5, 1.5, 34.9), "vert", "perles", 2], [Vector3(-35.8, 1.27, -16.2), "violet", "souffle", 3, 13.0]],
	"collines": [[Vector3(10, 1.24, 40), "orange", "souffle", 3, 13.0], [Vector3(-10, 3.4, -26), "vert", "perles", 2]],
	"mine": [[Vector3(-19, 0, 8), "violet", "perles", 2], [Vector3(4, 0.06, -12), "orange", "perles", 2]],
	"fete": [[Vector3(36, -0.2, -2), "orange", "souffle", 3, 14.0], [Vector3(18, -0.13, 26), "violet", "perles", 2]],
	"coulisses": [[Vector3(-14, 0, 28.6), "vert", "perles", 2], [Vector3(25.5, 0, -5), "violet", "souffle", 2, 9.0]],
	"grandpays": [[Vector3(23.5, 1.1, 60.1), "orange", "souffle", 3, 14.0], [Vector3(-21.7, 4.8, -44.6), "violet", "perles", 2], [Vector3(5, 1.4, -56), "vert", "perles", 2]],
}
# HUITRES : une grosse huître par lac. Elle ne s'ouvre qu'au grand souffle d'Outremer (l'objet : ObjetsU.GrosseHuitre), et garde trois perles.
const HUITRES := {"jardin": Vector3(-22.3, -6.17, 22.3), "bourg": Vector3(-29, -4.2, 21.6), "vallee": Vector3(12, -5.6, 15), "mine": Vector3(-46.5, -6.4, 12.2), "grandpays": Vector3(50, -4.6, 9.5)}
static func huitres() -> int: return HUITRES.keys().filter(func(n): return Jeu.fait("huitre_" + n)).size()
const PAR_LIEU := 2                                       # les perles offertes quand un lieu n'a plus de coin oublié

static func coins_faits(n: String) -> int: return Jeu.partie["coins"].get(n, []).size()
static func seches_faites(n: String) -> int: return Jeu.partie["seches"].get(n, []).size()
static func seches_en_tout() -> Array:
	var r := [0, 0]
	for n in SECHES: r[0] += seches_faites(n); r[1] += SECHES[n].size()
	return r
static func coins_en_tout() -> Array:                    # [retrouvés, en tout]
	var r := [0, 0]
	for n in COINS: r[0] += coins_faits(n); r[1] += COINS[n].size()
	return r
