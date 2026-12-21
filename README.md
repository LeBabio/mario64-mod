# Mario 64 Mod : Château Secret

Mod pour **sm64coopdx**, la version PC de Super Mario 64 (60 FPS, écran large, mods Lua).
On garde le jeu d'origine, ses textures et ses objets, et on y ajoute des salles, des niveaux et des secrets.

> La ROM n'est **jamais** dans ce dépôt. Le jeu la demande lui-même au premier lancement.

## Deuxième mod : Pistolet à portails (`mods/pistolet-portails`)

Un pistolet à portails inspiré de Portal, **à la première personne**, utilisable dans **n'importe quel niveau**. Il est indépendant de Château Secret.

| Commande | Effet |
|---|---|
| **R** (ou X à la manette) | tirer le portail **bleu** |
| **T** (ou Y à la manette) | tirer le portail **orange** |
| **X + Y** ensemble, ou `/portails effacer` | effacer ses portails |
| `/portails vue` | basculer entre la 1re et la 3e personne |

**Nager à la première personne :** comme dans le jeu d'origine, on nage avec le bouton **A** (touche **L** du clavier ou **clic droit** par défaut) : des appuis répétés font des brasses, A maintenu après une brasse fait battre des pieds. La souris tourne à gauche et à droite. Pour monter ou descendre, on incline Mario avec les touches d'avancée : **avancer = plonger**, **reculer = remonter** (comme un avion). Regarder en haut ou en bas avec la souris ne change pas la direction de la nage.

Les clics de la souris ne tirent pas. Les touches R et T et la **vue à travers les portails** demandent la **version modifiée du jeu** (voir plus bas). Avec la version officielle, le mod marche quand même : on tire avec X / Y, et l'intérieur des portails est un vortex coloré.

**Comment ça marche :**
- **Visée** : on vise avec la caméra. Le viseur au centre de l'écran montre deux crochets, pleins quand le portail correspondant est posé.
- **Pose** : les portails se posent sur les murs, les sols, les plafonds et les pentes. Si l'ovale dépasse d'un bord, il glisse pour tenir, sinon le tir échoue (petit nuage). Les portails ne tiennent pas sur la lave, le vent, les sables mouvants ni les objets mobiles, et deux portails ne peuvent pas se chevaucher.
- **Traversée** : on garde son élan, converti dans l'orientation du portail de sortie, et la vue tourne avec. En tombant dans un portail au sol, on est projeté horizontalement par un portail mural : le « catapultage » de Portal. Un portail au sol en face d'un portail au plafond fait une chute infinie.
- **Pas de dégâts de chute**, comme avec les bottes du jeu.
- **Cinématiques** : pendant une cinématique (une étoile qui apparaît, par exemple), la vue repasse à la 3e personne le temps de la montrer, puis revient à la première personne.
- **Changement de lieu** : les portails disparaissent quand on change de niveau ou de zone.
- **Multijoueur** : chaque joueur a sa paire de portails, visible et utilisable par tous. Ce n'est pas encore testé à plusieurs.

![Vue à travers les portails](docs/portails_visibles.png)

### La version modifiée du jeu (`moteur/`)

Un mod Lua ne peut pas dessiner la scène dans une texture, ni lire le clavier. Pour voir à travers les portails, il faut donc **modifier le moteur** de sm64coopdx. Le correctif `moteur/portails-visibles.patch` :
- dessine, pour chaque portail, la scène vue depuis l'autre portail dans une texture (OpenGL), avec un plan de coupe au ras du portail de sortie ;
- affiche cette texture dans l'ovale ;
- donne aux mods trois fonctions : `portal_view_set`, `portal_view_supported` et `keyboard_key_down`.

