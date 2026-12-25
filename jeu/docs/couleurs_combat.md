# Les couleurs et les combats (validés le 24 décembre)

24 décembre. L'audit (`audit_refonte.md`) est **validé en entier**, avec la première proposition pour les choix A à F, sauf ce qui est corrigé ici. **Le joueur a tout validé** (24 décembre, 15 h) : premier lot, puis, sans nouvelles de lui, le reste de l'audit et tout ce qui est écrit ici.

## Ce que le joueur a décidé
- **Le cercle, c'est le jaune** (la lumière). Les autres couleurs ont chacune leur effet.
- **Jaune** : une tache violette ne passe pas le trait ; si elle **touche** du jaune, elle s'arrête, tremble un moment, puis explose de lumière (jamais de tache intouchable parce qu'on a peint sous elle).
- **Bleu** : ce qui marche dessus **glisse et suit le trait** jusqu'au bout ; dans une grande zone, il file tout droit et il est expulsé. Ocre glisse aussi. Faire flotter une chose peinte en bleu : **seulement dans l'eau** (elle remonte à la surface).
- **Rouge** : brûle tout le monde, Ocre compris ; les ennemis **reculent d'un bond**, sauf les ennemis de feu.
- **Orange, violet** : comme proposé. Violet : on peint **l'ombre au pied de la chose**.
- **Peinture fraîche, peinture sèche** : validé avec enthousiasme. Tout ce qu'on peint reste ; le pouvoir s'affaiblit, puis s'éteint quand ça sèche. Repasser dessus le réveille. Une ombre ne sèche pas.
- **Taches grises** : validé. Une tache reste grise tant qu'on n'a pas la couleur contraire à la sienne ; ce jour-là, son encre apparaît.
- **Violet** : transforme en ombre n'importe quel objet, personnage ou ennemi. Du jaune le ramène. Se faire avoir la première fois est voulu.
- **Un ennemi en ombre fait toujours mal** : c'est un monstre des ombres, qu'on ne peut plus toucher. Du jaune le rend normal.
- **Un objet en ombre le reste**, même après avoir quitté le jeu, comme la peinture au sol.
- **Les taches déjà vues reviennent** dans les lieux suivants, mêlées aux nouvelles.
- **Rien de coloré au début, sauf Ocre** : ni Plume, ni les tableaux, ni les croquis, ni les menus. « Absolument tout. »
- **Aucun ennemi ne bloque la progression avant les couleurs.** Un ennemi impossible à battre, à l'écart, pour titiller ceux qui explorent : oui, mais très léger.
- **Nouveaux ennemis** (plus bas) : gardés en réserve, à faire quand on ira dans leur lieu.
- **Repeindre une maison** ne rend que les couleurs qu'on a. Avec le jaune seul, pas de rouge. On repasse à chaque nouvelle couleur, ou une fois pour toutes les couleurs trouvées entre-temps.
- **Le coup de pinceau peint les objets** : pas de maison ni de chose repeinte avant de l'avoir appris (Fusain, après le bleu). Et il **étourdit bien les ennemis**.
- **Fait** (le flacon de Fusain, après Sépia ; `heros.gd`, `trace.gd`, essai `fixatif`). Bien plus tard dans le jeu : un outil qui **fixe** l'effet de la peinture pour toujours (un fixatif), ou des améliorations qui le font durer plus longtemps.
- **Fait** (l'eau claire, après la fin ; essai `eau_claire`). Pour la toute fin, pas pressé : une super peinture qui efface facilement toute la peinture qu'on a mise dans le monde.

## Trois défauts signalés (causes trouvées le 24 décembre, rien n'est corrigé)
- **Le pinceau traverse les murs et les objets** : la collision d'Ocre fait 0,34 m de rayon, le pinceau dépasse la main de 0,86 m, et rien ne l'arrête (`_ecarte` ne regarde que le corps d'Ocre). Proposé : le pinceau sent ce qui est devant et se replie ; Ocre un
  peu plus large contre les murs seulement (pas pour les bords ni les portes).
- **Des choses à moitié dans le sol** : le plateau du monte-sacs du moulin (BOU-M17) est posé à 2 cm, sur un sol en pente : l'herbe passe au travers. Proposé : un outil qui mesure chaque chose contre le sol et contre ses voisines, dans tous les lieux
  (surfaces confondues, choses enfoncées, choses qui flottent), et un socle sous le monte-sacs.
- **Maison repeinte : tout devient vrai d'un coup** : `vive` met toute la maison à ses vraies couleurs (`shaders/bati.gdshaderinc`), toit rouge compris. Et le bois compte comme du jaune (`familles`) : il est orangé dès la première couleur.

## Ce qui reste coloré aujourd'hui dans le monde gris (vu en images le 24 décembre)
Plume (crête, bec, queue), la toile du Jardin (JAR-S1), les taches (violettes), les gommes (rose et bleu), les éclats, les noms en rouge dans les bulles, les ombres un peu violettes. Avec le jaune seul, le bois est déjà orange.
Ennemis avant le jaune : Jardin JAR-N1 à N6, bourg BOU-N1 à N6, clocher CLO-N1 et **CLO-N2, posée sur la montée** (à déplacer ou à contourner).

## Une seule règle pour tous les combats (validée)
Une tache qui touche sa **couleur contraire, fraîche**, tremble puis explose de lumière. Les autres couleurs la bousculent, sans la battre. **Sa propre couleur ne lui fait rien** (une tache rouge ne craint pas le sol brûlant).

| Couleur | Ce qu'elle fait à tout le monde | À Ocre | Sur une chose |
|---|---|---|---|
| Jaune | éclaire ; les violettes ne passent pas | éclaire dans le noir | cercle : l'allume, montre ce qui est caché, ramène une ombre |
| Bleu | glisse le long du trait | glisse, saute plus loin au bout | dans l'eau : elle remonte à la surface |
| Rouge | recule d'un bond | le brûle aussi | le papier brûle ; une pierre plate chauffe, l'air chaud porte |
| Vert | rebondit | rebondit ; grimpe sur un mur peint | une caisse saute sur place, avec ce qui est dessus |
| Orange | l'étincelle renverse, de loin ; le bruit attire les autres | | allume et fait sauter |
| Violet | devient un monstre des ombres | se couche dans son ombre, tout de suite (Maj), tant qu'il a du violet | devient une ombre |

**Le vert, tranché et validé** : au sol il rebondit, sur un mur il fait grimper (le lierre, déjà dans le jeu). Pas de ralentissement : le jaune arrête déjà. Ce qui fait rebondir : de grosses feuilles qui poussent dans la peinture, comme le tapis de feuilles des Collines.
Sans double ni triple saut, c'est le vert qui rend la hauteur.

**Suivre le trait bleu, c'est faisable** : le jeu garde la peinture dans une grille (384 cases de côté : 0,3 à 0,4 m au Jardin et au bourg, 0,8 m au Grand Pays, à affiner). L'ennemi regarde devant lui, un peu à gauche, un peu à droite, et tourne vers le bleu ; du bleu
partout : il va tout droit et sort.

## Les taches

| Tache | Arrive | Ce qu'elle fait | Sa couleur contraire, et comment |
|---|---|---|---|
| Violette | Jardin, bourg | se cache dans l'ombre des maisons, s'arrête devant le jaune | jaune : fermer le cercle, ou peindre sous elle |
| Orange | Vallée | éclate en étincelles quand on est tout près | bleu : l'attirer sur un trait tracé d'avance ; le lac l'éteint aussi |
| Rouge | Collines | charge tout droit en laissant un trait brûlant | vert : en peindre sur son chemin, elle s'envole |
| Verte | Mine | rebondit par-dessus les traits | rouge : là où elle retombe (son ombre montre où) |
| Bleue | Fête | trop rapide pour être rattrapée | orange : l'étincelle, de loin |
| Jaune | Coulisses | éblouit, efface l'ombre d'Ocre | violet : passer derrière, peindre son ombre |

**Deux taches de couleurs contraires qui se rentrent dedans se battent l'une l'autre.** D'où l'intérêt de faire revenir les anciennes, et d'un trait bleu qui en envoie une dans l'autre.

*Tout ce tableau est fait* (`encres.gd`, `sol.gd`, `Objets.Tache`), et le violet sur n'importe quoi aussi (`ombres.gd`).

## Les nouveaux ennemis (faits : `objets_betes.gd`)
Aucun ne ferme le chemin de l'histoire : on peut tous les contourner. Aucun ne se bat en tapant plus fort.
- **Le Faufil** (Coulisses) : une ombre énorme, qu'on ne peut pas toucher. Un trait de jaune ne l'arrête pas. Un **rond** de jaune ou un projecteur : c'est une minuscule bestiole très timide, qui se sauve. Si on s'accroupit, elle revient, et elle devient une amie qui nous suit. Pendant la poursuite de Fusain, ils se tiennent tranquilles.
- **Le Pot de colle** (Fête) : il adore Ocre et se colle à ses jambes ; on court lentement, on ne saute plus. Le frapper colle le pinceau. On l'amène à quelqu'un d'autre : il s'y colle, content, et il y reste pour toujours. Une tache fait l'affaire aussi, et elle ne bouge plus. Le bleu frais, l'eau et l'ombre le font lâcher ; près d'un stand, il lâche tout seul et attend son tour.
- **L'Agrafeuse** (Livre animé) : cinq agrafes, puis elle est vide. Un petit « clic » prévient avant chaque agrafe. Celles qui se plantent dans un mur font une échelle : c'est comme ça qu'on monte chercher la perle du toit de la ville blanche. Là, elle se recharge toujours.
- **Le Rouleau adhésif** (Sépia) : il file en laissant un ruban collant. On le fait tourner autour d'une lanterne jusqu'à ce qu'il soit tout déroulé. Les deux ont toujours une lanterne dégagée tout près.
- **Le Caméléon de carton** (Rêve) : il prend la couleur du sol. Seuls ses yeux se voient. On peint le sol sous lui, on le voit changer, puis on lui donne la couleur contraire : il devient arlequin, et il est ravi.

## Les autres
Punaise : un coup de pinceau la retourne, ou du vert la fait sauter ; puis on lui saute dessus. Taille-crayon : l'esquiver, ou du bleu au sol. Gomme : aucune couleur ne l'arrête, elle s'use en mangeant la peinture. Buvard : la mauvaise
couleur à boire.

## Le violet sur n'importe quoi
Faisable : chaque décor est une pièce à part, avec sa collision (44 au Jardin, 65 au bourg, 122 au Grand Pays). Le sol, les falaises et ce qu'on ne peut pas contourner restent. Un habitant en ombre parle toujours. Les sorties et les éclats
ne changent pas. Une goutte jaune repousse près d'une ombre. Une chose haute donne une longue ombre : un pont. État enregistré dans la partie.

## Les grands combats
Clocher : les cloches (sans couleur). Lac de la Vallée : trois cercles jaunes. **Roi des taches** : rouge ; du bleu sur du jaune sous lui, et c'est le premier vert du jeu : il s'envole. Mine : le duel. Fête : la roue. Coulisses : la poursuite. Sépia : le
Grand Buvard, inchangé.

## Premier lot (validé)
Jardin, bourg, clocher seulement. 1. Les règles de l'audit (vie, bocaux, sauts, bancs). 2. Tout gris sauf Ocre, menus et Plume compris. 3. Le jaune : trait, cercle, peinture fraîche et sèche, lumière dans le noir, taches violettes. 4. Pas de coup de pinceau au
début. 5. Les trois défauts. Puis une version à essayer, avant le bleu et le reste. Les anciennes parties repartent de zéro. Le manuel ne bouge pas. **Fait.**

## Deuxième lot : le premier acte jusqu'au bleu. **Fait.**
La grosse tache réveillée par la cloche, la Galerie au crayon, les trois aventures de la Vallée, **Marine** la gardienne du bleu, (la Lanterne démontée et ses trois pièces sont parties au petit phare, après le jaune : `debut.md`) et les premières **taches orange** (sur la rive du lac, une fois le bleu trouvé).

### Marine (`scripts/objets_marine.gd`, essai `marine`)
- **Avant les trois miroirs**, une ombre timide sous le papier, qui s'écarte. Au troisième miroir, les rayons entrent dans le lac : on la voit, et ce qu'elle serre.
- **Le combat** : on marche sur le papier, elle nage dessous et nous suit. Une bosse se gonfle, elle crève la feuille, coincée jusqu'au ventre pendant 8 à 10 secondes : on ferme un rond jaune autour d'elle. Sous la feuille, la lumière ne passe pas.
- **Rond 1** : elle ne fait rien. **Rond 2** : elle feint une fois ailleurs, et elle tape sur la feuille : un pli court sur le papier, on saute par-dessus. **Rond 3** : deux feintes, trois coups, et chaque coup fait s'envoler
  la peinture : il faut fermer le rond entre deux plis. Cinq gouttes jaunes jaillissent chaque fois qu'elle sort : on ne manque jamais de peinture.
- Quitter le lac arrête le combat ; les ronds gagnés restent. La difficulté change sa vitesse et le temps qu'elle reste coincée.
- **Après** : le papier devient de l'eau sous nos pieds, on nage pour la première fois. Elle vit dans le lac, et on peut lui parler.

### La tache orange (`Objets.Tache`, encre `orange`, essai `orange`)
Tout près de nous, elle s'arrête, gonfle et grésille moins d'une seconde, puis éclate en étincelles (2,5 m ; les autres taches en voient des étoiles). Ensuite elle souffle trois secondes, toute petite : du bleu sous elle, et c'est fini.
Elle n'ose pas non plus franchir un trait bleu frais, et l'eau l'éteint. Dans un générateur : `ob("tache", x, z, 0.2, encre="orange", si="pigment:bleu")`.
