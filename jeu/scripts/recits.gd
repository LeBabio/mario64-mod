class_name Recits
# Les histoires de chacun : les habitants, les brouillons, les grandes figures. Le carnet les écrit au fur et à mesure (page « Histoires »),
# et les conversations qui les font avancer sont ici. Ce qu'on voit dans le monde : objets_recits.gd ; le fil de chacun : docs/recits.md

# k : la clé ; corps : le modèle (Corps), taille, haut ; vu : à partir de quand sa page existe ; l : [condition, phrase], dans l'ordre
const TOUS := [
	# ---- le bourg
	{"k": "mimosa", "nom": "Mimosa", "corps": "pantin_mimosa", "vu": "eveil_mimosa", "l": [
		["", "Boulangère. Elle nourrit tout le bourg depuis toujours, et elle ne goûte jamais rien."],
		["recette_vue", "Garance a peint ses brioches un jour de gros rhume : la croûte, le beurre, la vapeur... et elle a oublié le goût. Mimosa croit que c'est sa faute."],
		["recette", "Ocre a retrouvé la recette, un morceau chez chacun. Elle a goûté. Elle a pleuré dans la pâte. Depuis, elle dit que c'est ça, le sel."]]},
	{"k": "safran", "nom": "Safran", "corps": "pantin_safran", "vu": "safran_vu", "l": [
		["", "Gardien de la Galerie. C'est le dernier à avoir vu Garance. Elle avait l'air triste, et il n'a rien dit."],
		["portrait_0", "Depuis que le grand portrait se repeint, il se souvient de tout. Il raconte, et il ne dort plus très bien."],
		["portrait_6", "Trente ans qu'il époussette ce tableau en cherchant sa place dessus. Elle était là depuis le début, avec un mot : « Sans lui, on ne verrait que la poussière. »"],
		["garance_rentree", "Il lui a enfin parlé. Il avait préparé une phrase. Il en a dit une autre."]]},
	{"k": "miel", "nom": "Miel", "corps": "pantin_miel", "vu": "eveil_miel", "taille": 1.3, "l": [
		["", "Il compte tout : les marches, les pigeons, ses amis. Quand on compte, on n'a pas le temps d'avoir peur."],
		["miel", "Cinq amis cachés, cinq retrouvés. Il a tout recompté deux fois. Ça tombe juste."],
		["a_coin", "Il gardait la moitié d'un tableau dans sa poche, sans savoir. Il l'a échangée contre un ballon. Il pense avoir fait une affaire."],
		["sixieme", "Il y avait un sixième joueur, tout noir, qui faisait semblant de ne pas jouer. Maintenant, Miel compte jusqu'à six."]]},
	{"k": "indigo", "nom": "Indigo", "corps": "pantin_indigo", "vu": "eveil_indigo", "l": [
		["", "Pêcheur. Il a construit un bateau de ses mains, et il n'a jamais quitté le lac. « Un jour », il dit."],
		["indigo_reve", "Petit, il a vu un poisson bleu plus grand qu'une maison. Personne ne l'a cru. À force, lui non plus."],
		["indigo_sait", "Le poisson existe, et il s'appelle Outremer. Indigo a dû s'asseoir."],
		["regate", "Il est sorti du lac. Il a fait le tour de l'île derrière un poisson géant, en criant. Il ne pêche plus : il lui parle."]]},
	{"k": "pistache", "nom": "Pistache", "corps": "pantin_pistache", "vu": "eveil_pistache", "l": [
		["", "Jardinier. Son verger flotte : Garance a oublié de dessiner la colline en dessous. On s'y fait."],
		["colline_vue", "En vérité, il ne s'y fait pas. Il voudrait descendre de chez lui à pied, une fois, sans regarder le vide."],
		["colline", "La colline n'était pas oubliée : elle était tracée au crayon, et attendait du vert. Il la monte et la redescend toute la journée."]]},
	{"k": "carmin", "nom": "Carmin", "corps": "pantin_carmin", "vu": "eveil_carmin", "l": [
		["", "Forgeronne. Elle veut toujours plus de feu, plus de bruit, plus haut."],
		["fete", "À la Fête, elle a mis sa plus belle roue en lots, un quartier par stand. « Ça faisait rêver ! » Elle n'avait pas prévu que quelqu'un gagnerait."],
		["bouquet_vu", "Depuis le grand bouquet, Vermeil ne lui parle plus. Elle fait comme si ça lui était égal, et elle tape très fort sur des choses déjà plates."],
		["bouquet", "Elle ne savait pas qu'il avait peur. « Il aurait pu le dire ! » Et puis, plus bas : « J'aurais pu demander. »"]]},
	{"k": "vermeil", "nom": "Vermeil", "corps": "pantin_vermeil", "vu": "eveil_vermeil", "l": [
		["", "Forain. Il jongle, il crie, il vend des ballons. Personne ne parle plus fort que lui."],
		["bouquet_vu", "Il parle fort pour couvrir le reste. Les pétards, les fusées, le tonnerre : il a peur du bruit, et il ne l'a jamais dit à personne."],
		["bouquet&bouquet_fort", "Il a regardé le bouquet jusqu'au bout, avec du coton dans les oreilles et la main de Carmin dans la sienne."],
		["bouquet&bouquet_doux", "Il a eu sa nuit de lanternes, sans un bruit. C'est Carmin qui les a toutes allumées, une par une."]]},
	{"k": "lilas", "nom": "Lilas", "corps": "pantin_lilas", "vu": "lilas", "l": [
		["", "Tailleur. Il est resté debout toute une nuit pendant que Garance recommençait son œil gauche. Depuis, il s'endort partout."],
		["ombre_lilas_vue", "Il coud l'ombre de tout le monde. La sienne s'est décousue pendant une sieste, et elle est partie se promener."],
		["ombre_lilas&ombre_rentree", "Elle est revenue. Il l'a recousue avec le plus beau fil, et il a promis de la regarder, de temps en temps."],
		["ombre_lilas&ombre_libre", "Elle est restée libre. Le soir, elle vient s'asseoir à côté de lui, et il lui raconte ses ourlets."]]},
	{"k": "basile", "nom": "Basile", "corps": "pantin_basile", "vu": "eveil_basile", "l": [
		["", "Facteur. Le vent du Blanc a retourné sa sacoche, et il ne supporte pas une lettre en retard."],
		["q_basile", "Six lettres de Garance, que personne n'avait reçues. Il les a toutes distribuées, même celles qu'elle n'osait pas envoyer."]]},
	{"k": "ambre", "nom": "Ambre", "corps": "pantin_ambre", "vu": "eveil_ambre", "l": [
		["", "Elle allume les lanternes, de la plus proche à la plus seule."],
		["phare_bourg", "Le petit phare de la jetée s'est remis à tourner sans elle. Elle a demandé à tout le bourg qui l'avait remonté. Tout le monde regardait ailleurs, avec le sourire."],
		["q_ambre", "Le bourg n'a plus un seul coin noir. Elle dit que c'était surtout pour les autres. Elle dort quand même avec une lampe."]]},
	{"k": "azur", "nom": "Azur", "corps": "pantin_azur", "vu": "eveil_azur", "l": [
		["", "Mousse sans navire. Garance l'a peint avec l'eau du pinceau : il est si clair qu'il ne pense qu'à la mer."],
		["q_azur", "Il voulait envoyer des bouteilles. Il en a reçu une. C'était la première fois que quelqu'un lui répondait."]]},
	{"k": "olive", "nom": "Olive", "corps": "pantin_olive", "vu": "eveil_olive", "l": [
		["", "La plus vieille dame du bourg. Ses mains tremblent : Garance les a refaites trois fois, puis elle a gardé celles qui tremblaient."],
		["q_olive", "Cinq moineaux, tous appelés Miette. Quand on lui demande pourquoi, elle répond qu'à son âge, on simplifie."]]},
	{"k": "cerise", "nom": "Cerise", "corps": "pantin_cerise", "vu": "eveil_cerise", "l": [
		["", "Fleuriste. Rouge devant, jaune derrière, jamais l'inverse. Elle parle vite, et ses fleurs l'écoutent."],
		["q_cerise", "La terre avait oublié comment on fait. Il a suffi de lui montrer une fois."]]},
	{"k": "prune", "nom": "Prune", "corps": "pantin_prune", "vu": "eveil_prune", "l": [
		["", "Musicienne. Garance lui avait oublié les oreilles. Elle les a ajoutées après, pour que Prune s'entende jouer."],
		["q_prune", "Les cinq notes perdues font une berceuse. C'est celle que Garance chantait en peignant, quand elle peignait encore en chantant."]]},
	# ---- plus loin
	{"k": "sienne", "nom": "Sienne", "corps": "pantin_sienne", "vu": "vu_sienne", "l": [
		["", "Une cartographe qui a le vertige. Elle dessine ce que les autres voient d'en haut."],
		["q_sienne", "Sa carte est finie. Pour la finir, elle est montée sur une chaise."]]},
	{"k": "muscade", "nom": "Muscade", "corps": "pantin_muscade", "vu": "vu_muscade", "l": [
		["", "Boulangère à Sépia. Garance lui a peint chaque miche une par une. Le visage ? « Demain. »"],
		["rendu_muscade", "La première chose qu'elle a vue, ce sont ses pains, tout de travers. Elle les a trouvés magnifiques."]]},
	{"k": "bistre", "nom": "Bistre", "corps": "pantin_bistre", "vu": "vu_bistre", "l": [
		["", "Horloger à Sépia. Il règle son horloge au toucher, et elle dit toujours la même heure."],
		["rendu_bistre", "Vingt ans qu'il cale ses rouages avec des bouts de carton. C'était la tour qui penchait."]]},
	{"k": "cannelle", "nom": "Cannelle", "corps": "pantin_cannelle", "vu": "vu_cannelle", "l": [
		["", "Lavandière à Sépia. Elle lave depuis dix ans un drap sans savoir s'il est propre."],
		["rendu_cannelle", "Il l'était depuis le début. Elle le relave quand même, pour le plaisir."]]},
	{"k": "noisette", "nom": "Noisette", "corps": "pantin_noisette", "vu": "vu_noisette", "taille": 1.3, "l": [
		["", "Une petite fille de Sépia. Elle avait un visage avec des taches de rousseur. Elle l'a si bien caché qu'elle ne sait plus où."],
		["rendu_noisette", "Elle dessine les gens de travers, avec un bras plus long que l'autre. Elle dit que c'est plus ressemblant."]]},
	{"k": "jumelles", "nom": "Aube et Brune", "corps": "pantin_aube", "vu": "ici_reflet", "taille": 1.15, "l": [
		["", "Deux sœurs. L'une vit au matin, l'autre au soir, de chaque côté de la même eau. Elles se parlent avec des gestes."],
		["midi", "Il y a une heure où l'on voit les deux côtés. Elles déjeunent ensemble. Ou elles dînent. Elles ne sont pas d'accord."]]},
	# ---- les brouillons
	{"k": "taches", "nom": "Les taches", "corps": "tache", "vu": "nuit", "l": [
		["", "Des brouillons tombés de la corbeille. Elles ne sont pas méchantes : elles sont vexées."],
		["pate_vu", "Chacune devait être quelque chose. Un chat, une montagne, un i. Et puis l'encre a coulé."],
		["portrait_7", "Quand une tache éclate, elle laisse de la couleur derrière elle. C'est tout ce qu'elle voulait."]]},
	{"k": "pate", "nom": "Pâté", "corps": "tache", "corps2": ["pate", "chat"], "vu": "pate_vu", "l": [
		["", "Une petite tache du bourg. Elle devait être un chat. Garance a fait une oreille, et puis l'encre a coulé."],
		["pate_vu", "Elle s'entraîne quand même : elle grimpe aux arbres. Personne ne lui a dit comment on redescend."],
		["pate", "Un peu d'orange, et la voilà : des oreilles, des rayures, une queue. Pâté est un chat. Un chat rond, mais un chat."]]},
	{"k": "gommes", "nom": "Les gommes", "corps": "gomme", "vu": "vu_gomme", "l": [
		["", "Elles effacent tout ce qui dépasse. Et tout dépasse. Avant cette nuit-là, personne n'en avait jamais vu une seule."],
		["cauchemar", "C'étaient les doutes de Garance. La nuit, ils grossissent. Le matin, ils tiennent dans une poche."]]},
	{"k": "mie", "nom": "Mie", "corps": "gomme", "taille": 0.95, "vu": "mie_vue", "l": [
		["", "Une gomme qui ne veut plus effacer. Elle marche les mains dans le dos, pour ne rien toucher."],
		["mie", "Sur une feuille noircie au fusain, une gomme peut dessiner. Elle a fait la lune. Personne ne lui avait dit qu'elle avait le droit."]]},
	{"k": "taillecrayons", "nom": "Les taille-crayons", "corps": "taillecrayon", "vu": "vu_taille", "l": [
		["", "Ils ne savent que tailler. Alors ils taillent : les crayons, les barrières, les gens."],
		["copeau", "Il suffisait de leur montrer un crayon qui en avait envie."]]},
	{"k": "copeau", "nom": "Copeau", "corps": "taillecrayon", "vu": "copeau_vu", "l": [
		["", "Un taille-crayon qui a honte. Tout ce qu'il touche devient plus petit."],
		["copeau", "Il a taillé le vieux grand crayon du chemin, qui n'écrivait plus depuis des années. Le copeau fait un escalier. Il est très fier de l'escalier."]]},
	{"k": "punaises", "nom": "Les punaises", "corps": "punaise", "vu": "vu_punaise", "l": [
		["", "Elles tenaient les dessins au mur. Il n'y a plus de dessins, alors elles piquent ce qui passe."],
		["pique", "Une punaise qui tient quelque chose ne pique plus personne. C'est vrai pour beaucoup de gens."]]},
	{"k": "pique", "nom": "Pique", "corps": "punaise", "vu": "pique_vue", "l": [
		["", "Elle gardait l'affiche de la Fête. Un coup de vent, et elle n'a plus rien tenu du tout."],
		["pique", "L'affiche est revenue, un peu froissée. Pique la tient par le coin, très droite. Elle ne la lâchera plus."]]},
	{"k": "cocottes", "nom": "Les cocottes", "corps": "@cocotte", "vu": "ici_livre", "taille": 1.5, "l": [
		["", "Des pages du Livre animé qui se sont pliées toutes seules pour aller voir ailleurs. Huit plis chacune."],
		["huitplis", "L'une d'elles se demandait ce qu'il y avait d'écrit à l'intérieur. Maintenant, elle sait."]]},
	{"k": "sepioles", "nom": "Les sépioles", "corps": "sepiole", "vu": "vu_sepiole", "l": [
		["", "Elles vivent dans le puits. Quand elles ont peur, elles lâchent leur encre. Et elles ont peur de tout."],
		["bonde_puits", "À sec, elles font la crêpe et attendent que ça passe. Outremer dit que c'est une sagesse."]]},
	{"k": "colles", "nom": "Les pots de colle", "corps": "colle", "vu": "vu_colle", "l": [
		["", "Quand Garance déchirait une feuille, ils la recollaient. Elle déchirait, ils recollaient. Et puis elle a arrêté de déchirer : elle effaçait."],
		["colle_ami", "Un pot de colle ne demande pas grand-chose. Quelqu'un. N'importe qui, mais quelqu'un."]]},
	{"k": "faufils", "nom": "Les Faufils", "corps": "faufil", "vu": "vu_faufil", "taille": 1.5, "l": [
		["", "Ils vivent derrière la toile, là où la lampe est basse et où les ombres sont très longues. On ne voit jamais qu'elles."],
		["faufil_vu", "Une petite bête dans le noir se fait une grande ombre, pour qu'on ne vienne pas voir. Tout le monde y croit. Même elle, un peu."],
		["faufil_ami", "Il fallait se faire plus petit que lui. Personne n'y avait pensé : d'habitude, on court."]]},
	{"k": "agrafeuses", "nom": "Les agrafeuses", "corps": "agrafeuse", "vu": "vu_agrafeuse", "l": [
		["", "Elles tenaient les pages du Livre. Garance en arrachait une, elles en remettaient deux. Il ne leur reste jamais que cinq agrafes, et elles les comptent tout haut."],
		["vu_barreau", "Elles visent mal, et elles visent fort. Le Livre tient encore debout, alors qui a raison ?"]]},
	{"k": "adhesifs", "nom": "Les rouleaux adhésifs", "corps": "adhesif", "vu": "vu_adhesif", "l": [
		["", "Sépia partait en morceaux. Alors ils ont fait le tour des maisons, et encore un tour, et encore un. Ils collent tout, pour que rien ne se perde."],
		["adhesif_fini", "Tout au bout du ruban, il y a quelqu'un de très léger, qui n'avait jamais vu dehors."]]},
	{"k": "cameleons", "nom": "Les caméléons", "corps": "cameleon", "vu": "vu_cameleon", "l": [
		["", "Garance les avait découpés avant de choisir la couleur. Elle a hésité si longtemps qu'ils ont pris celle de la table."],
		["cameleon_ami", "On lui a donné deux couleurs qui ne vont pas ensemble. Il a dit oui aux deux. Les autres sont venues toutes seules."]]},
	# ---- les grandes figures
	{"k": "buvards", "nom": "Les buvards", "corps": "buvard", "vu": "vu_buvard", "l": [
		["", "Des feuilles de buvard, échappées d'un bureau. Ils ne font pas mal : ils ont soif. Ils boivent dans les pots, et ils deviennent tout ronds."],
		["tampon", "Ils ont perdu leur tampon, et ils le cherchent partout. Il était sur la place haute de Sépia. Deux d'entre eux l'ont déjà retrouvé."]]},
	{"k": "tampon", "nom": "Le Grand Buvard", "corps": "tampon", "vu": "tampon_vu", "l": [
		["", "Le tampon du bureau de Garance. Il a si soif qu'il boit tout ce qu'on peint, et qu'il ne sent plus les coups."],
		["tampon", "La nuit du blanc, il a essayé de tout boire, pour sauver la ville. S'il en reste si peu, si on peut le gratter, c'est grâce à lui."],
		["tampon&chapitre5", "Il porte sur le ventre une lettre que Garance n'a jamais envoyée. Les gens de Sépia montent la lire avec un miroir, et un bout de pain."]]},
	{"k": "marine", "nom": "Marine", "corps": "marine", "taille": 0.62, "vu": "marine_vue", "l": [
		["", "La première chose que Garance ait peinte ici : une mer. Trop grande pour la corbeille. Alors on a posé un lac par-dessus, et on l'a oubliée."],
		["", "Elle a peur du noir. Le bleu brillait un peu, alors elle l'a pris dans ses bras, et elle ne l'a plus lâché."],
		["marine_amie", "Trois ronds de lumière, et elle a vu où elle habitait. Elle a rendu le bleu elle-même. Le lac entier est devenu de l'eau, et l'eau, c'est elle."]]},
	{"k": "roi", "nom": "Le Roi des taches", "corps": "roi", "vu": "roi_vu", "l": [
		["", "Il s'est assis sur la source du vert, et il ne veut plus bouger. Il a une couronne, et cinq pattes."],
		["terrier_0&terrier_1&terrier_2", "Il cachait trois trésors dans trois terriers : une pelote, un crayon mâchouillé, une pantoufle. Tous les trois étaient à elle."],
		["roi", "C'est le tout premier chien que Garance ait dessiné. Elle l'a barré de deux traits. Depuis, il se couronne tout seul."],
		["roi_nom", "Sous le dessin, elle avait écrit « chien ». Ocre lui a donné un vrai nom : %s. Un chien qui a un nom, ça suit quelqu'un. C'est la règle."]]},
	{"k": "fusain", "nom": "Fusain", "corps": "fusain", "vu": "fusain_parle", "l": [
		["", "Tout noir, et vivant quand même. Il dit que la couleur, c'est sale."],
		["duel_parle", "Son noir vient d'une branche de saule, passée au four. Le feu, il préfère qu'on le laisse dormir."],
		["fusain2", "Il sait faire le tour des choses. Il ne sait pas les remplir. Quand la forge s'est rallumée, elle lui a prêté des joues, et il n'a pas brûlé."],
		["fusain3", "Sur sa feuille, il y avait un mot : « Fusain. À finir. Lui faire des joues. » Il a attendu des années. Ce n'est plus la peine."]]},
	{"k": "doute", "nom": "Le cauchemar", "corps": "gomme", "vu": "cauchemar", "l": [
		["", "Une gomme grande comme une maison, qui dort devant le blanc. On ne la bat pas : on court."],
		["doute", "Au matin, il en reste une toute petite, assise au bord du lit. « Je ne voulais pas faire peur. C'est la nuit qui me fait grande. »"]]},
	{"k": "outremer", "nom": "Outremer", "corps": "outremer", "taille": 0.55, "vu": "outremer", "l": [
		["", "Garance l'a dessiné à six ans, sans mesurer. Il est plus long que le puits n'est large, alors il vit debout."],
		["bonde_puits", "L'eau du puits et l'eau du lac, c'est le même chemin. Il s'est retourné trois fois dans le lac, pour le plaisir."],
		["regate", "Un pêcheur l'attendait depuis l'enfance. Ils ne savaient pas qu'ils se manquaient."]]},
	{"k": "cobalt", "nom": "Cobalt", "corps": "pantin_cobalt", "vu": "cobalt_vu", "l": [
		["", "Astronome de jour. Il a compté quatre mille treize nuages, et pas une étoile : il a peur du noir. Neuf lampes, chez lui, même à midi."],
		["pendue_mine|pendue_fete|pendue_grandpays", "Une étoile tombée pend à son plafond. Il a éteint trois lampes pour mieux la voir. Il dit que c'est pour l'huile."],
		["nuit_ouverte", "Il a éteint la dernière. Ce n'était pas noir, c'était bleu. Bleu comme lui. Il a retourné le tableau tout seul."],
		["cobalt_fini", "Il dort, maintenant. Il rate quatre cents nuages chaque matin, et ça lui est bien égal."]]},
	{"k": "grenat", "nom": "Grenat", "corps": "pantin_grenat", "vu": "grenat_repond", "l": [
		["", "Aiguilleur de la Mine. Il sait où va chaque wagonnet, et jamais qui est dedans. Personne n'avait sonné depuis si longtemps qu'il les croyait vides."],
		["grenat_vu", "Garance a dessiné les rails et la cabine, avec lui dedans. Elle n'a pas pensé au voyageur. Alors il tend l'oreille, et il compte les rails."],
		["grenat_demande", "Il connaît la voie du haut par cœur : elle part de la forge, elle monte, et puis plus rien. Il n'a jamais su où elle finissait."],
		["grenat_voyage", "« Il y avait quelqu'un, dans le wagonnet ? » « Il y avait moi. » Il n'est pas remonté. Il attend tout le monde en bas, de face, une ardoise à la main."]]},
	{"k": "mouchette", "nom": "Mouchette", "corps": "@mouchette", "vu": "nuit_vue", "l": [
		["", "Un éteignoir de laiton, avec des pieds. Elle s'assoit sur les étoiles pour les souffler. Il y en a dix mille, et elle est vexée par chacune."],
		["mouchette_part", "Garance l'a dessinée un soir où elle voulait dormir. Et après, elle a peint tout le ciel. Mouchette n'a jamais fermé l'œil."],
		["cobalt_fini", "Elle a trouvé un tiroir, chez quelqu'un qui a peur du noir. Une seule étoile allumée, la plus petite. « Celle-là, ça va. »"]]},
	{"k": "plume", "nom": "Plume", "corps": "plume", "taille": 2.0, "haut": 0.6, "vu": "plume", "l": [
		["", "Un oiseau plié dans un coin de tableau déchiré. Il parle beaucoup et vole mal."],
		["porte_nord", "Il ne sait pas de quel tableau il vient. Il dit que ça lui est égal. Il le dit souvent."],
		["don_ailes", "Rémige, l'oiseau de la Nuit étoilée, a été pliée dans la même feuille que Plume. Elle est grande comme une maison. Depuis, Plume se tient plus droit."]]},
	{"k": "garance", "nom": "Garance", "corps": "garance", "vu": "mission", "l": [
		["", "Elle a peint une toile si grande qu'on peut marcher dedans. Il ne manquait qu'un tableau, le dernier, le plus beau."],
		["nuit", "Quelqu'un a soufflé la lampe. Au matin, il n'y avait plus une couleur, et elle n'était plus là. Personne ne sait pourquoi."],
		["chapitre4", "Son dernier tableau, elle l'a commencé, effacé, recommencé. Une nuit, le blanc a débordé de la toile. Personne ne l'a enlevée. Elle s'est cachée, quelque part dans ses propres tableaux."],
		["chapitre6", "On l'a retrouvée. La suite, tu la connais : tu y étais."]]},
]