**Pour jouer sous Windows :** décompresse `sm64coopdx-portails-windows.zip` (fourni à part, pas dans le dépôt) et lance `Jouer (portails visibles).bat`. Les mods restent dans `%appdata%\sm64coopdx\mods\`. Le `.bat` force le rendu **OpenGL** ; avec DirectX, l'intérieur reste un vortex.

**Version 2 :** la vue dans le portail ne tremble plus quand on bouge. La caméra inverse n'était pas lissée entre deux images, contrairement au reste de la scène, ce qui donnait un décalage de quelques unités une image sur deux. Le bord de l'ovale ne scintille plus non plus contre le mur.

**Pour recompiler :** `moteur/compiler.sh linux` ou `moteur/compiler.sh windows` (compilation croisée depuis Linux). Le correctif est fait sur la version `8cd6e59` de sm64coopdx ; après une mise à jour officielle, il faudra peut-être l'adapter.

**Limites :**
- **En multijoueur, tout le monde doit utiliser la version modifiée.**
- On ne voit à travers que **sa propre paire** de portails. Ceux des autres joueurs restent des vortex.
- **Pas de récursion** : un portail vu à travers un autre portail est un vortex.
- L'éclairage dans la vue d'un portail peut être un peu différent.
- **Seul Mario traverse**, avec ce qu'il porte. Les ennemis et les objets lancés ne passent pas encore.

Le modèle des portails est généré par `outils/generer_portail.py`. Le test automatique est dans `outils/tests/test_portails.lua`, et les captures dans `docs/portails_captures.png` et `docs/portails_traversee.png`.

## Contenu

Le **château d'origine est conservé tel quel** : mêmes salles, mêmes tableaux, mêmes portes. Le mod y **ajoute** des pièces, et des **nouveaux niveaux** à l'intérieur de ces pièces. Il reste donc compatible avec la progression normale du jeu.

> Une refonte complète de l'intérieur avait été commencée. Elle est mise de côté dans `outils/archive_nouveau_chateau/` (non utilisée par le mod).

### Le hall du château
- **Deux nouvelles portes** sur les murs diagonaux, de part et d'autre de l'entrée :
  - à gauche : **la Grande Galerie**, une porte à étoile qui demande **1 étoile** ;
  - à droite : **la Tour**, une vieille porte de métal rouillée qui demande **20 étoiles**.
- Les nouvelles portes sont posées dans un **encadrement de pierre blanche** (montants, linteau, corniche, clé de voûte, socles). Elles s'ouvrent vers un passage sombre, et on en ressort comme d'une porte du jeu d'origine : Mario apparaît devant la porte, qui se referme derrière lui.
- **Le secret :** au centre du hall, sur l'emblème au sol, fais **3 pilonnages de suite**.

### L'Arsenal des Bob-ombs (1 étoile)
Dans la **salle du tableau Bob-omb** (rez-de-chaussée, aile ouest), une nouvelle porte mène à un entrepôt de briques plein de Bob-ombs, d'étagères, de caisses, de tonneaux et d'un vieux canon.
- **5 caisses en liège** cachent chacune un secret : casse-les d'un coup de poing, ou fais-les exploser avec une Bob-omb (ça compte aussi). Une est au milieu des Bob-ombs, trois sont sur les étagères (il faut les escalader), et une est cachée dans un **recoin derrière un mur de caisses**, avec un champignon 1-up.
- Les 5 secrets font apparaître l'étoile au-dessus du canon. Elle utilise l'emplacement n°5 du cours « Aquarium secret ».

### La route du château
La porte du fond de la **cour** (derrière la fontaine, **12 étoiles**) mène **hors du château** : on sort par une porte du rempart, en **briques rouges comme les murs de la cour**, avec chemin de ronde, créneaux et quatre tours, sur un chemin de terre bordé de clôtures, entre les prés. La route traverse une rivière sur un pont de bois et s'arrête à un grand portail, fermé par une barrière tant qu'on n'a pas **30 étoiles** : au-delà commence **la Grand-Route** (voir plus bas). Le vallon est fermé par **de hautes collines en pente** : on ne voit plus l'extérieur. Il y a des Goombas, des pièces le long du chemin, une couronne de pièces au sommet d'une butte et un 1-up au portail.

**Le secret de la rivière (1 étoile) :** la rivière entre et sort sous les collines par deux **buses voûtées**. Nage au fond de la **buse de gauche** (ouest) : un trou sombre, au bas du mur du fond, mène à **la grotte de la rivière**, une vraie caverne (rochers, stalactites, stalagmites, grappes de cristaux bleus et roses) : un lac souterrain à traverser sur des pierres, puis un pilier de roche à gravir par des dalles en spirale, gardé par des Swoops. L'étoile est au sommet. Un tuyau ramène sur la berge.

![La route, ses collines, la buse ouest, la grotte de la rivière et les tableaux peints](docs/route_grotte.jpg)

### Le Salon des Voyageurs (1er étage, salle ronde)
Au 1er étage, dans la salle ronde, sur le **pan de mur nu du nord-ouest** (loin des autres portes et des tableaux), une porte de bois reste **fermée de l'autre côté** (« on entend un feu crépiter derrière... »). Pour l'ouvrir, il faut venir **du village** : le tableau **« Le Château de Peach »** de la mairie de Bourg-Champignon mène dans ce salon. Dès qu'on y est arrivé une fois, la porte du château est déverrouillée pour de bon (une fois par fichier de sauvegarde).

Le salon : parquet et tapis royal, une cheminée où crépite un feu, deux fauteuils, des étagères de bois qu'on peut escalader, et au fond, entre deux colonnes, le grand tableau de **Bourg-Champignon** vu du lac (cadre doré). On saute dedans pour **revenir dans la mairie**, devant le tableau du château. La porte ramène dans la salle ronde du château.

**La clé du 1er étage :** le salon donne sur le 1er étage. Un joueur qui y arrive par le village **sans avoir encore battu Bowser dans la mer de feu** (Bowser 2) trouve sur le tapis, en récompense, **la clé du 1er étage**, qui tourne et scintille : elle ouvre la grande porte en haut de l'escalier du hall, comme celle de Bowser. S'il a déjà cette clé (ou s'il a déjà ouvert la porte), elle n'y est pas.

![Le Salon des Voyageurs](docs/salon_voyageurs.jpg)

### Les tableaux du 1er étage (2 étoiles)
Deux tableaux du château d'origine, qui n'étaient que des décors, s'ouvrent maintenant. On y entre **en sautant dedans**, comme dans les vrais tableaux, et on en ressort **devant le même tableau** (chute dans le vide, « Quitter le niveau » du menu Start). Chacun n'a **qu'une étoile**, mais il faut la mériter.

- **« La Nuit étoilée »** (1 étoile : *la constellation de la Couronne*), le tableau étoilé du mur de briques, au pied de l'escalier rouge. Sur le nuage d'arrivée, un autel porte la **casquette ailée**, et au milieu un **tremplin en étoile** : il ne lance que **Mario ailé**, qui part alors comme d'un canon, monte juste au-dessus du premier anneau et s'envole. Dans le ciel, **sept anneaux** dessinent une couronne autour du croissant de lune ; le prochain anneau clignote. Il faut **les traverser tous, dans l'ordre et d'un seul vol** : se poser n'importe où éteint la constellation, et on recommence. Le chemin monte et descend et tourne autour de la lune : il faut gérer l'altitude (piquer pour prendre de la vitesse, remonter juste à temps). Quand la Couronne s'allume, l'étoile se pose **sur le croissant de lune**. À l'est, des nuages sombres, des Boos, des pièces et un 1-up.
- **Dans les deux niveaux du ciel**, pas de mur invisible : le ciel s'étend très loin (voûte étoilée en dôme, nuages à l'horizon), et passé une certaine distance un **vent contraire** ramène doucement Mario vers le centre. Une **chute** ramène devant le tableau, **sans le menu de sauvegarde** (on ne revient pas avec une étoile) : comme dans les tableaux du jeu d'origine, elle coûte une vie.
- **« La Mer de nuages »** (1 étoile : *le jardin des vents*), les deux tableaux de nuages qui encadrent celui de Trempe-Sèche. **Les deux mènent au même niveau**, mais pas au même endroit, et chaque côté cache **un mécanisme permanent** (il reste fait pour de bon) :
  - par le tableau **de gauche**, un **arc-en-ciel** monte à **l'île du couchant**. De là, quatre **nuages roses fondants** (ils tremblent, puis fondent sous les pieds, et reviennent plus tard) mènent à **l'autel du soleil**. Une **charge au sol** sur son bouton **rallume le soleil couchant** : le **nuage d'orage** qui coiffait la tour du centre se dissipe ;
  - par le tableau **de droite**, trois **nuages-ascenseurs** mènent à **l'île du levant**. Un long **pont de nuages** (avec deux trous) traverse vers le nord, balayé par des **rafales d'est** qui jettent Mario dans le vide. Le vent se voit : quand il se lève (sifflement, quelques bouffées de brume), on a encore un instant ; pendant la rafale, des bouffées traversent tout le pont, **sauf juste à l'ouest des trois piliers** (plantés sur le bord est), où elles se brisent. La méthode : pendant le calme, courir jusqu'au pilier suivant (en sautant les trous) ; quand le vent se lève, **se coller contre le pilier, sur le pont**, et attendre la fin de la rafale. Au bout, **l'autel du vent** : une charge au sol **réveille le vent** (la girouette se met à tourner) ;
  - quand le soleil et le vent sont là, un **courant d'air** monte du sommet de la **tour de nuages en spirale**, au centre : il emporte Mario très haut, jusqu'au **jardin des vents**, où trois nuages mobiles mènent au nuage de l'étoile.

  En entrant, un message dit où en sont le soleil et le vent. Goombas, Fly Guy, un Lakitu lanceur de Hérissons. **Ici, tomber des nuages ne tue pas** : Mario ressort à plat ventre devant le tableau, sans perdre de vie.

L'étoile de la Nuit compte comme une étoile ordinaire du jeu ; celle de la Mer de nuages va dans le **carnet d'étoiles** du mod (voir plus bas).

![Les tableaux du 1er étage : la Nuit étoilée et la Mer de nuages](docs/tableaux_etage.jpg)

### La salle d'essai (porte à valider)
Une porte mène encore à une **salle vide**, pour choisir l'emplacement d'une future pièce : `/porte essai3` (sous-sol, salle de l'est, près du bassin).

![L'Arsenal des Bob-ombs et la route du château](docs/arsenal_route.png)

### La Fontaine aux étoiles (3 étoiles)
Dans la cour du château, avec **5 étoiles**, **fais un pilonnage dans l'eau de la fontaine** (ou plonge jusqu'au fond) : on est aspiré dans un nouveau niveau, un jardin clos autour d'un immense bassin.
1. **Le sommet de la vasque** : 4 étages de 260 (il faut des doubles sauts), avec un Amp qui tourne et des Maskass volants. On sort de l'eau par les nénuphars.
2. **Les 8 pièces rouges** : 3 au fond du bassin, 2 sur la vasque, 3 sur les haies du jardin.
3. **La grotte engloutie** : son entrée est une **petite ouverture sombre**, au pied de la paroi nord du bassin. Un tunnel noyé (couloir, puits, couloir) mène à une grotte avec une poche d'air, gardée par des Bubs. L'étoile est sur une corniche au-dessus de l'eau : il faut sortir de l'eau sur un rocher, puis sauter.

Quand on prend une étoile ou qu'on perd une vie, on revient dans la cour, devant la fontaine. Les étoiles utilisent les emplacements libres du cours « Mario ailé sur l'arc-en-ciel » (n°1 à 3).

![Portes encadrées, salle d'essai, Fontaine aux étoiles, Glacier et Îles](docs/portes_fontaine.png)

### Le cachot secret (1 étoile : *le coffre qui mord*)
- Dans le hall, une petite étoile scintille sur l'emblème du sol. **Trois attaques au sol** dessus : l'emblème lui-même est une **trappe**, qui **s'ouvre vers le bas** en deux battants ; Mario regarde le trou noir... et tombe.
- En bas, un **cachot** : murs de briques, paille, banc, chaînes et torches. Dans la cellule d'à côté, un **vieux Toad** attend depuis 64 ans (et préfère rester : « ici, au moins, il n'y a pas de Bowser »).
- Au fond, un **coffre au trésor... vivant** : il se réveille quand on approche, claque du couvercle, saute vers Mario et **mord** (un quartier de vie). **Un coup** (poing, coup de pied, plongeon, glissade, attaque au sol) le sonne : il tremble, s'ouvre en grand et **l'étoile en sort**.
- Pour remonter : la **corde** qui pend de la trappe. En haut, Mario ressort d'un bond sur l'emblème du hall.
- Anciennes sauvegardes : l'étoile des pièces rouges de l'ancienne salle secrète est retirée une fois (l'étoile de l'ascension est gardée : c'est maintenant celle du coffre).

### La nouvelle aile (4 étoiles)
| Salle | Accès | Étoile |
|---|---|---|
| **Grande Galerie** | porte gauche du hall (1 étoile) | aucune ; elle dessert les autres salles. Salle propre : marbre, colonnes de pierre blanche |
| **La Cuisine du château** | porte gauche de la galerie | Une vraie cuisine **à la taille de Mario** (cuisinière, étagère à épices, buffet, table). Un **mini-champignon** est caché sur le haut du buffet : on y monte par la cuisinière puis l'étagère à épices. Il fait **rapetisser** Mario, qui tombe dans la même cuisine vue par une souris, un petit niveau : **« Le bocal à cookies »**. Mario est minuscule dans une cuisine géante. On monte sur la cuisinière par une pile de livres de cuisine, en évitant les **plaques brûlantes**. La **vapeur** des deux marmites, par bouffées, porte Mario jusqu'à l'étagère à épices. Deux **poêles suspendues** qui bougent mènent au buffet, et l'étoile est au fond du **bocal à cookies** (le couvercle posé à côté sert de marche) |
| **La Bibliothèque** | porte droite de la galerie | Une bibliothèque **à la taille de Mario** (rayonnages, cheminée, tables de lecture). Un **livre doré** dépasse d'un rayon : un coup de poing dessus fait pivoter un pan de bibliothèque (ouvert pour toujours), qui cache une niche avec le **mini-champignon**. Mario rapetisse et entre dans la bibliothèque géante, un petit niveau : **« Le plus haut rayon »**. Des rayonnages géants. Un coup sur le **livre d'or** fait sortir six gros livres du rayon : un escalier jusqu'à la mezzanine, pendant **10 secondes** (tic-tac). L'**échelle roulante** va et vient le long du mur : on s'y accroche, on grimpe, et au bout de sa course on saute sur le plus haut rayon. Des livres volants gardent les lieux |
| **Labyrinthe aux secrets** | porte du fond de la galerie ; murs de briques grises, comme avant | trouve les **5 secrets** cachés dans les impasses pour faire apparaître l'étoile au centre |
| **La Tour** | porte de métal du hall | au sommet : consoles de bois, deux **ascenseurs** et deux **navettes** (plateaux mobiles). Les fenêtres sont celles de l'extérieur du château, dans un encadrement de pierre blanche |

La Cuisine et la Bibliothèque géantes sont de **petits niveaux** : prendre l'étoile fait ressortir dans la salle à taille normale (Mario reprend sa taille, menu de sauvegarde), une mort aussi (à plat ventre), et « Quitter le niveau » ramène dans la salle normale. Le plan des deux salles est dans [`docs/cuisine_bibliotheque.md`](docs/cuisine_bibliotheque.md).

Les étoiles de la nouvelle aile comptent dans le total du jeu. Techniquement, l'aile utilise les emplacements libres du cours « Aquarium secret » : le jeu d'origine n'y utilise que l'étoile n°0, et l'aile prend les n°1 à 4.

### Les niveaux-tableaux de la Grande Galerie (4 étoiles)
Trois grands tableaux sont accrochés dans la Grande Galerie (le troisième, les Collines Sucrées, est décrit plus bas). **Saute dedans** comme dans le jeu d'origine : la toile s'illumine et on part dans le niveau. Quand on prend une étoile ou qu'on perd une vie, on revient **devant le tableau**.

| Tableau | Accès | Les 2 étoiles |
|---|---|---|
| **Les Îles du Ciel** (mur gauche) | 1 étoile (celle de la porte) | 1. Les 8 pièces rouges (l'une est tout en haut de la grande île, à la place de l'ancienne étoile du sommet) · 2. L'interrupteur violet de l'île ouest fait apparaître **6 blocs en zigzag**, qui montent, avec un Maskass volant au milieu : il faut sauter de l'un à l'autre avant qu'ils disparaissent, jusqu'à l'île dorée |
| **Le Glacier** (mur droit) | 8 étoiles | 1. Les 8 pièces rouges, dont une sur un îlot flottant, une au fond de la crevasse et une au sommet d'un pilier de neige · 2. **Les 5 secrets**, une étoile cachée à garder pour la fin : le milieu du pont, le dessus du bloc de pierre, la pointe de l'aiguille de glace (en haut de la pyramide), **battre les 3 Bullies des glaces** de l'arène de glace au bord du vide (les trois pour un seul secret), et **ramener le petit pingouin dans sa maison** (une petite cabane de rondins) |

**Tomber dans le vide :** on a le temps de se rattraper au bord (Mario s'accroche et remonte), et on ne perd une vie qu'après une vraie chute. Avant, le jeu tuait Mario dès qu'il dépassait le bord, parce que le « sol de la mort » était trop près des plateformes : le jeu tue Mario dès qu'il est à moins de 2048 unités au-dessus de ce sol.

Le Glacier est plus dur qu'avant : pour franchir la crevasse, il n'y a plus qu'**un seul rondin étroit et glissant**, ou une rangée de **petits blocs de glace**. Il y a aussi plus d'ennemis (4 Mr Blizzard, 3 Bullies, 3 Tourbillons).

Ennemis : Goombas (dont un géant), Bob-ombs, Maskass volants et un Amp dans les îles ; Mr Blizzard, Bullies des glaces, Tourbillons et un pingouin sur le glacier. Il y a des pièces et un champignon 1-up dans chaque niveau.

![Les tableaux et les deux niveaux](docs/niveaux_tableaux.png)

### Les Collines Sucrées (7 étoiles) : un vrai niveau, en bonbons
Le **troisième tableau** de la Grande Galerie (mur gauche, au fond, entre les deux colonnes ; il faut **15 étoiles**) mène dans un pays en confiserie. C'est un thème qui n'existe pas dans le jeu d'origine, et **toutes ses textures sont dessinées pour le mod** (`outils/dessiner_textures.py`) : biscuit aux pépites, tablette de chocolat, glaçage rose à vermicelles, chantilly, sucre d'orge, gelées, gaufrette, caramel, chocolat chaud, génoise à la confiture, pâte d'amande, sucettes, barbe à papa, cerise…

**Comme un niveau du jeu :** en sautant dans le tableau, on arrive sur le **sélecteur d'étoiles** du jeu, avec les 6 étoiles et le nom de chaque mission. Il y a aussi une **7ᵉ étoile pour les 100 pièces**. La conception du niveau (principes, plan, missions) est décrite dans [`docs/collines_sucrees_conception.md`](docs/collines_sucrees_conception.md).

Le niveau est **beaucoup plus grand** que la première version (toute la surface utilisable, et surtout de la hauteur : du fond du lac à −1 600 jusqu'à la Sucette céleste à 3 000) :
- **Le biscuit de départ** (sud), relié à la plaine par une **rampe de gaufrette** à rambardes de sucre d'orge.
- **La plaine et le village** : la **maison de Mamie Praline** en pain d'épices (toit en chocolat sur lequel on peut marcher, marches pour y monter), une **forêt de sucettes**, des gelées qui font rebondir.
- **Le Grand Gâteau** (nord), repère visible de partout : 5 étages et une cerise, **à gravir en spirale**. Chaque étage s'atteint d'un côté différent, avec une mécanique différente : marches de chocolat (sud), gelée (est), blocs gardés par un **Thwomp** (nord), **ascenseur de gaufrette** (ouest), bougies d'anniversaire (sud).
- **Le lac de chocolat chaud** (ouest), agrandi : on y nage. Une île de guimauve, une **fontaine de chocolat** à étages, des gaufrettes qui flottent, et le **mât d'un bateau coulé** qui dépasse de l'eau.
- **La fosse de caramel** (est) : le caramel **brûle**. Gaufrettes mobiles et piliers de chocolat mènent à l'île du **Gros Bully**.
- **Le ciel de barbe à papa** : des nuages sur lesquels on marche, jusqu'à la **Sucette céleste**.
- **La cale du bateau** (zone à part) : on y entre par la brèche de la poupe. Il faut traverser au-dessus de l'eau (passerelle, caisses à moitié dans l'eau, puis le **grand mât** : on grimpe jusqu'en haut, on se met en poirier et on saute sur la vergue) jusqu'à la cabine du capitaine, où un **bloc vert** contient la **casquette de métal** : seul Mario de métal peut descendre au fond, contre le courant.
- **Dans la maison** (zone à part) : un grenier, puis un **très long toboggan couvert** (un tunnel avec un vrai toit : impossible d'en sortir par le haut) : virages relevés, passage étroit sans bords, deux trous à sauter, une chicane, des obstacles et, vers la fin, une section sans murs avec des **bonbons rebondissants** qui envoient vers le vide. Le toboggan est un volume fermé et propre (biscuit, toit de chocolat, raccords nets aux trous et aux sections ouvertes). **Si on tombe dans le vide, on meurt.**
- Des **panneaux** (tournés vers celui qui arrive) donnent des indices quand on s'en approche.

| Mission | Ce qu'il faut chercher |
|---|---|
| 1. La cerise sur le gâteau | escalader le Grand Gâteau en spirale |
| 2. Le Gros Bully du caramel | rejoindre son île et le pousser dans le caramel brûlant |
| 3. L'épave du lac de chocolat | trouver le bateau sous le mât, entrer dans la cale par la brèche de la poupe, casser le bloc vert de la cabine pour la casquette de métal et descendre au fond en Mario de métal |
| 4. La sucette dans les nuages | trouver la **gelée violette** cachée dans la forêt de sucettes (un panneau en parle), puis suivre les nuages |
| 5. Les 8 pièces rouges | faîte du toit, **sous le pont**, sommet de la fontaine de chocolat, sommet de la grande sucette, un nuage, île de guimauve, derrière le gâteau, **derrière le biscuit de départ** ; l'étoile apparaît sur le biscuit. Les nuages de barbe à papa flottent (sans bâton) |
| 6. Le toboggan de la maison | entrer dans la maison, descendre le long toboggan sans tomber ; l'étoile est dans la salle d'arrivée, une porte ramène devant la maison |
| 7. 100 pièces | pièces jaunes, rouges, **pièces bleues** (interrupteur caché derrière la maison) |

Comme dans beaucoup de niveaux du jeu, toutes les étoiles sont prenables quelle que soit la mission choisie.

Ennemis : Goombas (dont un géant), Bob-ombs, un Chuckya, un Pokey, un Thwomp, des Maskass volants, des Bubs et des Skeeters dans le lac, des Bullies au bord du caramel et le Gros Bully. Trois champignons 1-up.

![Les Collines Sucrées](docs/collines_sucrees.png)

Les textures dessinées pour ce niveau (chacune répétée 2 × 2) :

![Textures des Collines Sucrées](docs/textures_bonbons.png)

### La Mine de Cristal (7 étoiles) : un grand niveau en deux parties
Le **quatrième tableau** de la Grande Galerie (mur droit, au fond, en face des Collines ; il faut **25 étoiles**) mène dans une vieille mine de cristal abandonnée, au pied d'une montagne. Toutes ses textures sont dessinées pour le mod (roche, gravier, poutres, planches, rails, tôle rouillée, tôle ondulée, charbon, filons dorés, cristaux bleus, roses et verts, roche fissurée, briques du haut fourneau, strates de la carrière). La conception complète est dans [`docs/mine_conception.md`](docs/mine_conception.md).

**Format libre :** pas de sélecteur de missions. En sautant dans le tableau, on arrive directement dans la mine, où les 7 étoiles sont toutes présentes en même temps (celles déjà prises sont transparentes). Le menu Start et la liste du lieu donnent leur nom.

- **Le carreau de la mine** (dehors) : le camp des mineurs (baraques, caisses, château d'eau, rails et wagonnets), le **chevalement**, une tour de poutres de 2 500 de haut au-dessus du puits, avec une **cage d'ascenseur** (elle part quand on monte dedans), un mât, une **navette** et des marches suspendues ; la **carrière** en gradins (rampes, Whomps, l'arène du **Wagonnet Fou** au fond) ; à l'ouest un **ravin** de lave franchi par un pont de rails (une échelle descend du bord jusqu'à la traverse sous le pont, où est la dernière pièce rouge) et deux terrils de charbon ; au nord, l'**entrée des galeries** dans la falaise.
- **Les galeries** (sous la montagne) : un tunnel boisé, la **Grande Caverne** coupée par un gouffre (pont cassé, échafaudages, corniche), le **lac de cristal** et ses îles, la **fonderie** (lave, **wagonnets qui roulent** au-dessus, Thwomps, crache-feu, Bullies, le **haut fourneau** à escalader par un escalier de pierres en colimaçon), le **fond du puits** (un bassin bien plus bas que les galeries : on remonte par des marches de bois jusqu'au quai, où une cage remonte au carreau), et derrière un **mur fissuré**, la **géode** du filon secret.
- **Le puits** : on peut sauter dedans depuis le chevalement, on tombe jusqu'au fond de la mine (dans l'eau), et il faut remonter. Le fond du ravin et du gouffre est une **coulée de lave** qu'on voit d'en haut : qui y tombe **meurt** (on ne passe plus à travers le sol).

| Mission | Où, et ce qu'il faut faire |
|---|---|
| 1. Le sommet du chevalement | cage d'ascenseur, mât, navette, marches suspendues ; l'étoile est sur le plancher du sommet, devant la grande roue de la poulie |
| 2. Le Wagonnet Fou de la carrière | un boss fait pour le mod : un gros wagonnet à yeux de lanterne, chargé de cristaux. Il vise Mario puis **charge** ; il faut l'esquiver pour qu'il percute la paroi ou un rocher, puis, pendant qu'il est **sonné**, lui sauter dessus et faire un **pilonnage** sur son chargement. Trois coups, et il charge de plus en plus vite |
| 3. Les cristaux chantants | 5 cristaux cachés dans les galeries (caverne, échafaudages, gouffre, lac, fonderie), chacun signalé par une pièce ; l'étoile apparaît au-dessus du lac |
| 4. Le haut fourneau | traverser la fonderie sur les wagonnets, passer les Thwomps, grimper le haut fourneau |
| 5. Les 8 pépites rouges | 8 pièces rouges dans le carreau |
| 6. Le filon secret | lancer une **Bob-omb** contre le mur fissuré : il saute, l'étoile est au fond de la géode |
| 7. 100 pièces | pièces jaunes, rouges, ennemis et **pièces bleues** (interrupteur posé sur des caisses à l'entrée du tunnel) |

Les six missions utilisent les étoiles n°1 à 6 du cours « Bowser dans la lave », et celle des 100 pièces l'étoile n°1 de « Bowser dans les ténèbres » : le jeu d'origine n'utilise pas ces emplacements. Toutes comptent dans le total.

![La Mine de Cristal : le carreau, le chevalement, la carrière, le ravin, la galerie d'entrée, la Grande Caverne, le lac de cristal, la géode du filon et le haut fourneau](docs/mine.jpg)

### La Grand-Route (9 étoiles + 2 dans un tableau) : l'aventure commence
Avec **30 étoiles**, la barrière du portail au bout de la route du château disparaît : on passe, et on arrive au sud de **la Grand-Route**, le premier niveau de l'aventure, un long voyage de 37 000 de long à travers la campagne, jusqu'à la grande porte de **Bourg-Champignon**, le deuxième niveau. Toutes ses textures sont dessinées pour le mod (herbe, chemin, pavés, blé, chaume, tuiles, crépi, colombages, grange rouge, écorce, feuillage, champignons, falaises…). La conception complète est dans [`docs/aventure_conception.md`](docs/aventure_conception.md).

**Comme dans Mario Odyssey :** pas de sélecteur, toutes les étoiles sont là en même temps (celles déjà prises sont transparentes), et **on reste dans le niveau** quand on prend une étoile : petite danse, sauvegarde, et on continue (sans bulle « Wow! Another Power Star! »). On ne sort que par l'arche du sud (retour au château). « Quitter le niveau » du menu Start ramène au début de la Grand-Route. Mario y garde sa casquette normale (pas d'ailes).

Du sud au nord :
- **Le Relais** : l'auberge « Au Champignon Doré » (on entre), l'écurie, le puits, des Toads qui parlent français.
- **Les Champs** : blé, ferme, grange rouge, silo (on y monte par le mât), épouvantail, Goombas, et le **moulin à vent**, dont les ailes tournent avec des planches au bout : on monte dessus.
- **Les Gorges** : une **rivière** (vraie eau, on y nage) qui sort d'une arche de pierre au pied de la montagne et se jette dans une **cascade** ; au fond du ravin, le torrent emporte Mario dans un tunnel qui le ramène à la source. Un pont de pierre, une vieille planche qui descend vers la grotte de la cascade, un **pont suspendu** qui oscille.
- **La Forêt des Murmures** : arbres géants, **champignons rebondissants**, une cabane dans les arbres, des plantes Piranhas, Ukiki, et **la clairière du Roi Goomba**.
- **La Tour de guet** en ruine sur sa colline, qu'on escalade par l'extérieur.
- **Le Col** : des terrasses et des rampes sous les Thwomps, jusqu'au rempart et à la grande porte du village, ouverte.

| Étoile | Ce qu'il faut faire |
|---|---|
| Le sommet du moulin | monter sur les planches des ailes qui tournent |
| Les épis d'or du fermier | une quête : retrouver ses 5 épis d'or dans les champs et les lui rapporter |
| La course du relais | rester immobile sur la dalle au fanion : le chrono part ; le sommet de la tour de guet en 1 min 30 (l'étoile y apparaît) |
| Le trésor de la cascade | caché derrière la cascade : il faut descendre le long de la chute, depuis la vieille planche |
| La cabane dans les arbres | de branche en branche, avec les champignons |
| Les 8 pièces rouges | sur tout le trajet (l'une est sous le pont suspendu) |
| Le col | tout en haut, au-dessus de la porte du village |
| 100 pièces | les pièces se gardent tant qu'on reste dans le niveau |
| Le Roi Goomba de la clairière | trois vagues de Goombas, puis le Roi, énorme |

**Le tableau de l'auberge : le Verger Volant (2 étoiles).** Dans la salle de l'auberge, on saute dans le tableau : des îles-pommiers qui flottent dans le ciel, des feuilles en guise de plateformes, des Fly Guys. Une étoile au sommet du grand pommier (on y grimpe par cinq branches en spirale autour du tronc, de touffe en touffe, jusqu'à la couronne), une pour les 8 pommes d'or (pièces rouges). C'est un petit niveau : une étoile fait ressortir du tableau de l'auberge (menu de sauvegarde), et une chute coûte une vie (Mario ressort à plat ventre devant le tableau).

Les étoiles de la Grand-Route utilisent les places libres des cours « Tour de la casquette ailée » (n°1 à 6) et « Bowser dans le ciel » (n°1 à 6), celles du Verger la n°2 de « Glissade de la princesse ».

![La Grand-Route : le relais, les champs et le moulin, les gorges et la cascade, la forêt, la tour de guet, le col, l'auberge et le Verger Volant](docs/grand_route.jpg)

### Bourg-Champignon (12 étoiles) : le village
Au bout du col, la grande porte est ouverte : on entre dans **Bourg-Champignon**, un village fortifié au bord d'un lac (on ressort par la porte du sud, qui ramène devant le col ; « Quitter le niveau » du menu Start ramène à l'entrée du bourg). Même format libre que la Grand-Route : toutes les étoiles en même temps, on reste dans le niveau. Quatre zones :
- **Le bourg** : les remparts et leur chemin de ronde, la Grand-Place (fontaine, marché, boutique), la mairie, le quartier bas, les terrasses et leurs toits, le lac (pontons, barques, îlot) et le **moulin à eau** dont la roue tourne.
- **Le clocher** : on monte par des corniches et des engrenages qui tournent jusqu'à la grosse cloche.
- **La mairie** : marbre et boiseries, et **quatre cadres dorés vides** : c'est là qu'arriveront les prochains tableaux.
- **Les égouts** : un canal, une vanne et une grande citerne inondée.

| Étoile | Ce qu'il faut faire |
|---|---|
| Le facteur en retard | livrer 3 lettres en 2 minutes (pêcheur, garde du nord, ramoneur sur un toit) |
| Cache-cache avec Pipo | retrouver ses 5 copains cachés dans le bourg |
| Sonner la grosse cloche | en haut du clocher, une attaque au sol sur la cloche |
| Le trésor du marchand | **150 pièces** au marchand de la boutique : il faut fouiller presque tout le bourg (il y en a environ 170, pièces gardées d'une zone à l'autre). Le marchand prend les pièces : fais d'abord l'étoile des 100 pièces |
| La course sur les toits | du fanion de la terrasse au toit de la tour, en 1 min 15 |
| Le bébé pingouin perdu | le ramener du haut des terrasses à sa maman, au port |
| La vanne des égouts | vider la citerne et descendre au fond |
| Le secret de la fontaine | un puits au fond du bassin, une salle secrète |
| La roue du moulin à eau | les aubes montent jusqu'au grenier |
| Les 8 pièces rouges | partout dans le bourg |
| Le chemin de ronde | le tour des remparts, brèches comprises |
| 100 pièces | il y en a plus de 170 |

Ces étoiles utilisent les places libres de « Bowser des ténèbres » (n°2 à 6), « Glissade de la princesse » (n°3 à 6) et « Caverne de la casquette de métal » (n°4 à 6).

![Bourg-Champignon : la place, la grande rue, le lac, le moulin à eau, les terrasses, les remparts, le clocher, la mairie, les égouts, la porte du col](docs/bourg_champignon.jpg)

### Les tableaux de la mairie (12 étoiles)
Dans la mairie de Bourg-Champignon, trois des quatre cadres ont reçu leur tableau. On y entre **en sautant dedans** (marcher contre la toile ne suffit pas), comme au château : Mario rapetisse dans des étincelles, l'écran blanchit, et il passe de l'autre côté. Dans ces deux niveaux, « Quitter le niveau » du menu Start ramène devant leur tableau, dans la mairie.

- **« Le Château de Peach »** mène au **Salon des Voyageurs**, au 1er étage du château (voir plus haut) : c'est la seule façon d'ouvrir sa porte. Le tableau du village, au fond du salon, ramène à la mairie.
- **« La Fête Foraine »** (7 étoiles) : une fête au crépuscule, dans un enclos de palissades à huit côtés. La grande porte du sud se referme derrière Mario. Des allées de sciure serpentent dans l'herbe, bordées de lampadaires reliés par des guirlandes : la **promenade des stands** mène à la **grande place du kiosque**, et de là une allée part vers chaque quartier : la grande roue (nord-ouest), l'**allée des jeux** qui finit au chapiteau (nord : le marteau de force à gauche, le tape-taupe à droite), le manège derrière sa barrière (nord-est), le palais des glaces (ouest) ; le grand huit fait le tour de l'est, sa gare est près de l'entrée. **C'est un vrai niveau, comme ceux du jeu d'origine** : chaque étoile attrapée fait **ressortir du tableau** (Mario saute hors du tableau de la mairie, puis le menu de sauvegarde), sauf celle des 100 pièces, qui laisse continuer ; tomber dans le vide **tue** (une vie en moins, Mario ressort à plat ventre) ; « Quitter le niveau » fait ressortir à plat ventre, sans perdre de vie. **Les pièces se gardent dans tout le niveau**, chapiteau compris (pour l'étoile des 100 pièces). **Aucune étoile ne se prend en montant simplement quelque part** : il faut gagner aux jeux, se perdre chez les glaces ou entrer sous le grand chapiteau.

| Étoile | Comment |
|---|---|
| Le roi du tape-taupe | attaque au sol sur le bouton, puis écraser 15 taupes en 45 secondes (coup de poing, saut ou attaque au sol). L'étoile **s'envole au sommet de la grande roue** : on saute dans une nacelle quand elle passe en bas (elles restent à plat), et tout en haut on saute la chercher |
| Le marteau de force | une attaque au sol sur le coussin : le palet monte d'autant plus haut qu'on tombe de haut. Il faut grimper au mât de la tour du forain et sauter de là-haut pour faire sonner la cloche. L'étoile **s'envole jusqu'à la plateforme du grand huit** : on monte dans le wagon à la gare, et tout en haut on saute sur la plateforme |
| Le grand numéro de trapèze (chapiteau) | d'abord **l'homme-canon** : sauter dans le canon de l'estrade, viser soi-même, et passer **les 3 cerceaux enflammés d'un seul tir** (les flammes du bord brûlent). Ce tir ne donne pas d'étoile : il **lance le numéro de trapèze** (avant, les trapèzes pendent immobiles). Ensuite, grimper au poteau du mât et sauter de trapèze en trapèze (trois barres qui se balancent, la 2e à contretemps). L'étoile flotte **tout en haut**, au-dessus du trapèze du milieu : il faut sauter quand il est au plus haut. Un filet rattrape Mario s'il tombe (sans lui faire mal) et le relance un peu, mais pas assez haut pour remonter. On ne peut pas y aller d'un tir de canon |
| Le secret du manège | une étoile cachée : une **attaque au sol sur la boule dorée**, tout en haut du toit pointu du manège (qui tourne). L'étoile tombe sur le plateau. Le Toad du manège en dit un mot... |
| Le palais des glaces | un labyrinthe de miroirs ; trois des miroirs du bon chemin ne sont que des reflets : on passe à travers |
| Les 8 pièces rouges | sur le toit d'un stand (des caisses aident à y monter), sur le toit du kiosque, en haut de la tour du forain, sur le toit du manège, en nacelle, sur un coin de la table du tape-taupe, dans une descente du grand huit, au fond du palais |
| 100 pièces | dans le carnet (voir plus bas) |

  **Le grand chapiteau**, au bout de l'allée des jeux : on y entre en passant le rideau (et on en ressort par celui du fond). Dedans, c'est bien plus grand qu'il n'y paraît : une piste en damier, Monsieur Loyal et son podium, le mât et les trapèzes au-dessus du filet, l'estrade du canon et les trois cerceaux suspendus. Un Toad explique les trapèzes, Monsieur Loyal l'homme-canon. La grande roue et le grand huit n'ont plus d'étoile à eux (on y trouve des pièces rouges et des pièces).

  Il y a aussi un trampoline sur la grande place (avec des pièces en l'air, à prendre en rebondissant), des ballons, des Goombas, et des Toads qui expliquent chaque jeu.

  *Sauvegardes d'avant ce changement :* les anciennes étoiles du sommet de la roue, du toit du manège et du grand huit sont effacées une fois (leurs places servent aux deux étoiles du chapiteau). Puis, quand le tir de canon a cessé de donner une étoile, l'ancienne étoile de l'homme-canon est effacée une fois (sa place sert au secret du manège).

- **« La Galerie sans fin »** (7 étoiles) : un **labyrinthe de tableaux**. On arrive dans un petit musée, le Vestibule, dont les tableaux mènent à d'autres tableaux, qui mènent à d'autres tableaux… et certains ramènent au début. Chaque tableau montre l'endroit où il mène. Ils ne s'ouvrent pas tous de la même façon : au mur (on saute dedans), **au sol** (attaque au sol), **au plafond** (on saute la tête la première), **sous l'eau** (on nage dedans), et un **minuscule**, au ras du plancher, où l'on n'entre qu'**en rampant**. **C'est un vrai niveau, comme la Fête** : une étoile fait ressortir du tableau de la mairie (avec le menu de sauvegarde ; sauf celle des 100 pièces : on reste dans le niveau), tomber dans le vide **tue** (une vie en moins), et **les pièces se gardent d'un tableau à l'autre** dans tout le niveau (pour l'étoile des 100 pièces).

| Zone | Ce qu'on y trouve | Ses tableaux mènent à |
|---|---|---|
| 1. Le Vestibule | le musée ; une grande toile vierge ; un tableau du Vestibule lui-même | Marine, Dunes, Cimes, le Vestibule, la mairie (sortie) |
| 2. La Marine | une île, un phare avec un escalier en colimaçon, la mer | Nuit étoilée (en haut du phare), Vestibule (rocher), Atelier (sous l'eau) |
| 3. Les Dunes | une pyramide à gradins (avec une chambre dedans), un obélisque, un cercle de pierres | Cimes (dans la pyramide), Marine (sur l'obélisque), Crypte (couché dans le sable) |
| 4. Les Cimes | une montagne enneigée à rampes, une grotte de glace, un lac gelé | Dunes (au sommet), Nuit étoilée (au plafond de la grotte), Vestibule |
| 5. La Nuit étoilée | des îlots dans le vide, certains bougent ; la lune | Atelier (tout au bout), Cimes, Vestibule |
| 6. L'Atelier | un atelier de peintre géant : Mario est tout petit au milieu des meubles | Chef-d'œuvre (minuscule, en rampant), Marine, Dunes |
| 7. Le Chef-d'œuvre | une galerie dorée, des cadres qui flottent au-dessus du vide | Vestibule |
| 8. La Crypte (secrète) | lave, piliers, flammes, le sarcophage | Dunes |

  Les étoiles : **le Chef-d'œuvre** (au bout de la galerie dorée), **le secret des Dunes** (sur le sarcophage de la crypte), **le phare de la Marine** (une attaque au sol sur le bouton, en haut du phare, l'allume : une étoile apparaît sur un îlot au large), **les 8 pièces rouges de l'Atelier**, et **les cinq pinceaux** : un pinceau est caché dans chacune des zones 2 à 6 ; quand on les a tous, la toile vierge du Vestibule se peint, une étoile apparaît, et la toile devient un tableau qui mène tout droit au Chef-d'œuvre. Et deux de plus : **le sommet du rocher givré** (dans les Cimes, sur le rocher près de l'arrivée : trop haut pour un saut ; on y monte en **rebondissant de mur en mur** entre sa face est et la colonne de glace, juste à côté) et **les 100 pièces** (il y en a plus de 110 dans la Galerie).

**Le carnet d'étoiles :** la sauvegarde du jeu n'a plus que quelques places libres, prises par la Fête et la Nuit étoilée. Les 9 autres étoiles (100 pièces de la Fête, les 7 de la Galerie, celle de la Mer de nuages) sont notées dans le carnet du mod (un fichier du mod, un carnet par sauvegarde) et ajoutées au compteur d'étoiles. Elles comptent pour les portes du mod, mais pas pour les portes à étoiles du château d'origine. Quand on efface un fichier de sauvegarde dans le menu du jeu, son carnet est effacé aussi.

**Étoiles bleues ou dorées :** partout dans le mod, une étoile **déjà prise** est **bleue** (transparente) et une étoile **jamais prise** est **dorée**, y compris les étoiles qui apparaissent (pièces rouges, quêtes, boss, mécanismes) et celles du carnet. Chaque étoile a sa propre place dans la sauvegarde (`etoiles.lua` en donne le plan) : deux étoiles ne partagent jamais la même case.

![Les tableaux de la mairie : la Fête Foraine (grande roue, manège, montagnes russes, marteau de force) et la Galerie sans fin (Vestibule, Marine, Dunes, grotte de glace, Nuit étoilée, Atelier)](docs/tableaux_mairie.jpg)

### Le tableau secret de la mairie : Les Trois Époques (7 étoiles)

Le 4ᵉ tableau de la mairie est **voilé** : une toile blanche en 16 morceaux. À chaque étoile du mod trouvée, des morceaux tombent et l'image apparaît peu à peu (un val en trois bandes : le chantier, l'âge d'or, les ruines, et deux sabliers entre elles). Il ne s'ouvre qu'avec **toutes les autres étoiles du mod** (74) ; avant, il repousse Mario et dit combien il en manque.

Derrière, **un vrai niveau** (comme la Fête et la Galerie sans fin) : un même val, à **trois époques**.
- **Le Chantier** : la tour se construit (échafaudages, grue), un pont de planches, le jardinier vient de creuser sa rigole, la place est en terre battue.
- **L'Âge d'or**, 50 ans plus tard (on y arrive par le tableau) : la tour est finie (balcon, gargouilles, horloge, toit pointu), le pont est en pierre, le jardin fleuri, le puits fermé par une grille, le coffre du trésorier sur la place.
- **Les Ruines**, 150 ans plus tard : la tour en ruine couverte de lierre, la rivière et le lac à sec, des stalagmites dans la grotte, le pont effondré, le puits écroulé.

**Une attaque au sol sur un sablier** fait **avancer le temps d'une époque** (Chantier → Âge d'or → Ruines → Chantier), **au même endroit** ; les pièces sont gardées. Pour revenir en arrière, il faut faire le tour. Certains sabliers n'existent qu'à une époque (sur les bornes du gouffre, sur la 4ᵉ gargouille). Ce qui est fait reste fait pour toujours.

Les étoiles :
- **Le sommet de la tour** : au Chantier, on monte les échafaudages (des planches manquent) jusqu'au sablier. À l'Âge d'or, on arrive sur le balcon de la tour finie ; quatre gargouilles montent en spirale jusqu'à un sablier qui n'existe qu'à cette époque. Dans les Ruines, on arrive sur une pierre en saillie tout en haut (celles du bas sont tombées) : encore quatre pierres, et le sommet.
- **L'arbre de cent cinquante ans** : dans les Ruines, la **graine d'or** dort au fond de la grotte à sec. Au Chantier, on la plante dans la parcelle du jardinier. À l'Âge d'or, le jeune arbre a soif : il faut **ouvrir la vanne** de la rigole (attaque au sol). Dans les Ruines, un arbre géant a poussé (sans eau, une souche morte) : on grimpe de branche en branche.
- **La clé du puits** : à l'Âge d'or, la clé du coffre du trésorier est tombée dans le puits, à travers la grille. Dans les Ruines, le puits s'est effondré : on y descend par des corniches, jusqu'à une petite grotte sous la place et la **clé rouillée**. On la rapporte au coffre, à l'Âge d'or.
- **La capsule de l'apprenti** (cachée) : au Chantier, une attaque au sol referme la dalle sur le trésor de l'apprenti. À l'Âge d'or, devenu maître maçon, il dit où elle est. Dans les Ruines, c'est une dalle fendue comme les autres (une petite fleur y pousse) : une attaque au sol, au bon endroit.
- **La traversée du gouffre** : quatre passages, chacun n'existe qu'à une époque (planches du Chantier, dalles flottantes de l'Âge d'or, piliers des Ruines, encore des planches), séparés par trois bornes. Le sablier de chaque borne n'existe qu'à l'époque qui mène au passage suivant.
- **Les 8 pièces rouges du temps** : les vraies pièces rouges du jeu (son, chiffre, étoile au-dessus du cadran solaire) : 3 au Chantier, 3 à l'Âge d'or, 2 dans les Ruines, et le compte continue d'une époque à l'autre.
- **100 pièces** : elle ne fait pas sortir du niveau.

Comme dans les autres vrais niveaux : une étoile fait ressortir devant le tableau (menu de sauvegarde), une chute dans le gouffre **tue**, « Quitter le niveau » ressort à plat ventre. Les étoiles sont dans le carnet du mod (bits 16 à 22). Plan détaillé : `docs/trois_epoques_conception.md`.

![Les Trois Époques : la tour au Chantier, à l'Âge d'or et dans les Ruines, la vanne et la rigole, le puits effondré et la clé, le gouffre, et le tableau de la mairie](docs/trois_epoques.jpg)

### Le théâtre du Bourg : Les Coulisses (7 étoiles)

À l'ouest de la Grand-Place de Bourg-Champignon, un **théâtre** rose à colonnes (porte libre, 0 étoile). Dedans : des rangées de fauteuils, une scène, des rideaux rouges, et au fond une **toile peinte** : un studio de cinéma, la nuit. On saute dedans, comme dans un tableau.

Derrière, **un vrai niveau, long et d'un seul tenant** (une seule zone : les pièces se gardent partout). Un studio de cinéma pendant un tournage de nuit : chaque plateau est un décor qui fait illusion **de face** ; derrière, ce ne sont que planches, échafaudages et cordes. Le chemin fait une boucle :
1. **L'allée des artistes** (l'arrivée) : caravanes-loges, projecteurs, le fauteuil du réalisateur. Le régisseur explique le studio.
2. **Plateau 1, la Forêt de carton** : des arbres peints, puis une immense falaise peinte qui barre le hangar. De face, impossible de passer : il faut trouver la fente, passer **derrière le décor** et grimper les échafaudages jusqu'à la passerelle du haut.
3. **Le ravin des décors** : une fosse sans fond où l'on jette les vieux décors. De la passerelle, on saute sur la nacelle d'une **grue de caméra** qui tourne, puis on descend de décor en décor (un panneau couché, une lune en carton, des caisses).
4. **Plateau 2, la Montagne** : une montagne en mousse, en terrasses, sous un ciel peint ; au-dessus, les **cintres** (une passerelle tout autour du hangar, à 3 400 de haut), où l'on monte par la rampe en spirale de la tour de régie.
5. **La rue des loges** : loges, portants de costumes, château d'eau, camion, et le magasin des accessoires (on grimpe sur son toit par des caisses).
6. **Plateau 3, le Château de façade** : un château peint, et son donjon. Ce n'est qu'une façade. Dans le plancher, une **trappe** mène aux **dessous de la scène**, au-dessus du vide. Un **levier** ouvre le **rideau de fer** : le raccourci vers l'allée.

Les étoiles :
- **Derrière le décor** : sur la crête de la falaise peinte du plateau 1 ; on y arrive par derrière, par une planche étroite depuis la passerelle.
- **Le nuage en carton** : sur le grand nuage accroché sous le toit du plateau 2. Dans les cintres, **trois taquets** retiennent trois décors suspendus (le soleil, la lune, le petit nuage) : une attaque au sol sur un taquet fait descendre son décor. Une fois les trois descendus, ils font un escalier depuis le sommet de la montagne. Ils restent descendus **pour toujours**.
- **La dernière prise** : une attaque au sol sur le **clap** géant lance la prise. Cinq marques de lumière s'allument l'une après l'autre sur la montagne, la dernière au sommet : il faut s'y poser à chaque fois en moins de **10 secondes** (un chrono s'affiche). Trop lent : « Coupez ! », on la refait.
- **Le donjon de façade** : de face, un mur lisse ; derrière la façade, une cheminée de planches étroite, où l'on monte en **rebondissant de mur en mur**.
- **Les dessous de la scène** : une attaque au sol sur la trappe, et on tombe sur le monte-charge. Dessous : des **contrepoids** qui montent et descendent, une **plaque tournante**, des poutres, au-dessus du vide ; l'étoile est au bout. Le monte-charge ramène sur la scène.
- **Les 8 pièces rouges du studio** : les vraies pièces rouges du jeu, une ou deux par lieu ; l'étoile apparaît au-dessus du fauteuil du réalisateur.
- **100 pièces** : elle ne fait pas sortir du niveau.

Comme dans les autres vrais niveaux : une étoile fait ressortir devant la toile du théâtre (menu de sauvegarde), une chute **tue**, « Quitter le niveau » ressort à plat ventre. Le rideau de fer ouvert et les décors descendus restent pour toujours. Les étoiles sont dans le carnet du mod (bits 23 à 29). Plan détaillé : `docs/coulisses_conception.md`.

![Les Coulisses : l'allée des artistes, la forêt de carton et ses échafaudages, la grue du ravin, la montagne et les cintres, la rue des loges, le château de façade et ses dessous, le théâtre du Bourg](docs/coulisses.jpg)

### La porte du nord : la Vallée du Miroir (5 étoiles)

La porte du nord de Bourg-Champignon est **ouverte**. Elle mène à une longue vallée de montagne : le bois, le **lac Miroir**, la montée, l'observatoire, et tout au bout **la porte du royaume**, fermée pour l'instant. Au milieu du lac, une île porte un clocher ; ce qu'on prend pour son reflet est un **vrai clocher à l'envers**, sous l'eau, où l'on peut entrer.

| Étoile | Comment |
|---|---|
| Le clocher à l'envers | plonger, entrer par une fenêtre du bas, remonter dans le clocher retourné |
| Le clocher à l'endroit | dix pierres en saillie tournent autour du clocher de l'île |
| Les 8 pièces rouges de la vallée | l'étoile sort sur l'île |
| Les trois miroirs | une attaque au sol sur chaque miroir : le grand arbre, le belvédère de l'ouest, le toit de l'observatoire (réveillés pour toujours) |
| Les aiguilles de l'est | dix piliers étroits jusqu'à la crête |

C'est un lieu de passage, comme la Grand-Route : une étoile ne fait pas sortir, et il n'y a pas d'étoile des 100 pièces. Les étoiles sont dans le carnet du mod (bits 30 à 34). Plan, et suite proposée : `docs/vallee_miroir_conception.md`.

![La Vallée du Miroir](docs/vallee_miroir.jpg)

Au total, le mod ajoute **86 étoiles** : 5 (Vallée du Miroir) + 1 (cachot secret) + 4 (aile) + 4 (Îles et Glacier) + 7 (Collines Sucrées) + 7 (Mine de Cristal) + 3 (fontaine) + 1 (Arsenal) + 1 (grotte de la rivière) + 11 (Grand-Route et Verger Volant) + 12 (Bourg-Champignon) + 7 (Fête Foraine) + 7 (Galerie sans fin) + 7 (Les Coulisses) + 2 (Nuit étoilée et Mer de nuages) + 7 (Les Trois Époques, le tableau secret).

**Dessous des niveaux :** dans les niveaux en plein air, le dessous des sols est texturé (terre sous l'herbe, roche sous la neige…) : on le voit quand on tombe.

**Noms des étoiles :** en entrant dans un niveau ou une salle, la liste de ses étoiles s'affiche (« Étoile : ??? » tant qu'elle n'est pas trouvée, son nom ensuite), et le nom s'affiche quand on prend une étoile.

**La page « Aventure » du menu Start :** dans le menu pause, **Z** (ou L) ouvre une page qui liste chaque lieu du mod, combien de ses étoiles sont trouvées, et le nom de chacune : en doré (avec une étoile pleine) si elle est trouvée, en gris sinon. Cinq pages : le château et la Grande Galerie (la Tour a sa propre ligne, à part de l'aile), les grands tableaux (Collines Sucrées, Mine, Nuit étoilée, Mer de nuages), la Grand-Route et la Fête, Bourg-Champignon, la Galerie sans fin et les Coulisses, et le tableau secret (ses noms restent « ??? » tant qu'il est fermé). Z encore : page suivante ; après la dernière, la page se referme. Si Z est réglé autrement sur ta manette, la page s'ouvre aussi depuis le menu pause : **Mods > Chateau Secret > Page Aventure**, ou en tapant **/aventure** dans le chat ; elle s'affiche alors en jeu (A : page suivante, B : fermer). En haut à droite, le total des étoiles du mod (sur 81).

![La page Aventure du menu Start](docs/menu_aventure.jpg)

**Textures du château :** les salles ajoutées utilisent des textures dessinées pour le mod (`outils/dessiner_textures.py`, préfixe `c_`) : pierre de taille, pierre bleutée de la Tour, briques, damier de marbre, tapis royal, boiseries, planches, roche volcanique, lave, dalles, sable, et pour la Cuisine et la Bibliothèque : carrelage, faïence, fonte, plaques chauffantes, cuivre, soupe, verre, rayonnages de livres, parquet, couvertures et tranches de livres. Le labyrinthe reprend les briques grises du château d'origine, et la Tour ses fenêtres. Les trois tableaux de la galerie sont de **vraies peintures** (`outils/peindre_tableaux.py`, 128×128 en 4 carreaux).

![Textures du château](docs/textures_chateau.png)

![Les trois tableaux](docs/tableaux.png) Les étoiles des tableaux utilisent les emplacements libres des cours bonus « Casquette d'invisibilité » (Îles), « Casquette de métal » (Glacier) : le jeu d'origine n'y utilise que l'étoile n°0. Les Collines Sucrées utilisent l'emplacement du cours n°25 (« The End »), qu'aucune étoile du jeu n'utilise : 7 étoiles libres. Les étoiles de l'ancienne version des Collines (rangées dans le cours « Tour de la casquette ailée ») sont retirées une seule fois de la sauvegarde.

### Easter egg : le couloir de Bowser

Derrière la porte à 8 étoiles, le long couloir rouge mène au tableau de Bowser, avec sa trappe qui fait tomber dans « Bowser dans les ténèbres ». Dans le jeu d'origine, un mur invisible empêche d'aller plus loin que la trappe. Ici, il n'arrête plus personne : celui qui passe la trappe d'un **saut en longueur** traverse le couloir jusqu'au bout, et le **tableau de Bowser** l'envoie **directement au combat** contre Bowser, sans passer par le niveau.

## Progression et portes

Le plan complet (progression, niveaux prévus, où) est dans [`docs/plan_general.md`](docs/plan_general.md).

**Trois portes seulement demandent des étoiles** (toutes les étoiles comptent, celles du jeu comme celles du mod). Le nombre est écrit sur la porte : une étoile dorée et le chiffre, sur une plaque au-dessus de l'encadrement. Tout le reste est ouvert : le but est juste d'explorer un peu avant d'aller plus loin. Les portes à étoiles du château d'origine (1, 3, 8, 30, 50, 70) et ses clés ne changent pas.

| Étoiles | Ce qui s'ouvre |
|---|---|
| 1 | La porte de la Grande Galerie, dans le hall (l'aile et ses tableaux) |
| 15 | La porte de la cour qui donne sur la route du château (puis la Grand-Route et Bourg-Champignon) |
| 30 | La porte de la mairie de Bourg-Champignon (les tableaux de la Fête Foraine et de la Galerie sans fin) |
| toutes (79) | Le 4ᵉ tableau de la mairie, voilé : Les Trois Époques (toutes les étoiles du mod, sauf les siennes) |

Le reste est libre : Arsenal, Tour, salles de l'aile, fontaine, tableaux de la Galerie (Îles, Glacier, Collines Sucrées, Mine de Cristal), portail de la Grand-Route, théâtre du Bourg (Les Coulisses).

**Autres règles :**
- Les **objets de quête** se gardent pour toujours une fois pris : pinceaux de la Galerie sans fin, épis d'or du fermier, mécanismes de la Mer de nuages, graine d'or, vanne, clé et capsule des Trois Époques, décors suspendus et rideau de fer des Coulisses. Les pièces, elles, repartent à chaque visite.
- Dans les vrais niveaux (Collines, Mine, Fête, Galerie sans fin, Coulisses, Trois Époques), **l'étoile des 100 pièces ne fait pas sortir** : on continue à explorer.

## Installation

1. Télécharge **sm64coopdx** (Windows ou Linux) depuis la page *Releases* de son dépôt GitHub (`coop-deluxe/sm64coopdx`).
2. Lance-le une première fois et donne-lui ta ROM US (`.z64`) quand il la demande.
3. **Supprime l'ancien dossier `chateau-secret`** s'il existe, puis copie le nouveau dossier `mods/chateau-secret` dans le dossier de mods du jeu :
   - **Windows** : `%appdata%\sm64coopdx\mods\`
   - **Linux** : `~/.local/share/sm64coopdx/mods/`
4. Dans le jeu : **Host** → **Mods** → active **Château Secret** → lance la partie.

Au premier chargement, le jeu compile les niveaux (`levels/*/`) en fichiers `.lvl`. C'est normal.

## Commandes de test

Tape-les dans le chat du jeu (touche `Entrée` par défaut) :

| Commande | Effet |
|---|---|
| `/secret go` | Va directement dans le cachot secret |
| `/secret pos` | Affiche la position et l'angle de Mario |
| `/aile 1` à `/aile 5` | Va dans une salle de l'aile : 1 galerie, 2 cuisine, 3 bibliothèque, 4 labyrinthe, 5 tour |
| `/niveau iles`, `/niveau glacier`, `/niveau bonbons` ou `/niveau fontaine` | Va directement dans un des nouveaux niveaux |
| `/porte galerie`, `/porte tour`, `/porte arsenal`, `/porte route`, `/porte salon`, `/porte essai3` | Va devant une des nouvelles portes du château |
| `/etage haut`, `/etage bas` | Monte ou descend d'un étage du château |
| `/etage sous-sol`, `/etage rdc`, `/etage 1`, `/etage 2` | Va directement à un étage du château |
| `/coulisses` | Va directement dans Les Coulisses (l'allée des artistes) |
| `/vallee` | Va directement dans la Vallée du Miroir (la porte du Bourg) |
| `/epoques [1\|2\|3]` | Va directement dans Les Trois Époques (à l'Âge d'or, ou à l'époque donnée) |
| `/epoques ouvrir` | Ouvre le tableau secret de la mairie sans avoir toutes les étoiles |

## Modifier ou créer des salles

Tous les niveaux sont décrits en Python dans `outils/generer_salle.py` :

```python
z = Zone(2, spawn=(0, 200, 300, 180), musique="SEQ_LEVEL_HOT")
z.quads += piece(-1500, 1500, 0, 1400, -3200, 600, ouvertures=[("S", 0, 200)])  # pièce avec une niche de porte
z.quads += bloc(-180, 180, 0, 250, -580, -220)                                  # un pilier
z.porte("S", 0, 200, 600, 0x0A, "E_MODEL_CASTLE_DOOR_1_STAR", vers_salle=False)
relier("LEVEL_GALERIE", hub, 0x0B, z, 0x0A)                                      # relie deux portes
```

Après chaque modification :

```bash
python3 outils/generer_salle.py
```

Recopie ensuite le dossier du mod dans le jeu.

**Règle des portes :** deux portes reliées sont comme les deux faces d'une même porte. L'une est tournée vers sa salle (`vers_salle=True`), l'autre vers son mur (`vers_salle=False`). Sinon, Mario ressort du mauvais côté.

**Étoiles nécessaires :** voir `PORTES_HALL` et `PORTES_GALERIE` en haut de `main.lua`.

**Textures :** le dictionnaire `TEX` en haut du générateur. Choix actuels :
- tomettes ocre `inside_09003000` (sols) ;
- pierre grise `inside_0900B000` (murs) ;
- planches de bois `inside_09003800` (plafonds) ;
- damier de marbre `inside_09004000` (plateformes) ;
- tapis rouge `inside_09005000` ;
- briques grises `fire_09006000` ;
- dallage `fire_09005000` ;
- briques rouges `fire_09004800` ;
- roche sombre `fire_09005800` ;
- lave `texture_waterbox_lava`.

Les deux niveaux utilisent aussi les textures des niveaux herbe (`grass_*`) et neige (`snow_*`), avec un ciel (`fond=`) et de la neige qui tombe (`effets=`).

**Images des tableaux :** remplace `levels/galerie/tableau_iles.rgba16.png` ou `tableau_glacier.rgba16.png` par n'importe quelle image PNG 64×64, puis relance le générateur. Les images actuelles sont des captures prises dans les niveaux.

Le générateur ne gère que les textures 32×32 du jeu (plus ces images de tableaux). `inside_09000000`, `09001000`, `09002000`, `09007000`, `09009000`, `0900A000` et `0900B800` n'ont pas ce format.

**Repères de taille :** Mario mesure environ 160 unités. Un saut simple monte d'environ 220 unités et un double saut d'environ 350.

**Vérification complète, en une commande :** `python3 outils/verifier_tout.py`. Elle régénère tous les niveaux en réparant tout seul ce qui peut l'être, puis liste ce qui reste, zone par zone (code de sortie 1 s'il reste quelque chose). `--sans-generer` relit seulement les derniers rapports.

**Vérificateur automatique (`outils/verifier_niveau.py`)** : à chaque génération, chaque zone est contrôlée avant d'être écrite, et le rapport va dans `outils/rapports/` (avec les coordonnées de chaque défaut). Il signale :
- les **faces superposées** (deux faces visibles dans le même plan, qui clignotent). Réparation automatique : si l'une recouvre entièrement l'autre, la plus petite devient un décalque (dessinée par-dessus sans clignoter) ; sinon elle est décollée de 2 unités. Un décalque qui dépasse de la face dessous laisserait voir à travers le mur : c'est pour ça qu'il faut un recouvrement complet ;
- les **murs à une seule face** : une paroi d'épaisseur nulle (souvent entre deux salles, ou l'encadrement d'un passage). Vue de côté, elle disparaît, et Mario la traverse par derrière. Réparation automatique : le mur est épaissi (60 unités, moins s'il y a quelque chose plus près) avec une face arrière et des tranches ; si deux parois sont dos à dos, la face recouverte est découpée pour ne garder que ce qui dépasse ;
- les **murs trop minces** (moins de 30 d'épaisseur : Mario passe à travers) ;
- les **faces retournées** (le devant est enfoui dans un volume plein) ;
- les **sols chevauchés** (deux sols presque à la même hauteur) ;
- les objets **enterrés, dans un mur ou dans le vide** (les pièces, caisses, etc. sont reposées au sol) ;
- les **passages trop bas** : un sol où l'on marche avec un plafond solide à moins de 160 au-dessus (Mario s'y coince).
- les **bords sans épaisseur** : une face visible dont un bord ne touche rien (une feuille de 0 vue par la tranche : le haut d'un mur qui n'atteint pas le plafond, l'encadrement d'un passage percé dans une paroi de 0, un toit en simple feuille). Les toits ont maintenant une vraie épaisseur avec leurs rives, et leur dessous repose juste sur le haut des murs. Le bas d'un mur posé sur un sol, un bord enterré, une fenêtre peinte contre un mur et le bord de la carte ne comptent pas ;
- les **volumes ouverts par en dessous** : un bloc qui déborde dans le vide sans face de dessous (créneau, parapet, corniche, rambarde, table…). D'en bas, on voit le ciel au travers et le morceau « ne tient sur rien ». Réparation automatique : on ajoute sous le volume la copie de son dessus, sans collision ;
- un **mur invisible** (limite du niveau) épaissi automatiquement reste invisible (avant, ses tranches se voyaient dans le ciel comme deux fils) ;
- les **sols ignorés par le moteur** : le jeu ne prend pas le sol le plus haut sous Mario mais le premier de sa liste, triée par la hauteur du premier sommet de chaque triangle. Un sol caché sous une rampe pouvait passer avant elle, et Mario tombait à travers la rampe. Le générateur met maintenant le sommet le plus haut en premier, et le vérificateur simule ce choix partout.

Les défauts restants après réparation sont surtout des faces cachées sans effet en jeu (dessus de poteaux enfouis sous un tablier, etc.). Les **tests en jeu** complètent la vérification : `outils/tests/testeur.lua` (parcours, robots, boss) et `outils/tests/monstres.lua` (chaque monstre apparaît bien, au sol et hors des murs).

Les marches de plus de 30 de haut demandent un saut (Mario vérifie les murs à 30 et 60 au-dessus de ses pieds) : on utilise des rampes à la place. Un « robot » du testeur (`lancer_parcours`) suit aussi des chemins au stick, comme un joueur, et signale chaque endroit où il bloque, tombe de haut ou se cogne.

## Structure

```
mods/chateau-secret/
├── main.lua                 ← portes du hall, secrets, étoiles requises, commandes
├── menu_aventure.lua         ← la page « Aventure » du menu Start (lieux, étoiles trouvées, noms)
├── suite_aventure.lua       ← l'aventure : la Grand-Route (étoiles sans sortie, quêtes, moulin, pont, Roi Goomba…)
├── route_donnees.lua        ← positions de la Grand-Route (écrit par outils/aventure_route.py)
├── village.lua              ← Bourg-Champignon (quêtes, moulin, clocher, égouts) ; donnees_village.lua (généré)
├── village_tableaux.lua     ← les tableaux de la mairie, la Fête Foraine, la Galerie sans fin, le carnet d'étoiles
├── voute_celeste.lua        ← les tableaux du 1er étage (Nuit étoilée, Mer de nuages), la clé du Salon
├── types_niveaux.lua        ← les trois types de lieux (hub, vrai niveau, petit niveau bonus) et leurs règles
├── donnees_fete.lua, donnees_labyrinthe.lua, donnees_ciel.lua ← positions et tableaux (écrits par les générateurs)
└── levels/
    ├── salle_secrete/       ← salle secrète (1 zone)
    ├── galerie/             ← nouvelle aile (5 zones : galerie, cuisine, bibliothèque, labyrinthe, tour)
    │                          + tableaux peints (tableau_*_0..3.rgba16.png) et textures du château (c_*.rgba16.png)
    ├── iles/                ← niveau « Les Îles du Ciel »
    ├── glacier/             ← niveau « Le Glacier »
    ├── bonbons/             ← niveau « Les Collines Sucrées » + ses textures dessinées (*.rgba16.png, 64×64)
    ├── mine/                ← niveau « La Mine de Cristal » + ses textures (m_*.rgba16.png)
    ├── route/               ← niveau « La Grand-Route » (relais, auberge, Verger Volant) + ses textures (r_*.rgba16.png)
    ├── village/             ← niveau « Bourg-Champignon » + textures (v_*) + les 3 tableaux de la mairie
    ├── fete/                ← niveau « La Fête Foraine » + ses textures (f_*)
    ├── labyrinthe/          ← niveau « La Galerie sans fin » (8 zones) + textures (g_*) + les 9 tableaux (tableau_l_*)
    ├── nuit/                ← niveau « La Nuit étoilée » + les textures du ciel (n_*)
    └── nuages/              ← niveau « La Mer de nuages »
actors/gaufrette_mobile/     ← la gaufrette mobile (modèle, collision, textures)
actors/plateau_tour/         ← le plateau mobile de la Tour
actors/cage_mine/, wagonnet/, roue_poulie/, mur_fissure/ ← les objets de la mine
actors/ailes_moulin/, planche_moulin/, pont_suspendu/, epi_or/, barriere_portail/ ← les objets de la Grand-Route
actors/grande_roue/, nacelle/, manege/, cheval_bois/, palet/, taupe/, wagon/ ← les attractions de la Fête
actors/pinceau/, ilot_nuit/, cadre_dore/, toile_peinte/ ← les objets de la Galerie sans fin
actors/anneau_*/, nuage_*/, arc_en_ciel/, bouton_ciel/, soleil_*/, girouette/ ← les objets de la Nuit étoilée et de la Mer de nuages
outils/generer_salle.py      ← générateur de niveaux (toutes les salles et tous les niveaux)
outils/aventure_route.py     ← la Grand-Route (utilise le générateur)
outils/aventure_village.py   ← Bourg-Champignon
outils/aventure_fete.py      ← la Fête Foraine (attractions, palais des glaces)
outils/aventure_labyrinthe.py ← la Galerie sans fin (les 8 zones et leurs tableaux)
outils/aventure_ciel.py      ← la Nuit étoilée et la Mer de nuages
outils/dessiner_textures.py  ← dessine les textures (Collines Sucrées et château) ; `python3 outils/dessiner_textures.py docs/` refait les planches
outils/peindre_tableaux.py   ← peint les tableaux (galerie, auberge, mairie, Galerie sans fin)
outils/archive_nouveau_chateau/ ← refonte de l'intérieur du château, mise de côté
```

## Tests automatiques

`outils/tests/testeur.lua` est un mod de test. Il ouvre la trappe du hall (trois attaques au sol), se fait mordre par le coffre du cachot, le calme d'un coup de poing, prend l'étoile et remonte par la corde. Il fait passer Mario par toutes les portes, vérifie les verrous à étoiles et le retour devant les portes du hall. Il saute aussi dans les trois tableaux, marche sur le pont de gaufrette, rebondit sur une gelée et sur la super-gelée, se fait emporter par une gaufrette et par l'ascenseur du gâteau, nage dans le chocolat, monte sur la fontaine et sur une gaufrette du lac, entre dans la cale du bateau (le courant, la montée du grand mât jusqu'au poirier et le saut sur la vergue, le bloc de la casquette de métal, la descente au fond et l'étoile), descend le toboggan de la maison en suivant tout seul le tracé (`outils/tests/chemin_toboggan.lua`, écrit par le générateur) et prend son étoile, active l'interrupteur des Îles, prend une étoile et tombe dans le vide pour vérifier le retour devant le tableau. Il vérifie qu'on ne meurt pas dès qu'on passe le bord d'une plateforme, passe par l'Arsenal, le Salon des Voyageurs (porte fermée, puis ouverte après l'arrivée par le tableau du village), la salle d'essai et la route (trou secret de la buse, grotte, tuyau de retour, étoile), monte sur les plateaux mobiles de la Tour, saute de la cuisinière à l'étagère puis au buffet de la Cuisine à taille normale et touche le mini-champignon (Mario rapetisse), monte dans la vapeur d'une marmite de la Cuisine géante, se brûle sur une plaque, se fait emporter par les poêles et prend l'étoile du bocal (on ressort dans la cuisine normale, Mario reprend sa taille), quitte la cuisine géante par le menu Start, ouvre le pan secret de la Bibliothèque d'un coup sur le livre doré et entre dans la niche, fait sortir les livres de la Bibliothèque d'un coup de poing sur le livre d'or, monte sur la mezzanine, attend que les livres rentrent, se fait emporter par l'échelle roulante, saute sur le plus haut rayon et prend l'étoile (retour dans la bibliothèque normale, le pan reste ouvert), plonge dans la fontaine de la cour et prend l'étoile de la vasque et celle de la grotte engloutie, entre dans la Mine de Cristal (cage d'ascenseur, navette, étoile des 100 pièces, chute dans le puits, cage du puits, mur fissuré qui saute, ravin, deux étoiles), passe le portail de la Grand-Route, monte sur une planche du moulin, fait les quêtes (épis d'or, course), entre à pied dans la clairière (la garde du Roi Goomba se réveille) et bat le Roi Goomba, prend les 11 étoiles sans sortir du niveau (pièces rouges et 100 pièces comprises), tombe dans les gorges (le torrent ramène à la source), passe sous la cascade jusqu'à la grotte (la grotte, sous le lit de la rivière, n'est pas de l'eau), sort par « Quitter le niveau » de chaque niveau de l'aventure, parcourt les allées de la Fête Foraine (robot), y prend chaque étoile (celle du tape-taupe doit s'envoler au sommet de la roue, celle du marteau à la plateforme du grand huit) et vérifie qu'elle ramène devant le tableau de la mairie, entre dans le chapiteau par le rideau (trapèzes, poteau du mât, filet qui rattrape sans blesser et ne relance pas trop haut, pièces gardées en entrant ; trapèzes immobiles avant le canon ; canon : un tir raté ne change rien, le bon tir passe les 3 cerceaux et lance les trapèzes, sans étoile ; étoile tout en haut ; sortie par le rideau du fond), prend l'étoile du manège (attaque au sol sur la boule dorée), vérifie qu'après une étoile Mario reste devant le tableau, parcourt la Galerie sans fin (pièces gardées d'un tableau à l'autre, chute mortelle, chaque étoile ressort à la mairie, le rocher givré, les 100 pièces), vérifie que le tableau voilé des Trois Époques repousse Mario puis s'ouvre, y avance le temps par les sabliers (pièces gardées, Mario arrive debout au même endroit, y compris par les sabliers d'une seule époque), ouvre la vanne, prend la graine d'or et la plante, descend dans le puits effondré chercher la clé et ouvre le coffre, grimpe dans l'arbre de 150 ans, referme puis rouvre la capsule, ramasse les 8 pièces rouges du jeu sur les trois époques (l'étoile ne sort qu'à 8), monte la tour par les trois époques, traverse le gouffre, tombe dedans (une vie en moins), prend les 7 étoiles, passe la porte du théâtre du Bourg et saute dans sa toile, monte sur la passerelle du plateau 1 et prend l'étoile de la falaise, se fait emporter par la nacelle de la grue, défait les trois taquets des cintres (les décors descendent) et monte de décor en décor, rate puis réussit la dernière prise (5 marques à temps), monte au donjon, tombe par la trappe sur le monte-charge et remonte avec lui, se fait emporter par un contrepoids et par la plaque tournante, abaisse le levier (le rideau de fer remonte), ramasse les 8 pièces rouges des Coulisses, tombe dans le ravin (une vie en moins), vérifie que les décors et le rideau restent à la visite suivante, saute vite dans un tableau sans se cogner, entre dans l'auberge et dans le tableau du Verger (grimpe le grand pommier de touffe en touffe ; chaque étoile du Verger fait ressortir du tableau), revient au château par l'arche, saute dans la Nuit étoilée (tremplin sans puis avec la casquette ailée (qui ne lance pas trop haut), les sept anneaux, la constellation qui s'éteint quand on se pose, l'étoile du croissant de lune, puis l'étoile redevenue bleue quand on revient) puis dans les deux tableaux de nuages (arc-en-ciel et nuage fondant par la gauche, le soleil rallumé par une charge au sol et l'orage qui se dissipe ; nuages-ascenseurs, rafale du pont, abri du pilier, vent contraire au bord du monde et réveil du vent par la droite ; le courant d'air de la tour, l'étoile du jardin des vents, chute et sortie devant le bon tableau sans menu de sauvegarde), prend la clé du 1er étage dans le Salon, saute par-dessus la trappe du couloir de Bowser et entre dans le tableau du fond, puis écrit `TEST: OK` ou `TEST: ECHEC` pour chaque étape dans la console. `outils/tests/monstres.lua` vérifie que les ennemis restent à leur place (ni tombés, ni disparus). `outils/tests/visite.lua` fait le tour des salles pour les captures d'écran (voir `docs/captures_salles.png`).

Le mod de test se construit en mettant bout à bout `outils/tests/chemin_toboggan.lua`, `mods/chateau-secret/donnees_fete.lua` (les positions de la Fête) et `outils/tests/testeur.lua` dans un `main.lua`.

Pour ne lancer qu'une partie des étapes, mets `FILTRE_TESTS = "route : "` (par exemple) au début du fichier. Pour lancer les étapes dans l’ordre jusqu’à une étape donnée (sans les suivantes), mets `FILTRE_JUSQUA = "nom de l’étape"`.

Pour l'utiliser, copie le fichier dans le dossier `mods` du jeu à côté de `chateau-secret`, active-le, puis lance une partie. Désactive-le pour jouer normalement.

## Notes techniques (pièges rencontrés)

- **Un `WARP_NODE` ne doit pas utiliser de variable Lua** (`LEVEL_GALERIE`) : le compilateur de niveaux de sm64coopdx plante au chargement du mod. Le générateur écrit donc le numéro du niveau (50, 51), et `main.lua` corrige la destination si un autre mod a décalé les numéros.
- **Un niveau de mod ne s'atteint depuis un autre niveau qu'avec `warp_to_warpnode` / `warp_to_level`** (DynOS), pas par un passage normal du jeu. Les passages entre salles d'un même niveau fonctionnent normalement.
- **Derrière une porte, il faut un couloir** : l'animation « pousser/tirer » fait avancer Mario à travers la porte. Les portes ajoutées au château sont posées contre un mur plein, elles jouent donc leur propre séquence (ouverture, fondu, warp).
- **Le modèle de porte du jeu est centré sur son origine** (ce n'est pas la charnière). L'ancienne version plaçait l'objet à la charnière : les portes étaient décalées d'une demi-largeur.
- **Retour au château par une porte** : la porte d'une zone du mod vise le noeud 0x03 du hall (une porte du jeu, donc transition en cercle). `main.lua` change la destination pour la bonne zone du château et replace Mario devant la bonne porte, avec l'animation de sortie du jeu.
- **Textures dessinées pour le mod** : un PNG à côté du niveau suffit (`#include "levels/bonbons/biscuit.rgba16.inc.c"` dans le code du niveau, DynOS lit le `.png`). Le jeu sur PC accepte le 64×64.
- **Plateformes mobiles** : un objet Lua de la liste `OBJ_LIST_SURFACE` avec un modèle et une collision d'acteur. Il recalcule sa position à chaque image à partir du temps global (même position pour tous les joueurs) et met le déplacement dans `oVelX/oVelZ` : c'est ce que le jeu utilise pour emporter Mario.
- **L'ordre des `level_register` donne les numéros de niveaux** : un nouveau niveau se déclare toujours en dernier.
- **Les warps de DynOS (`warp_to_warpnode`) n'appellent pas toujours `HOOK_ON_WARP`**, et pendant ce hook `gNetworkPlayers` n'est pas encore à jour : `main.lua` vérifie donc aussi l'arrivée à chaque image.

