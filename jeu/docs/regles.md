# Les règles du jeu

On ne copie plus Mario 64 : on garde les bonnes idées, et tout part d'une seule question, **qu'est-ce qu'on fait avec un pinceau ?**

## La vie et la peinture : deux choses à part
| | |
|---|---|
| **La vie** | six pastilles au début (la boutique et des voisins en donnent). Un choc en retire, une chute dans le vide aussi. À zéro, Ocre pâlit et se réveille au début du lieu, sans perdre un éclat. |
| **Les gouttes grises** | un peu de forces : quelques-unes rendent une pastille de vie. Au tout début, il n'y a qu'elles. |
| **Les gouttes de couleur** | elles remplissent le **pot** de leur couleur. La couleur d'une goutte dépend de l'endroit : jaunes près d'une lumière, bleues près de l'eau, rouges près du feu. |
| **Le bocal** | pots et vie pleins, les gouttes en trop y vont : c'est l'argent de la boutique de Mimosa et des voisins. |

## Peindre
**On ne peint qu'avec une couleur retrouvée.** Avant le jaune, le pinceau ne peint pas. Trois pots (jaune, bleu, rouge), et le reste se mélange sur le pinceau :

| Couleur | Se fait avec | Ce qu'elle fait |
|---|---|---|
| **Jaune** | jaune | lumière : les taches sont éblouies et ne font plus mal |
| **Bleu** | bleu | glisse : on court presque moitié plus vite |
| **Vert** | jaune + bleu | pousse : un tapis de feuilles qui fait rebondir ; un lierre sur une treille ; les bourgeons s'ouvrent |
| **Rouge** | rouge | chaleur : brûle le papier, allume les braséros ; dans l'air chaud, Plume porte Ocre |
| **Orange** | jaune + rouge | une étincelle lancée : elle allume de loin |
| **Violet** | bleu + rouge | ombre : on se couche dans la sienne, on marche sur celles des autres, on lit les mots cachés |
| *les trois ensemble* | | gardé pour la fin |

Bouton pinceau tenu (RT, clic droit ou K) : une traînée derrière Ocre (0,6 par mètre). Devant une maison : elle prend la couleur, pour toujours (6). Le croisillon, C ou Tab
change de couleur. Ce qu'on peint reste dans le décor.

## L'eau
Sans le bleu, l'eau est du papier : on marche dessus. Avec le bleu, on nage et on plonge.

## Les gestes, les outils
- Des **gestes** arrivent avec les couleurs : le saut en longueur (jaune), le triple saut (bleu), planer (rouge). Au début, Ocre ne saute ni loin ni haut.
- Des **outils** sont donnés par quelqu'un : la **loupe** (Safran), la **carte** (Sienne, au Grand Pays), l'**avion de papier** (caché). À venir : l'éponge, le pochoir, le compas, le couteau.

## Les ennemis
Un ennemi se comprend sans explication, et il est mignon avant d'être méchant.
- La **tache** (un brouillon vexé) court vers Ocre. Un coup de pinceau, un saut dessus ou une attaque au sol, et elle éclate en couleur.
- La **gomme** marche sur le sol (rien ne tombe plus du ciel) et efface la peinture sous ses pieds. Quand elle voit Ocre, elle prend son
  élan, un rond rose montre où elle va tomber, et elle fait un plat. Debout, elle est en caoutchouc : on rebondit dessus. À plat ventre et
  sonnée (des étoiles), n'importe quel coup la bat. L'attaque au sol marche toujours.
- La **punaise** (Vallée, Grand Pays, Collines, Fête, Bibliothèque géante) a la pointe en l'air : on ne lui saute pas dessus. Un coup de pinceau la retourne, et elle fait la
  toupie cinq secondes : on rebondit dessus, très haut si on garde le saut. Un deuxième coup l'éclate. Elle ne quitte pas son coin.
- Le **taille-crayon** (Grand Pays, forêt des crayons) charge tout droit, lame en avant. On s'écarte : il se coince, et là, on le bat.

## Les éclats et les lieux
- Un **éclat** repeint pour de bon un coin du lieu, **et il sert** : une chose s'y remet en marche (un courant d'air, un geyser, des nénuphars... `scripts/reveils.gd`), les
  gouttes y repoussent et les ennemis n'y reviennent plus. Un **pigment** rend une couleur au monde entier.
- Du bourg au Grand Pays, du Grand Pays aux Collines et à la Mine, **on va à pied**. Un lieu trouvé à pied dévoile son tableau dans la Galerie : c'est un raccourci. On peut
  aussi user le voile avec des éclats (8 pour le vert, 14 pour le rouge). **Le vert et le rouge se font dans l'ordre qu'on veut** : aucun des deux lieux ne demande l'autre couleur.
- Des **petits tableaux cachés** : une compétence pour y entrer, une compétence en récompense.
  - *Les Îles du Ciel* (derrière le dernier îlot du Jardin) → l'avion de papier.
  - *La Cuisine géante* (la cave de Mimosa, par la trappe ; loupe) → un point de vie. Plaques qui chauffent, grille-pain, vapeur, plateau pendu.
  - *La Bibliothèque géante* (chez Safran, derrière le livre qui brille ; loupe) → la carte des secrets : toutes les cartes montrent ce qui reste. On frappe un dos doré, et des livres
    sortent des rayons pour quelques secondes ; un livre rangé à l'envers cache un éclat ; une fois en haut, l'escalier du bas reste sorti.
- Au bourg, repeindre les sept maisons de la place donne un éclat.
- Un lieu n'est pas obligé de suivre un modèle (nombre d'éclats, gouttes rouges...) : il a les défis qui vont avec son idée.
- Les niveaux du mod sont des **idées**, pas des plans à recopier.

## Le dessin
- Les personnages sont **mignons et enfantins** : grosse tête, grands yeux, mains en moufles, corps court (`outils/personnages.py`).
- Toutes les couleurs sont des **couleurs d'écran** : jamais de conversion (`srgb_to_linear`, `pow(…, 2.2)`) dans les shaders ni les scripts.
- Tout est **sculpté, rond et lisse** (`outils/bati.py`) : plus rien en blocs. Les maisons sont à la taille d'Ocre (1,50 m) : une porte fait 2,15 m, un étage 3 m.
- Un lieu a une forme qu'on reconnaît vu du ciel. Le bourg est une palette ; le lac est le trou du pouce.
- Les couleurs dominantes d'un lieu sont celles déjà retrouvées à ce moment du jeu : une couleur qui manque reste grise.