# le nom que le Roi a reçu
const NOMS_ROI := ["Filou", "Cinq-Pattes", "Barbouille"]
static func nom_roi() -> String: return NOMS_ROI[clampi(int(Jeu.partie["choix"].get("roi", 0)), 0, 2)] if Jeu.fait("roi_nom") else "Le Roi des taches"

static func fiche(k: String) -> Dictionary:
	for f in TOUS: if f["k"] == k: return f
	return {}
static func connue(f: Dictionary, monde) -> bool: return monde.vrai(f["vu"])
static func lignes(f: Dictionary, monde) -> Array:      # ce que le carnet a déjà écrit sur lui
	if not connue(f, monde): return []
	return f["l"].filter(func(x): return x[0] == "" or monde.vrai(x[0])).map(func(x): return x[1] % nom_roi() if "%s" in x[1] else x[1])
static func total(f: Dictionary) -> int:                # (les fins au choix ne comptent que pour une)
	return f["l"].size() - (1 if f["k"] in ["vermeil", "lilas"] else 0)
static func corps(f: Dictionary) -> String:
	return f["corps2"][1] if f.has("corps2") and Jeu.fait(f["corps2"][0]) else f["corps"]
static func nom(f: Dictionary) -> String: return nom_roi() if f["k"] == "roi" else f["nom"]
static func finies(monde) -> int: return TOUS.filter(func(f): return lignes(f, monde).size() >= total(f)).size()
static func neuves(monde) -> Array:                     # celles où il y a quelque chose de nouveau à lire
	var lu: Dictionary = Jeu.partie["recits"]
	return TOUS.filter(func(f): return lignes(f, monde).size() > int(lu.get(f["k"], 0)))