- **Étoiles sans sortie** : le jeu montre une bulle « Wow! Another Power Star! » (avec la question de la sauvegarde) et les bulles de paliers du château (« la grande porte s'ouvre… »). Dans la Grand-Route, `gBehaviorValues.ShowStarDialog` et `ShowStarMilestones` sont coupés, et le mod sauvegarde lui-même. Pendant la danse de l'étoile, le jeu fige les objets.
- **Les ennemis que le jeu fait apparaître eux-mêmes** (les anneaux du Wiggler, par exemple) utilisent des modèles et des animations que les niveaux de mod ne chargent pas : ils s'affichent en morceaux. On choisit des ennemis complets (Goombas, Thwomps, Chuckya…).
- **`spawn_no_exit_star` prend le numéro de l'étoile dans l'objet qui l'appelle** : il faut l'appeler depuis le comportement d'un objet (ici, un « donneur » invisible), pas depuis un crochet de Mario.

## En cas de problème

- **Un niveau n'apparaît pas ou le jeu affiche une erreur au chargement du mod :** ouvre la console (touche `F1`). Les erreurs DynOS y apparaissent avec le nom du fichier en cause.
- **Une porte du château est mal placée :** place-toi contre le mur à l'endroit voulu, tape `/secret pos`, puis ajuste `x`, `y`, `z` et `angle` (direction vers la pièce) dans la table `PORTES` de `main.lua`.
- **Mario ressort d'une porte dans un mur :** vérifie la règle des portes ci-dessus.