static func lue(f: Dictionary, monde) -> void: Jeu.partie["recits"][f["k"]] = lignes(f, monde).size()

# de temps en temps, le carnet prévient qu'une histoire a avancé
static var _dit := {}
static func guette(monde) -> void:
	if Jeu.essais or monde.occupe or monde.histoire.scene or not Jeu.fait("nuit"): return
	var l := neuves(monde).filter(func(f): return int(_dit.get(f["k"], 0)) < lignes(f, monde).size())
	if l.is_empty(): return
	var debut := _dit.is_empty()
	for f in l: _dit[f["k"]] = lignes(f, monde).size()
	if debut and l.size() > 2: return                    # (on vient de charger une partie)
	Jeu.message.emit("Le carnet : l'histoire de %s" % nom(l[0]) if l.size() == 1 else "Le carnet : %d histoires avancent" % l.size(), 2.6)

# ================================================================ Mimosa : la recette
# Garance a oublié le goût des brioches (le grand portrait, premier souvenir). Trois personnes en gardent un morceau, sans le savoir.
const RECETTE := {
	"olive": [["olive", "La brioche du dimanche ? Garance m'en avait parlé, un jour. Elle m'a dit : « Dedans, il y a un été entier. Des milliers de fleurs, et pas un pétale. »"],
		["olive", "J'ai cru qu'elle se moquait. Des fleurs sans pétales ! Et puis elle a ajouté : « C'est une dame à rayures qui me l'a donné. »"]],
	"miel": [["miel", "La recette ? C'est un SECRET. Elle me l'a dit à l'oreille !"], ["miel", "« Il en faut trente. C'est rond, c'est lisse, ça porte une petite jupe de feuilles, et ça fait crac. »"],
		["miel", "J'en ai compté vingt-neuf. J'en ai peut-être mangé une."]],
	"safran": [["safran", "Dans les brioches ? Elle me l'a dit en riant, et je n'ai jamais compris : « Un fil rouge, tout petit, qui peint en jaune. »"],
		["safran", "Et elle me regardait, moi, comme si c'était drôle ! J'ai cherché pendant des années. Un fil rouge... Je ne vois pas du tout."]]}
static func recette(qui: String, his) -> bool:          # quelqu'un qui sait un morceau de la recette ? (vrai : il l'a dit)
	if not Jeu.fait("recette_vue") or Jeu.fait("recette") or Jeu.fait("recette_" + qui): return false
	await his.dit(RECETTE[qui])
	Jeu.faire("recette_" + qui)
	Jeu.son("vermillon", 0.9 + 0.1 * indices())
	Jeu.message.emit("La recette : %d / 3%s" % [indices(), "   — retourne voir Mimosa" if indices() == 3 else ""], 2.8)
	return true
static func indices() -> int: return RECETTE.keys().filter(func(k): return Jeu.fait("recette_" + k)).size()
static func mimosa(his) -> bool:
	if Jeu.fait("recette"):
		if int(Jeu.partie["cadeaux"].get("brioche", 0)) > 0 or not Jeu.fait("brioche_mangee"): return false
		await his.dit([["mimosa", "Tu l'as mangée ? Tu l'as vraiment mangée ? Tiens, une autre, toute chaude. Ne me dis pas si elle est bonne : je le sais !"]])
		_brioche(his)
		return true
	if not Jeu.fait("recette_vue"):
		if not Jeu.fait("portrait_0") or not Jeu.pigment("vert") or not Jeu.fait("boutique"): return false
		await his.dit([["mimosa", "Dis, Ocre. Mes brioches... Elles ont quel goût ?"], ["plume", "Elles sont délicieuses ! ...Enfin, je crois. Je suis en papier."],
			["mimosa", "Justement. Moi non plus, je ne sais pas. Je les fais comme sur le dessin. Elles sont belles, et elles n'ont le goût de rien."],
			["mimosa", "Personne n'ose me le dire. Mais je vois bien que Basile donne les siennes aux pigeons."],
			["mimosa", "Garance avait une recette. La vraie. Elle en a parlé à Olive, à Miel et à Safran. Un morceau à chacun, je crois. Tu veux bien leur demander ?"]])
		Jeu.faire("recette_vue")
		return true
	if indices() < 3:
		await his.dit([["mimosa", "Olive, Miel et Safran. Ils ne savent pas qu'ils savent, c'est ça qui est embêtant."]])
		return false
	await his.dit([["mimosa", "Tu as les trois ? Attends, je mets mon tablier du dimanche. Alors ! La farine, le beurre, les œufs, et..."]])
	var b := 0
	var l := [["Des milliers de fleurs, et pas un pétale. Une dame à rayures. C'est quoi ?", ["Du miel", "Du parfum", "Un bouquet"], 0],
		["Rond, lisse, une petite jupe de feuilles, et ça fait crac.", ["Des noix", "Des noisettes", "Des œufs"], 1],
		["Un fil rouge, tout petit, qui peint en jaune.", ["Du fil à coudre", "Une carotte", "Du safran"], 2]]
	for q in l:
		var bon: int = q[2]
		var r: int = await his.monde.ui.choix("mimosa", q[0], q[1]) if not Jeu.vite else bon if int(Jeu.reponse) != 9 else (bon + 1) % 3
		if r == bon: b += 1
	if b < 3:
		Jeu.son("menu", 0.6)
		await his.dit([["mimosa", "Voilà... On enfourne... On attend... Et..."], ["mimosa", ["Pouah ! On dirait un savon qui aurait fait un voyage.", "Ce n'est pas encore ça. Il y en a une de bonne, là-dedans, je la sens. Mais les autres la gênent !", "Presque ! PRESQUE ! Il y a une chose qui n'a rien à faire là."][b]],
			["plume", "Réfléchis bien, Ocre. Ils nous ont donné des devinettes. Et il y a des noms qui reviennent, dans ce bourg..."]])
		return true
	await _goute(his)
	return true
static func _goute(his) -> void:
	var m: Node3D = his.monde.trouve("mimosa")
	his._debut()
	if m:
		var d: Vector3 = (his.h.global_position - m.global_position).normalized()
		his.plan(m.global_position + d.rotated(Vector3.UP, 0.5) * 2.6 + Vector3.UP * 1.35, m.global_position + Vector3.UP * 0.95)
	await his.dit([["mimosa", "Du miel. Des noisettes. Et du safran ! ...Safran ! C'était LUI, le fil rouge !"], ["mimosa", "Bon. Je goûte. C'est idiot, j'ai peur."]])
	Jeu.couper_musique(0.8)
	await his.attend(1.0)
	await his.dit([["mimosa", "..."], ["mimosa", "...Oh."]])
	if m: m._joie = 2.2; m.corps.mine("sourire", 1.3); Formes.particules(his.monde.lieu, m.global_position + Vector3.UP * 1.2, Color("ffd98a"), 40, 5.0, 0.14)
	Jeu.son("eclat", 0.9)
	Jeu.musique(his.monde.air())
	await his.dit([["mimosa", "C'est BON ! Ocre, c'est bon ! C'est chaud, et ça croque, et on dirait un dimanche !"], ["mimosa", "Toutes ces années, je croyais que c'était moi. Que je ne savais pas faire."],
		["plume", "Elle avait un rhume, ce jour-là. Elle n'a jamais osé te le dire."], ["mimosa", "Un RHUME ? ...Ah, elle va m'entendre. Avec une brioche. Une grosse."],
		["mimosa", "Tiens, mets celle-là dans ta poche. Une brioche qui a du goût, ça relève quelqu'un. Et quand tu l'auras mangée, reviens en chercher une autre."]])
	Jeu.faire("recette")
	_brioche(his)
	his._fin()
	his.monde.ui.nouveau("Une brioche en poche", "La vraie brioche de Mimosa", "Rien à faire", "Quand il ne te reste plus aucun point de vie, Ocre la croque et se relève. Mimosa t'en redonne une quand tu veux.")
static func _brioche(his) -> void:
	Jeu.partie["cadeaux"]["brioche"] = 1
	Jeu.son("eclat", 1.2)
	Jeu.compte_change.emit()
	Jeu.sauver()
	if Jeu.fait("brioche_mangee"): Jeu.message.emit("Une brioche en poche", 2.4)
static func croque(h) -> bool:                          # plus un seul point de vie : la brioche ? (heros.gd)
	if int(Jeu.partie["cadeaux"].get("brioche", 0)) < 1: return false
	Jeu.partie["cadeaux"]["brioche"] = 0
	Jeu.faire("brioche_mangee")
	h.vie = mini(2, h.vie_pleine()); h.invincible = maxf(h.invincible, 2.5)
	Jeu.son("eclat", 1.1); Jeu.son("vermillon", 0.8)
	Formes.particules(h.niveau.lieu, h.global_position + Vector3.UP, Color("ffd98a"), 34, 5.0, 0.13)
	Jeu.message.emit("La brioche de Mimosa ! Ocre se relève.", 3.2)
	Jeu.compte_change.emit()
	return true

# ================================================================ Carmin et Vermeil : le bouquet
static func _choix(his, qui: String, q: String, l: Array) -> int: return await his.monde.ui.choix(qui, q, l)
static func vermeil(his) -> bool:                       # à la Fête, après le grand bouquet
	if his.monde.nom == "fete" and Jeu.fait("bouquet") and await Nuit.compas(his): return true
	if not Jeu.fait("chapitre3") or his.monde.nom != "fete" or Jeu.fait("bouquet") or Jeu.fait("bouquet_dit") and not Jeu.fait("bouquet_carmin"): return false
	if not Jeu.fait("bouquet_vu"):
		await his.dit([["vermeil", "Approchez, approch... Ah, c'est toi. Dis donc. Le bouquet, l'autre soir."], ["vermeil", "Il y avait vingt ballons, sur mon stand. Il en reste quatre. Tu veux savoir où sont les autres ? BOUM. Voilà où ils sont."],
			["vermeil", "Tu peux dire à Carmin, de ma part, que c'était TROP. Trop fort, trop rouge, trop tout. Je ne lui parle plus. Dis-le-lui."]])
		Jeu.faire("bouquet_vu"); Jeu.faire("bouquet_dit")
		return true
	if Jeu.fait("bouquet_secret"):
		await his.dit([["vermeil", "Tu ne lui as rien dit, hein ? Pour... la chose. Que je t'ai dite."]])
		return true
	var r: int = await _choix(his, "vermeil", "Alors ? Elle a dit quoi ?", ["« Il n'a qu'à vendre des chaussettes »", "Elle a l'air triste, tu sais"])
	if r == 0: await his.dit([["vermeil", "Des CHAUSSETTES ?"], ["vermeil", "...C'est vrai que ça ne fait pas de bruit, une chaussette."]])
	else: await his.dit([["vermeil", "Triste ? Carmin ? Elle ne sait même pas l'écrire, ce mot-là."], ["vermeil", "...Triste comment ?"]])
	await his.dit([["vermeil", "Approche. Plus près. Je vais te dire une chose, et tu ne la répètes pas."], ["vermeil", "J'ai peur du bruit. Depuis toujours. Les pétards, l'orage, les portes. Un forain ! Tu imagines ? Alors je crie plus fort, et comme ça, je n'entends plus rien."],
		["plume", "Oh. Moi, j'ai peur des ciseaux. Ça ne se dit pas non plus."], ["vermeil", "Ce que j'aimerais, une fois, c'est une nuit de lanternes. Plein de lumières qui montent. Et pas un bruit."]])
	Jeu.faire("bouquet_secret")
	return true
static func carmin(his) -> bool:
	if his.monde.nom == "fete" and Jeu.fait("bouquet") and await Nuit.compas(his): return true
	if his.monde.nom != "fete" or not Jeu.fait("bouquet_dit") or Jeu.fait("bouquet"): return false
	if not Jeu.fait("bouquet_carmin"):
		var r: int = await _choix(his, "carmin", "Il t'envoie, c'est ça ? Il a dit quoi, l'autre moulin à paroles ?", ["Que c'était trop fort", "Que c'était très beau"])
		if r == 0: await his.dit([["carmin", "TROP FORT ? C'est un feu d'artifice ! Tu voulais que je le fasse en chuchotant ?"]])
		else: await his.dit([["carmin", "Vermeil a dit ça ? ...Tu mens très mal, petit. Mais c'est gentil."], ["carmin", "Il a dit « trop ». Il dit toujours « trop ». Je le connais depuis le même pot de peinture !"]])
		await his.dit([["carmin", "Réponds-lui que s'il veut du silence, il n'a qu'à vendre des chaussettes. Voilà. Mot pour mot."], ["carmin", "..."], ["carmin", "C'est vrai qu'il n'est pas venu me voir, après. D'habitude, il vient."]])
		Jeu.faire("bouquet_carmin")
		return true
	if not Jeu.fait("bouquet_secret"):
		await his.dit([["carmin", "Tu lui as dit, pour les chaussettes ? Et il a fait quelle tête ?"]])
		return true
	var c: int = await _choix(his, "carmin", "Alors, il boude toujours ? Parle, toi ! Tu sais quelque chose, ça se voit à ton béret.", ["Il a peur du bruit", "Demande-lui, toi"])
	if c == 0: await his.dit([["carmin", "Peur... du bruit ? Vermeil ?"], ["carmin", "Il était au premier rang. À CHAQUE fois. Il applaudissait. Il était tout blanc, et je croyais que c'était la lumière."], ["carmin", "Il aurait pu le dire ! ...J'aurais pu demander."]])
	else: await his.dit([["carmin", "Lui demander ? Moi ? Comme ça, avec des mots ?"], ["carmin", "...VERMEIL ! C'EST QUOI, LE PROBLÈME ?"], ["vermeil", "ÇA ! C'EST ÇA, LE PROBLÈME !"], ["carmin", "...Oh."]])
	var f: int = await _choix(his, "carmin", "Bon. Il y a une autre fête, ce soir. C'est toi qui décides, moi, je n'ai plus les idées claires.", ["Un grand bouquet, tous ensemble", "Une nuit de lanternes, sans un bruit"])
	Jeu.partie["choix"]["fete"] = f
	Jeu.faire("bouquet"); Jeu.faire(["bouquet_fort", "bouquet_doux"][f])
	await _nuit_de_fete(his, f)
	return true
static func _nuit_de_fete(his, f: int) -> void:
	his._debut()
	var ciel = ObjetsH.ciel(his.monde)
	if f == 0: await his.dit([["carmin", "Un bouquet ! Mais pas n'importe comment. Vermeil ! Viens là. Tiens, du coton. Dans les oreilles. Et tu me donnes la main."], ["vermeil", "Je n'ai pas p..."], ["carmin", "Je sais. C'est moi qui ai peur que tu t'en ailles."]])
	else: await his.dit([["carmin", "Sans un bruit... Moi, sans un bruit. Bon. BON ! ...Pardon. Bon."], ["carmin", "Donne-moi tes allumettes, Vermeil. Les petites. Je vais les allumer une par une."]])
	if ciel:
		ciel.fete()
		var p: Vector3 = his.h.global_position
		his.plan(p + Vector3(0.0, 1.6, 5.5), p + Vector3(0.0, 9.0, -14.0))
		await his.attend(7.0)
	if f == 0: await his.dit([["vermeil", "..."], ["vermeil", "C'est joli, en fait. Quand on n'est pas tout seul dessous."], ["carmin", "Je vais en faire de plus petites. Des qui font « pof »."]])
	else: await his.dit([["vermeil", "..."], ["plume", "Il ne dit rien. C'est la première fois !"], ["carmin", "On les entend monter. Tu entends ? Moi, je n'avais jamais entendu le ciel."]])
	Habitants.donner({"perles": 6}, his.monde)
	his._fin()
	his.monde.cam.derriere()
	await Nuit.compas(his)

# ================================================================ le Roi des taches : un nom, et un compagnon
static func roi(his) -> bool:
	if not Jeu.fait("roi"): return false
	if not Jeu.fait("roi_nom"):
		if not Jeu.a_couleur("vert") or not Jeu.fait("roi_parle"):
			Jeu.faire("roi_parle")
			return false
		await his.dit([["roi", "Dis. Tu as un nom, toi. « Ocre ». C'est court, c'est joli. Quelqu'un te l'a donné."], ["roi", "Moi, elle a écrit « chien », sous le dessin. Et puis elle l'a barré aussi."],
			["roi", "« Le Roi des taches », c'est moi qui l'ai trouvé. Je me suis couronné tout seul, un mardi. Il n'y avait personne."]])
		var r: int = await _choix(his, "roi", "Un nom, ça ne se prend pas. Ça se reçoit. Tu m'en donnes un ?", NOMS_ROI)
		Jeu.partie["choix"]["roi"] = r
		Jeu.faire("roi_nom")
		var x: Node3D = his.monde.get_tree().get_first_node_in_group("roi")
		if x: Formes.particules(his.monde.lieu, x.global_position + Vector3.UP * 1.6, Color("f0b93a"), 40, 7.0, 0.15)
		Jeu.son("eclat", 0.8); Jeu.son("chien", 0.8)
		await his.dit([["roi", ["Filou. Filou... FILOU !", "Cinq-Pattes. Cinq... Mais oui. MAIS OUI ! C'est exactement ça !", "Barbouille. Bar-bouille. Ça chatouille en dedans, quand on le dit."][r]], ["roi", ["C'est un nom qui court. Ça tombe bien, j'ai une patte d'avance.", "Elle avait honte de la cinquième. Toi, tu l'as mise dans mon nom.", "C'est ce qu'elle a fait, non ? Elle a barbouillé. Et moi, je suis là."][r]],
			["roi", "Un chien qui a un nom, ça suit quelqu'un. C'est la règle. Et j'ai du flair, tu sais ! Je sens la peinture à travers les murs."]])
		_suit(his, true)
		his.monde.ui.nouveau("Un compagnon", nom_roi(), "Parle-lui pour qu'il te suive, ou pour qu'il rentre", "Dehors, il trotte à côté de toi. Quand il s'arrête, la truffe tendue, il y a quelque chose de caché par là.")
		return true
	if Jeu.fait("roi_suit"): return false
	var s: int = await _choix(his, "roi", ["Ouaf. Pardon, ça m'échappe. On y va ?", "MMMH. Ça sent la perle, par là-bas. Tu m'emmènes ?"][his.suite("roi", 2)], ["Viens, %s !" % nom_roi(), "Plus tard"])
	if s == 0: _suit(his, true)
	return true
static func _suit(his, oui: bool) -> void:
	if oui: Jeu.faire("roi_suit")
	else: Jeu.partie["etapes"].erase("roi_suit")
	Jeu.son("chien", 1.1)
	Jeu.sauver()
	ObjetsH.chien(his.monde)
static func compagnon(his, c: Node3D) -> void:          # on parle au chien qui nous suit
	Jeu.son("parle")
	var q: String = c.piste()
	if q != "" and his.suite("piste", 2) == 0: await his.dit([["roi", q]])
	if await _choix(his, "roi", ["On continue ?", "Tu me grattes derrière la couronne ?", "Je sens douze choses à la fois. C'est merveilleux."][his.suite("chien", 3)], ["On continue !", "Rentre à la maison"]) == 1: _suit(his, false)

# ================================================================ Lilas : l'ombre décousue
static func lilas(his) -> bool:
	if not Jeu.fait("lilas") or Jeu.fait("ombre_lilas") or his.monde.nom != "bourg": return false
	if not Jeu.fait("ombre_lilas_vue"):
		await his.dit([["lilas", "...quatorze, quinze... Hein ? Je ne dormais pas. Je réfléchissais allongé."], ["lilas", "Regarde par terre. Derrière moi. Tu ne remarques rien ?"], ["plume", "Il n'y a rien. ...Il n'y a RIEN ! Où est ton ombre ?"],
			["lilas", "Décousue. Je me suis assoupi au soleil, et quand j'ai ouvert l'œil, elle tournait au coin de la rue. Moi qui couds celles des autres !"],
			["lilas", "Elle se promène dans le bourg. Je l'appelle, elle ne m'entend pas : on ne parle à une ombre que si on en est une. Toi, tu sais faire."]])
		Jeu.faire("ombre_lilas_vue")
		his.monde.poser_genre("ombre_lilas")
		return true
	await his.dit([["lilas", "Elle file au ras du sol, du côté de la place. Couche-toi dans la tienne, et rattrape-la. Moi, je... je vais m'asseoir une minute."]])
	return true
static func ombre_rattrapee(his, n: int) -> void:        # une fois, deux fois, trois fois
	if n < 3:
		Jeu.message.emit(["« Laisse-moi ! Je me promène ! »", "« Tu cours bien, pour quelqu'un qui a une épaisseur. »"][n - 1], 2.6)
		return
	his._debut()
	await his.dit([["ombre", "D'accord. D'accord ! Je suis essoufflée. Je ne savais pas que je pouvais."], ["ombre", "Il t'envoie me chercher ? Il s'est aperçu que je n'étais plus là, alors. Combien de temps il a mis ?"],
		["ombre", "Il regarde l'ourlet. Il regarde le bouton. Toute sa vie, il a cousu des ombres, et il n'a jamais regardé la sienne."]])
	var r: int = await _choix(his, "ombre", "Je fais quoi, moi ? Je rentre ?", ["Rentre. Il te cherche partout.", "Tu as le droit de te promener"])
	Jeu.partie["choix"]["ombre"] = r
	Jeu.faire("ombre_lilas"); Jeu.faire(["ombre_rentree", "ombre_libre"][r])
	var l: Node3D = his.monde.trouve("lilas")
	if r == 0: await his.dit([["ombre", "Partout ? Lui ? Il s'est endormi combien de fois en cherchant ?"], ["plume", "Trois. Mais il s'est réveillé trois fois aussi."], ["ombre", "...Bon. Mais je veux un joli point. Et qu'il me dise bonjour, le matin."]])
	else: await his.dit([["ombre", "Le droit ? ...Personne ne me l'avait dit comme ça."], ["ombre", "Je passerai le voir. Le soir, quand on s'allonge. Dis-lui que je ne suis pas fâchée. Je suis longue, c'est tout."]])
	if l: his.h.placer(l.global_position + l.global_basis.z * 2.2 + Vector3.UP * 0.2, l.rotation.y + PI); his.plan(l.global_position + l.global_basis.z * 3.4 + Vector3(1.4, 1.5, 0), l.global_position + Vector3.UP * 0.8)
	await his.attend(0.4)
	if r == 0: await his.dit([["lilas", "Te voilà ! Te... Bonjour. Bonjour, toi. Ne bouge pas. Seize points, et le plus beau fil."], ["lilas", "Elle est plus grande que dans mon souvenir. Je ne l'avais jamais bien regardée."]])
	else: await his.dit([["lilas", "Elle ne revient pas ? Ah."], ["lilas", "...Elle a raison. On n'attache pas quelqu'un pour ne pas le regarder. Je lui garde une chaise."]])
	await his.dit([["lilas", "Tiens. Il me reste du fil d'ombre. Ça ne casse pas, ça ne se voit pas, et ça tiendrait une baleine. Ça servira à quelqu'un."]])
	Jeu.faire("fil_ombre")
	Habitants.donner({"perles": 5}, his.monde)
	his._fin()
	ObjetsH.ombre_lilas_range(his.monde)

# ================================================================ Indigo : le poisson trop grand
static func indigo(his) -> bool:
	if his.monde.nom == "vallee": await _indigo_lac(his); return true
	if not Jeu.fait("bonde_puits"):
		if not Jeu.fait("indigo") : Jeu.faire("indigo"); return false
		Jeu.faire("indigo_reve")
		var n: int = his.suite("indigo", 3)
		if n == 2: return false
		await his.dit([[["indigo", "Tu sais ce que je pêche ? Pas des poissons. UN poisson."], ["indigo", "J'avais cinq ans. Il est passé sous la barque de mon père. Bleu. Long comme la rue. Il m'a regardé."], ["indigo", "On m'a dit que c'était un nuage. J'ai fini par dire que c'était un nuage."]],
			[["indigo", "Mon bateau ? Il est solide. Il est prêt. Il est prêt depuis neuf ans."], ["indigo", "C'est juste que derrière le lac, je ne sais pas ce qu'il y a. Alors je reste devant."]]][n])
		return true
	if not Jeu.fait("indigo_sait"):
		Jeu.faire("indigo_reve")
		await his.dit([["plume", "Indigo ! INDIGO ! Un poisson bleu, long comme la rue, ça te dit quelque chose ?"], ["indigo", "...C'était un nuage."], ["plume", "Il s'appelle Outremer ! Il vivait dans le puits ! Il fait la planche dans le lac de la Vallée, et il ÉTERNUE !"],
			["indigo", "..."], ["indigo", "Attends. Il faut que je m'assoie."], ["indigo", "Il existe. Il m'a regardé, et il existe. ...J'y vais. Le lac de la Vallée. J'y vais ! Aujourd'hui !"]])
		Jeu.faire("indigo_sait")
		if not Jeu.fait("fil_ombre"): await _il_faut_un_fil(his); return true
	if not Jeu.fait("fil_ombre"): await _il_faut_un_fil(his); return true
	if not Jeu.fait("indigo_part"):
		await his.dit([["indigo", "Du fil d'ombre ? Le fil de Lilas ? Avec ça, je pourrais tirer la place entière."], ["indigo", "Alors je n'ai plus d'excuse. C'est embêtant, je les avais bien rangées."], ["indigo", "Par l'eau, c'est tout le même chemin, il a dit ? Bon. Rejoins-moi là-bas. Si je ne suis pas là... attends-moi un peu."]])
		Jeu.faire("indigo_part")
		Jeu.message.emit("Indigo t'attend au lac de la Vallée du Miroir", 4.0)
	else: await his.dit([["indigo", "Je charge le bateau. Vas-y, je suis juste derrière. Enfin, devant. Par l'eau."]])
	return true
static func _il_faut_un_fil(his) -> void:
	await his.dit([["indigo", "Seulement, il me faut un fil. Pas pour l'attraper ! Pour qu'il me tire. Sinon, dans le courant, je recule."], ["indigo", "Et mes fils cassent. Il en faudrait un qui ne casse pas. %s" % ("Lilas doit avoir ça." if Jeu.pigment("violet") else "Lilas aurait ça. Mais il ne bouge plus, le pauvre.")]])
static func _indigo_lac(his) -> void:
	if not Jeu.fait("regate"):
		if not Jeu.fait("regate_vue"):
			await his.dit([["indigo", "Tu vois ? Je suis venu. J'ai fermé les yeux les trois premiers virages, mais je suis venu."], ["indigo", "Et il est là. Il est LÀ. Il m'a dit : « Tu as grandi. »"], ["indigo", "Il veut bien me tirer, avec le fil. Moi, je tiens la corde. Il me faut quelqu'un pour la barre."]])
			Jeu.faire("regate_vue")
	var l := ["On y va !", "Pas tout de suite"]
	if await _choix(his, "indigo", "Trois tours de l'île, entre les bouées ? Toi, tu barres." if not Jeu.fait("regate") else "On remet ça ? Ton record, c'est %d bouées sur %d." % [int(Jeu.partie["choix"].get("regate", 0)), ObjetsH.BOUEES], l) != 0: return
	ObjetsH.regate(his.monde)
static func regate_finie(his, n: int) -> void:
	var avant := int(Jeu.partie["choix"].get("regate", 0))
	Jeu.partie["choix"]["regate"] = maxi(avant, n)
	var premiere := not Jeu.fait("regate")
	Jeu.faire("regate")
	if premiere:
		await his.dit([["indigo", "HAHA ! Tu as vu ? TU AS VU ? On a volé ! Le bateau ne touchait plus l'eau !"], ["outremer", "Tu cries comme quand tu avais cinq ans."], ["indigo", "Tu te souviens de moi ?"],
			["outremer", "Tu m'as fait coucou. Personne ne m'avait fait coucou. J'ai attendu que tu repasses."], ["indigo", "...Moi aussi."], ["indigo", "Je crois que je ne vais plus pêcher. Je vais juste venir. Avec deux sandwiches."]])
		Habitants.donner({"perles": 8}, his.monde)
	else: await his.dit([["indigo", ["On a pris l'eau, mais avec élégance.", "Pas mal ! Il a accéléré, dans le virage, tu as senti ?", "PARFAIT ! Toutes les bouées ! Il en a fait des bulles !"][0 if n < ObjetsH.BOUEES / 2 else 1 if n < ObjetsH.BOUEES else 2]]])
	if n == ObjetsH.BOUEES and not Jeu.fait("regate_parfaite"):
		Jeu.faire("regate_parfaite")
		await his.dit([["indigo", "Un tour parfait... Tiens. C'est la casquette de mon père. Il disait que c'était un nuage, lui aussi. Elle te va mieux qu'à moi."]])
		ObjetsH.donne_chapeau("casquette", his.monde)

# ================================================================ Pistache : la colline oubliée
static func pistache(his) -> bool:
	if his.monde.region != "collines" or not Jeu.a_couleur("vert") or Jeu.fait("colline") or not Jeu.fait("pistache"): return false
	if not Jeu.fait("colline_vue"):
		if not Jeu.a("eclats", "collines", 4) and not Jeu.fait("chapitre3"): return false
		await his.dit([["pistache", "Je t'ai dit qu'on s'y faisait. Au verger qui flotte. Ce n'est pas vrai."], ["pistache", "Chaque matin, j'ouvre ma porte, et il y a du vide. Je voudrais descendre de chez moi à pied. Une fois. Avec les mains dans les poches."],
			["pistache", "Et tu sais quoi ? Garance ne l'avait pas oubliée, ma colline. Elle l'a tracée ! Au crayon, sous le verger. Il y a encore ses quatre repères."],
			["pistache", "Du vert sur les quatre, et la colline pousse. Seulement, un trait tout seul, ça ne tient pas : ça retombe. Il faut les quatre avant que le premier s'efface."]])
		Jeu.faire("colline_vue")
		return true
	await his.dit([["pistache", "Quatre repères, sous le verger. Regarde d'abord où ils sont, et cours après ! Si le premier retombe, on recommence, ce n'est pas grave."]])
	return true
static func colline_finie(his) -> void:
	Jeu.faire("colline")
	his._debut()
	await his.attend(2.6)
	await his.dit([["plume", "Elle monte ! Elle monte jusqu'au verger !"], ["pistache", "Ma colline... C'est ma colline. Elle est un peu bossue."], ["pistache", "Elle est parfaite. Regarde : les mains dans les poches !"]])
	Habitants.donner({"perles": 5}, his.monde)
	his._fin()

# ================================================================ les brouillons qui ont un nom
static func pate(his, x: Node3D) -> void:
	Jeu.son("parle")
	if Jeu.fait("pate"):
		await his.dit([[["pate", "Miaou. ...C'est bien, comme ça ? Je m'entraîne."]], [["pate", "J'ai dormi au soleil pendant trois heures. C'est un vrai travail."]], [["pate", "J'ai vu un moineau. Il m'a vue. On a décidé que non."]],
			[["pate", "Le grand chien des Collines m'a dit bonjour. Je lui ai tourné le dos. Il paraît que c'est poli."] if Jeu.fait("roi_nom") else ["pate", "Je retombe sur mes pattes ! Presque ! Une fois sur deux !"]]][his.suite("pate", 4)])
		return
	if not Jeu.fait("pate_vu"):
		await his.dit([["pate", "Aïe. ...Merci. Je ne savais pas comment on descend."], ["plume", "Attention, Ocre, c'est une tache ! ...Mais elle n'attaque pas."],
			["pate", "Je ne suis pas une tache. Je suis un chat. Garance m'a fait une oreille, elle a trempé sa plume, et PLOC."], ["pate", "Un chat, ça grimpe. Alors je grimpe. C'est le reste que je n'arrive pas à faire."],
			["pate", "Je m'appelle Pâté. C'est ce qu'elle a dit en me voyant : « Oh non, un pâté ! » C'est joli, non ?"]])
		Jeu.faire("pate_vu")
	if not Jeu.a_couleur("orange"): await his.dit([["pate", "Je devais être rousse. Rousse avec des rayures. Si tu trouves de l'orange, un jour... Moi, je ne bouge pas. Les chats, ça attend."]])
	else: await his.dit([["pate", "De l'orange ! Tu as de l'ORANGE ! Vite, vite ! Attends. Je ferme les yeux. Vas-y !"]])
static func pate_peinte(his, x: Node3D) -> void:
	his._debut()
	var p := x.global_position
	var d: Vector3 = (his.h.global_position - p).normalized()
	his.plan(p + d.rotated(Vector3.UP, 0.6) * 2.4 + Vector3.UP * 1.1, p + Vector3.UP * 0.5)
	await his.attend(1.6)
	await his.dit([["pate", "C'est fini ? J'ai des oreilles ? J'ai DES oreilles ! Et ça, derrière, qui bouge, c'est à moi ?"], ["plume", "C'est une queue. C'est une très belle queue."],
		["pate", "Je suis un chat. Je suis un chat ! Je... je ne sais pas quoi faire. Qu'est-ce que ça fait, un chat, quand c'est content ?"], ["plume", "Ça ronronne, je crois."]])
	Jeu.son("ronron")
	await his.dit([["pate", "Rrrrrr... Oh. Ça marche tout seul."], ["pate", "Tiens. C'est à moi, mais j'en ai deux paires, maintenant. Une vraie, et celle que je m'étais faite pour m'entraîner."]])
	Jeu.faire("pate")
	ObjetsH.donne_chapeau("chat", his.monde)
	his._fin()

static func mie(his, x: Node3D) -> void:
	Jeu.son("parle")
	if Jeu.fait("mie"):
		await his.dit([[["mie", "Je l'ai regardée toute la nuit. La lune. Elle ne bouge pas. C'est la première chose que je fais qui reste."]], [["mie", "J'ai montré la page aux autres gommes. Il y en a une qui veut essayer un mouton."]], [["mie", "Effacer, c'est enlever ce qui cache. C'est ce que je leur dis. Elles réfléchissent."]]][his.suite("mie", 3)])
		return
	if not Jeu.fait("mie_vue"):
		await his.dit([["mie", "N'approche pas ! Enfin... approche, mais ne me touche pas. J'efface."], ["plume", "Une gomme qui s'excuse ? Ça, c'est nouveau."], ["mie", "Je m'appelle Mie. On m'a appris à effacer ce qui dépasse. Mais tout dépasse ! Une oreille, ça dépasse. Un arbre, ça ne fait que ça !"],
			["mie", "Alors j'ai arrêté. Je me tiens à côté de cette feuille, parce qu'elle est déjà toute noire : quelqu'un de fâché a passé son fusain dessus. Ici, je ne peux rien abîmer."],
			["mie", "...Sauf que l'autre jour, j'ai glissé. Et ça a fait un trait. Un trait BLANC. J'ai eu peur, je n'ai pas recommencé."]])
		Jeu.faire("mie_vue")
	var r: int = await _choix(his, "mie", "Il y a des petits points numérotés, dessous. Tu les vois ? Si tu marches devant... je pourrais glisser derrière toi.", ["Suis-moi !", "Pas maintenant"])
	if r == 0: x.commence()
static func mie_finie(his, x: Node3D) -> void:
	his._debut()
	x.page.montre()
	var c: Vector3 = x.page.global_position
	his.plan(c + Vector3(0, 13.5, 8.5), c + Vector3(0, 0, 0.6))
	await his.attend(2.4)
	await his.dit([["mie", "..."], ["mie", "C'est une lune."], ["plume", "Et un bateau ! Et des étoiles ! Tu les as dessinées avec du RIEN !"], ["mie", "Je n'ai rien ajouté. J'ai juste enlevé le noir qui était devant."],
		["mie", "Alors... c'était là-dessous depuis le début ? Et ça sert à ça, une gomme ?"], ["mie", "Il faut que j'aille le dire aux autres. Tiens, c'est un bout de moi. Ne t'inquiète pas, ça repousse. Ça sert à montrer la lumière."]])
	Jeu.faire("mie")
	Habitants.donner({"perles": 6}, his.monde)
	his._fin()

static func copeau(his, x: Node3D) -> void:
	Jeu.son("parle")
	if Jeu.fait("copeau"):
		await his.dit([[["copeau", "Il écrit ! La nuit, je l'entends. Il écrit son nom, partout. Il l'avait oublié."]], [["copeau", "Un autre crayon est venu me voir. Il a demandé si ça faisait mal. J'ai dit : « Seulement si on ne te demande pas ton avis. »"]], [["copeau", "Tu as pris l'escalier ? C'est MON escalier. C'est un copeau, mais c'est aussi un escalier."]]][his.suite("copeau", 3)])
		return
	if not Jeu.fait("copeau_vu"):
		await his.dit([["copeau", "Ne reste pas devant moi, s'il te plaît. Quand il y a quelqu'un devant, je fonce. C'est plus fort que moi."], ["plume", "Il prévient ! Les autres ne préviennent jamais."],
			["copeau", "Je suis un taille-crayon. Tout ce que je touche devient plus petit. J'ai taillé une barrière, un banc, et le chapeau de Sienne. Elle a dit que ce n'était pas grave. Elle avait un tout petit chapeau."],
			["copeau", "Et lui, là, le grand crayon : il n'a plus de mine. Il n'écrit plus depuis des années. Il voudrait bien, lui ! Mais moi, dès que je le regarde, j'ai peur de tout gâcher, et je vise à côté."]])
		Jeu.faire("copeau_vu")
	var r: int = await _choix(his, "copeau", "Si tu te mets derrière lui, moi, je fonce sur toi, et... il est au milieu. Trois tours, je crois. Un de chaque côté.", ["Vas-y, fonce !", "Attends un peu"])
	if r == 0: x.commence()
static func copeau_fini(his, x: Node3D) -> void:
	his._debut()
	var c: Vector3 = x.crayon.global_position
	his.plan(c + Vector3(8.0, 5.5, 11.0), c + Vector3(0, 4.2, 0))
	x.crayon.pointe()
	await his.attend(3.2)
	await his.dit([["copeau", "Il... il a une pointe. Il est plus petit, mais il a une POINTE !"], ["plume", "Regarde le copeau ! Il fait le tour, il monte jusqu'en haut !"], ["copeau", "Je n'ai rien gâché. Il me l'avait demandé, et je n'ai rien gâché !"],
		["copeau", "Je t'en ai gardé un. Un beau. Il s'enroule. Tu peux le mettre sur la tête, si tu veux. Moi, c'est ce que je fais."]])
	Jeu.faire("copeau")
	ObjetsH.donne_chapeau("copeau", his.monde)
	his._fin()

static func pique(his, x: Node3D) -> void:
	Jeu.son("parle")
	if Jeu.fait("pique"):
		await his.dit([[["pique", "Je tiens. Tu vois ? Je tiens. Il y a eu du vent, hier. J'ai tenu."]], [["pique", "Les gens s'arrêtent pour lire. Ils ne me regardent pas. C'est comme ça qu'on sait que je travaille bien."]]][his.suite("pique", 2)])
		return
	if Jeu.fait("affiche"):
		await his.dit([["pique", "C'est elle ! C'est mon affiche ! Elle est froissée. Ça ne fait rien. Donne, donne !"]])
		await x.epingle()
		return
	if not Jeu.fait("pique_vue"):
		await his.dit([["pique", "Ne me marche pas dessus. Enfin, si tu veux. Je ne sers plus à rien."], ["pique", "Je suis Pique. Je tenais l'affiche de la Fête, là, sur ce panneau. Une belle. Un coup de vent, une seconde d'inattention, et..."],
			["plume", "Elle est là-bas ! La feuille, qui vole ! Elle se pose, et dès qu'on approche, elle repart !"], ["pique", "Elle a pris goût au vent. Mais une feuille, ça se fatigue. Ne la lâche pas des yeux, et elle finira par se poser pour de bon."]])
		Jeu.faire("pique_vue")
		x.lache()
	else: await his.dit([["pique", "Elle se fatigue à chaque envol. Cours après, et ne la laisse pas souffler !"]])
static func pique_finie(his) -> void:
	await his.dit([["pique", "Voilà. Un coin. Je tiens. Je TIENS !"], ["plume", "« Ce soir, grande fête. On n'attend que vous ! » C'est l'écriture de Garance."], ["pique", "Je n'avais jamais lu ce qui était écrit. J'étais trop occupée à tenir."],
		["pique", "Dis aux autres punaises qu'il reste des murs. Tiens, prends ça. C'est ce que les gens laissent tomber en levant la tête."]])
	Habitants.donner({"perles": 6}, his.monde)

static func huitplis(his, x: Node3D) -> void:
	Jeu.son("parle")
	if Jeu.fait("huitplis"):
		await his.dit([[["huitplis", "« Ne pas déplier. » Je me le répète, le soir. C'est la plus belle phrase du monde."]] if Jeu.partie["choix"].get("huitplis", 0) != 0 else [["huitplis", "Je me suis repliée toute seule ! Neuf plis, cette fois. Le neuvième, c'est pour la queue."]]][0])
		return
	await his.dit([["huitplis", "Toi, tu sais lire ? Je suis pliée dans une page. Il y a quelque chose d'écrit à l'intérieur. Je le sens quand je marche, ça gratte."], ["huitplis", "Mais pour le lire, il faut me déplier. Et si on me déplie, je ne suis plus une cocotte. Je suis une page."]])
	var l := ["On te déplie, tout doucement", "Reste comme tu es"]
	if Jeu.fait("lanterne"): l.append("La lanterne ! On lit à travers")
	var r: int = await _choix(his, "huitplis", "Alors je ne sais pas ce que je veux. Tu ferais quoi, toi ?", l)
	if r == 0: await his.dit([["huitplis", "Un pli... Deux... Huit. Oh. Je suis grande ! Je suis plate !"], ["plume", "« Et la petite cocotte vécut heureuse. Ne pas déplier. »"], ["huitplis", "...« Ne pas déplier. »"], ["huitplis", "HA ! Elle aurait pu l'écrire à l'extérieur ! Bon. Personne ne bouge. Je sais comment ça se plie."]])
	elif r == 1: await his.dit([["huitplis", "Sans savoir ?"], ["huitplis", "...Oui. C'est peut-être une liste de courses. Je préfère marcher avec un secret qu'être à plat avec une liste."], ["plume", "Moi aussi, je suis un bout de quelque chose. Je n'ai jamais regardé mon dos."]])
	else: await his.dit([["huitplis", "Ça chatouille ! Qu'est-ce que ça dit ? QU'EST-CE QUE ÇA DIT ?"], ["plume", "« Et la petite cocotte vécut heureuse. Ne pas déplier. »"], ["huitplis", "Tu vois ? TU VOIS ? Je le savais. Enfin, non. Mais je le savais."]])
	Jeu.partie["choix"]["huitplis"] = r
	Jeu.faire("huitplis")
	Habitants.donner({"perles": 3}, his.monde)

static func doute(his, _x: Node3D) -> void:
	Jeu.son("parle")
	if not Jeu.fait("doute"):
		await his.dit([["doute", "...Tu m'as reconnue ?"], ["plume", "C'est... C'est ELLE ? La grande gomme ? Elle est minuscule !"], ["doute", "Je ne voulais pas faire peur. C'est la nuit qui me fait grande. Tout le monde dort, je suis toute seule dans la tête, et je pousse, je pousse..."],
			["doute", "Je dis juste : « Tu es sûre ? » C'est tout ce que je sais dire. Au début, ça l'aidait."]])
		var r: int = await _choix(his, "doute", "Je peux rester là, au bord du lit ? Je ne dirai rien.", ["Tu peux rester", "Demande-lui le matin, pas la nuit"])
		Jeu.partie["choix"]["doute"] = r
		if r == 0: await his.dit([["doute", "Merci. Je prends très peu de place, le jour."]])
		else: await his.dit([["doute", "Le matin ? ...Le matin, on répond « oui », et on passe à autre chose. C'est pas bête."]])
		Jeu.faire("doute")
		Habitants.donner({"perles": 3}, his.monde)
	else: await his.dit([["doute", ["Tu es sûr ? ...Pardon. L'habitude.", "Il fait jour. Je tiens dans une poche. C'est bien, une poche."][his.suite("doute", 2)]]])

# ================================================================ Miel et Fusain : le sixième
static func sixieme(his) -> bool:                       # Miel, quand Fusain est revenu au bourg
	if not Jeu.fait("fusain_ami") or Jeu.fait("sixieme") or his.monde.nom != "bourg": return false
	if not Jeu.fait("sixieme_vu"):
		await his.dit([["miel", "J'ai un problème de compte. On est cinq à se cacher, plus moi. Ça fait six. Mais quand je compte vraiment, ça fait sept."], ["miel", "Il y en a un tout noir. Il est là à chaque partie. Il se cache super bien. Et quand on crie « trouvé ! », il dit : « Je ne joue pas. »"],
			["miel", "Alors j'ai trouvé une ruse. J'ai compté jusqu'à cent, très fort, sans le regarder. Et il y est allé ! Il s'est caché ! Il joue !"], ["miel", "Tu le cherches avec moi ? Il laisse des traces de doigts noires. Il croit que personne ne les voit."]])
		Jeu.faire("sixieme_vu")
		ObjetsH.cache_fusain(his.monde)
		return true
	await his.dit([["miel", "Cherche les traces noires ! Moi, je garde le mur. Il faut toujours quelqu'un qui garde le mur."]])
	return true
static func sixieme_trouve(his) -> void:
	his._debut()
	await his.dit([["fusain", "...Je ne joue pas."], ["plume", "Tu es accroupi derrière un puits."], ["fusain", "Je me repose. Accroupi."], ["miel", "TROUVÉ ! Trouvé, trouvé, trouvé ! Tu as tenu plus longtemps que tout le monde !"],
		["fusain", "...Plus longtemps que tout le monde ?"], ["miel", "C'est à toi de compter, maintenant ! C'est la règle ! Le dernier trouvé, il compte !"], ["fusain", "Je sais compter. Un. Deux. ...Vous ne vous cachez pas ? Trois."]])
	Jeu.faire("sixieme")
	Habitants.donner({"perles": 4}, his.monde)
	his._fin()

# ================================================================ qui a quelque chose à raconter ? (Histoire.parler passe d'abord par ici)
static func parle(qui: String, his) -> bool:
	match qui:
		"mimosa": return await mimosa(his)
		"olive", "safran": return await recette(qui, his)
		"miel":
			if await recette(qui, his): return true
			return await sixieme(his)
		"carmin": return await carmin(his)
		"vermeil": return await vermeil(his)
		"roi": return await roi(his)
		"lilas": return await lilas(his)
		"indigo": return await indigo(his)
		"pistache": return await pistache(his)
		"cobalt": return await Nuit.cobalt(his)
		"grenat": return await Grenat.parle(his)
	return false
