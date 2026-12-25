# Les règles du jeu

On ne copie plus Mario 64 : on garde les bonnes idées, et tout part d'une seule question, **qu'est-ce qu'on fait avec un pinceau ?**

## Le fil des couleurs : trouver, mélanger, séparer, éclairer
1. **Trouver.** Une **primaire** (jaune, bleu, rouge) ne se fabrique pas : elle se trouve, c'est un pigment. Elle donne un **pot**.
2. **Mélanger.** Entre deux primaires connues, la palette montre un « ? ». Le mélange se fait **une première fois soi-même**, à un endroit du monde. Ensuite, le pinceau le refait tout seul.
3. **Séparer.** À la fin du Rêve, la petite Garance donne le **couteau à palette** : une goutte mélangée remplit aussi les deux pots d'où elle vient.
4. **Éclairer.** À la fin du jeu, une lanterne et trois verres : rouge, vert, bleu. Voir « La lumière », plus bas.

## La vie, les gouttes, les perles
| | |
|---|---|
| **La vie** | **trois pastilles d'ocre** au début (cinq au crayon, deux à l'encre), **et une de plus après chacun des trois grands moments** : le bleu, la Fête sauvée, la fin du Rêve. Un choc en retire une, une chute dans le vide aussi. Une goutte en rend **un quart** (quatre gouttes, une pastille), **un banc les rend toutes** ; à zéro, Ocre pâlit et se réveille sur le dernier banc où il s'est assis (sinon, au début du lieu), sans perdre un éclat. Il n'y a pas de réserve. |
| **Les bocaux** | un par primaire. Ils sont **petits au début : vingt mètres de trait** chacun. Dix agrandissements (deux chez Mimosa, les autres offerts ; le premier au petit phare), quatre mètres à chaque fois. Pleins, ils sont pleins ; vides, on ne peint plus. |
| **Le trait** | chaque pinceau a son plus fin et son plus large ; ce qu'on gagne (couleurs, croquis, poils plus longs) pousse le plus large. **En peignant, la molette ou la croix (haut, bas) choisit entre les deux**, et le choix est gardé pour chaque pinceau (`pinceaux.gd`). Plus large, plus gourmand. |
| **Le trait** | **tout fin au début**. Il s'élargit à chaque couleur retrouvée, tous les quatre croquis de Garance, avec les poils plus longs de Mimosa et selon le pinceau. Plus il est large, plus il boit (`Pinceaux.large()`, `cout()`). |
| **Un choc** | renverse **un tiers du bocal le plus plein** : la couleur exacte, la quantité exacte, en gouttes par terre, quelques secondes pour les reprendre. |
| **Les gouttes** | elles ont toutes une vraie couleur, mais **restent grises tant qu'on ne la connaît pas**. **On les ramasse toujours**, même en pleine vie et pot plein. Grise ou connue : un quart de vie, s'il en manque. Primaire : elle remplit aussi son pot. Mélangée : avec le couteau, elle remplit ses deux pots. Elles reviennent à chaque visite, et repoussent sur place près de leur source (lumière, eau, feu) ou dans un coin repeint. Après le violet, il n'y en a plus une seule de grise. |
| **Les perles** | l'argent. Il y en a 231 dans les lieux, chacune **unique et gardée pour toujours**. On ne les voit pas tant que leur couleur manque : il faut revenir. Chaque lieu a sa série ; complète, elle donne un éclat, même si on a dépensé les perles. Mimosa ne prend que ça, et c'est elle qui l'explique. |

Les perles sont réparties par `outils/perles.py` (séries et couleurs par lieu). Les générateurs l'appellent : après avoir refait un lieu, les numéros ne changent que si l'on change l'ordre des perles.

En plus de ces 231, qui sont numérotées : 36 perles prises dans les grosses gouttes sèches, 15 dans les grosses huîtres (3 chacune, au grand souffle), 2 par lieu dont tous les coins oubliés sont coloriés (30), et 3 par lieu entièrement recolorié. Les histoires et le portrait en donnent encore. Elles vont droit dans la bourse.

On peut en dépenser environ 225 : 71 chez Mimosa, 154 dans les six chantiers.

## Peindre
**On ne peint qu'avec une couleur connue.** Avant le jaune, le pinceau ne peint pas.

| Couleur | Comment on l'apprend | Ce qu'elle fait |
|---|---|---|
| **Jaune** | primaire : la Lanterne du clocher | lumière : un trait que les taches violettes ne passent pas, un cercle qui se remplit, une lueur dans le noir (voir `docs/couleurs_combat.md`) |
| **Bleu** | primaire : la Vallée du Miroir ; Marine, sous le lac de papier, le garde | glisse : on court presque moitié plus vite ; un ennemi, ou un palet, suit tout le trait et part en l'air au bout |
| **Rouge** | primaire : la Mine. Trois soufflets à réparer, le duel avec Fusain, puis la forge | chaleur : brûle le papier, allume les braséros ; dans l'air chaud, Plume porte Ocre. Frais, il brûle ceux qui marchent dessus, **Ocre aussi** (un quart de pastille) : les ennemis reculent d'un bond |
| **Vert** | jaune + bleu : dans les Collines. Trois terriers où le Roi des taches a caché ce qu'il aime, puis le Roi lui-même : du bleu sur du jaune, sous lui | pousse : un tapis de feuilles qui fait rebondir, Ocre comme les ennemis (saut gardé appuyé : plus de neuf mètres) ; un lierre sur une treille ; les bourgeons s'ouvrent |
| **Orange** | rouge + jaune : à la Fête. Trois lampions, trois stands, trois quartiers de roue à regagner ; puis la roue, qu'on peint et qu'on garde lancée pendant que des taches s'y accrochent | une étincelle lancée, au sol ou en l'air : elle allume de loin, et renverse un ennemi |
| **Violet** | bleu + rouge : aux Coulisses. Trois projecteurs, la poursuite de Fusain, puis deux voiles qu'on fait glisser l'un sur l'autre | ombre : **Maj, et on devient une ombre tout de suite** (on peut sauter depuis l'ombre et y retomber en gardant Maj) ; elle boit du violet et en laisse derrière elle, et sans peinture il n'y a plus d'ombre, sauf sur du violet déjà posé et tout près d'un rideau ; on marche sur celles des autres, on lit les mots cachés. **Peint au pied d'une chose, il la couche dans son ombre** : on passe à travers, on marche dessus ; du jaune la relève. Un ennemi en ombre mord toujours, et on ne peut plus le toucher |
| **La couleur juste** | un peu des trois pots : **les trois primaires l'une sur l'autre, par terre** (ou une primaire et le mélange des deux autres : du violet sur du jaune...). On la découvre comme ça, puis elle reste au milieu de la palette | elle rend à chaque chose sa vraie couleur (au milieu de la palette) |

Bouton pinceau tenu (RT, clic droit ou K) : une traînée derrière Ocre (0,6 par mètre). Devant une maison : elle prend la couleur, pour toujours (6). Le croisillon, C ou Tab
change de couleur. Ce qu'on peint reste dans le décor. **Une couleur posée sur une autre se mélange**, si l'on connaît la recette : du bleu sur du jaune fait du vert. **Les trois ensemble rendent au sol sa vraie couleur**, dans un petit tourbillon. L'orange lancé contre un mur ou par terre laisse une flaque orange.

## Les coins oubliés
Après le violet, il reste dans quinze lieux de un à quatre coins qui sont **restés au crayon** (36 en tout). On les colorie avec la couleur juste : la bonne teinte vient toute seule, il n'y a rien à
deviner. Aux trois quarts, le reste suit, des fleurs poussent, et on lit ce que Garance avait écrit là. Le carnet les compte (page Perles). Un lieu sans coin oublié donne 2 perles ; les 36 du monde
rendent le pinceau de Garance. Places et phrases : `scripts/oublis.gd`.

## Recolorier un lieu
La sixième couleur arrive au chapitre 4 sur 6. Pour qu'il reste toujours quelque chose à rendre au monde, **un nouveau lieu arrive délavé**, et de plus en plus : ses couleurs sont là, mais éteintes
(`Jeu.pale`, `Jeu.part_couleurs`).
- **Ce qui le recolore** : ses éclats (chacun son coin), et ses coins oubliés. Le carnet et la carte donnent un pourcentage par lieu.
- **À 100 %** : un arc-en-ciel y reste pour toujours, et 3 perles. Au cinquième lieu fini, la blouse arc-en-ciel.
- **Ce n'est jamais obligatoire** : aucune porte ne demande un lieu fini. Et on ne passe pas le pinceau partout : c'est en jouant qu'on repeint.
- Pas à Sépia ni dans le dernier tableau, où le blanc et l'esquisse racontent autre chose.

## Le grand portrait
Devant la Galerie, un tableau de tout le bourg, que Garance a laissé au crayon (`scripts/grand_portrait.gd`). Il se repeint au fil des éclats, et à chaque fois Safran raconte comment elle a peint celui-ci, celle-là.
**5** Mimosa et le rhume (3 perles) · **12** Les deux bleus (4 perles) · **22** Un seul pot de rouge (l'huile lente) · **34** Les mains d'Olive (6 perles) · **46** Miel ne tient pas en place (5 perles) ·
**60** L'œil de Lilas (l'huile lente) · **75** L'homme au plumeau (10 perles) · **90** Ce qui n'était pas fini (8 perles) · **110** La place du milieu.
C'est ce qui donne un sens aux éclats une fois le dernier tableau de la Galerie ouvert (24).

## Les chantiers du bourg
Six panneaux, chacun avec le croquis d'un habitant (`scripts/chantiers.gd`). On paie en perles, une fois la couleur connue, et ça se construit pour de bon.

| Chantier | De qui | Couleur | Perles | À quoi ça sert |
|---|---|---|---|---|
| La grande balançoire | Miel | jaune | 12 | prendre de l'élan, sauter au-dessus du lac ; un record à battre |
| La fontaine aux trois robinets | Azur | bleu | 18 | elle remplit les pots |
| Le banc d'Olive | Olive | vert | 22 | s'asseoir, et choisir le jour, le soir ou la nuit |
| Le petit manège | Carmin et Vermeil | rouge | 28 | attraper le pompon |
| La maison de l'apprenti | Safran | orange | 40 | la maison d'Ocre : pinceaux, chapeaux, croquis au mur, un lit, un visiteur |
| Le kiosque à musique | Prune | violet | 34 | choisir l'air du bourg |

## Trois difficultés
On la choisit en commençant, et on en change quand on veut (Réglages). Elle est propre à chaque partie.

| | La vie | Les ennemis | Le temps des épreuves |
|---|---|---|---|
| **Au crayon** | cinq pastilles au début, huit à la fin ; tomber ne fait pas mal, Ocre se soigne tout seul | 18 % plus lents | moitié plus long |
| **À la peinture** | trois pastilles au début, six à la fin | | |
| **À l'encre** | deux pastilles au début, cinq à la fin ; à partir des Coulisses, les gros chocs comptent double | 16 % plus vifs | 15 % plus court |

La brioche de Mimosa relève Ocre une fois.

## Le couteau à palette, dans les anciens lieux
Des **grosses gouttes sèches** (16) tiennent deux couleurs mal mélangées, avec quelque chose pris dedans. Sans le couteau, « toc ». Avec, elles se fendent en deux : la moitié rouge brûle, la bleue
redevient de l'eau, la jaune part en lumière (et remplissent leur pot). Dedans : des perles, ou un **souffle** qui reste pour toujours et porte Ocre très haut. À Sépia, le couteau sert à avancer : F (croix vers le haut) change la couche de peinture où l'on marche, dans l'ordre blanc, peinture, esquisse, blanc.

## La lumière
La peinture mélangée s'assombrit ; la lumière mélangée s'éclaircit. La lanterne (`scripts/lumiere.gd`) porte **un seul verre à la fois** : F, ou croix vers le haut (en l'air : E ou Y), comme à Sépia.
- **Une chose colorée ne tient que dans la lumière de sa couleur.** Un vitrail rouge est solide sous le verre rouge ; sous le vert, il n'en reste que le plomb, et on passe au travers. Cela vaut pour les pierres comme pour les murs.
- **Les couleurs mêlées** (jaune, rose, turquoise, blanc) demandent deux ou trois lumières à la fois : on donne un coup de pinceau à une lampe pour qu'elle garde le verre du moment, puis on ajoute le sien.
- Trois **phares** (Fête, Collines, Vallée) reçoivent chacun leur verre et envoient un rayon vers le Jardin.

## Les pinceaux
Chacun a son modèle, son trait au sol et parfois une zone plus large (`scripts/pinceaux.gd`). On en change au carnet, page Affaires.

| Pinceau | Où | En plus du trait |
|---|---|---|
| L'apprenti | au début | |
| La brosse plate, la grosse craie | chez Mimosa | la brosse : zone plus large de 22 % |
| Le crayon de couleur | avalé par un taille-crayon du Grand Pays | |
| La plume | sous le bord d'une page du Livre animé | |
| L'éventail | sur les nuages, derrière l'ours du Rêve | plus large de 40 % |
| Le pinceau de Garance | quand il n'y a plus un seul coin oublié | plus large de 55 % |
| **Le stylo en relief** | à la toute fin | en l'air, pinceau tenu : une planche se dessine sous les pieds, et le pont s'allonge en courant ; en sautant, c'est un escalier. Elles fondent en 12 secondes (2,4 de peinture chacune) |

## L'eau
Sans le bleu, l'eau est du papier : on marche dessus. Avec le bleu, on nage et on plonge.

## Les gestes, les outils
- **Ocre n'a qu'un saut**, du début à la fin, plus le grand saut accroupi, le saut mural et l'attaque au sol. En l'air, une **plume perdue** (une plume de papier qui flotte, et qui repousse) donne un saut de plus, une seule fois : on n'en trouve que là où il en faut une.
- **Le coup de pinceau** n'est pas là au début : avant lui, on se défend en peignant. Fusain l'apprend à Ocre après le bleu. Il étourdit les ennemis et peint les objets : les maisons du bourg, les lampes hautes.
- Des **gestes** arrivent avec les couleurs : le saut en longueur (jaune), la nage (bleu), rebondir et grimper (vert), planer (rouge), l'étincelle (orange), les ombres (violet).
- Des **outils** sont donnés par quelqu'un : la **loupe** (Safran), la **carte** (Sienne, au Grand Pays), l'**avion de papier** (caché), le **couteau à palette** (la petite, à la fin du Rêve), le **grand souffle** (Outremer, au Puits), le **compas** (Carmin et Vermeil, après leur fête), les **grandes ailes** (Rémige, dans la Nuit étoilée), le **flacon** de fixatif (Fusain, au bourg, après Sépia), l'**eau claire** (à l'Atelier, après la fin). À venir : l'éponge, le pochoir.
- **Le flacon de fixatif** : accroupi sur de la peinture fraîche, *coup*. Tout ce qui est peint à moins de 3 m reste frais **pour toujours** (gardé avec la partie). Une gomme n'y peut rien ; une autre couleur par-dessus, ou l'eau, l'enlèvent. Trois souffles, un banc le remplit.
- **L'eau claire** : la dernière couleur de la palette. Elle enlève ce qu'Ocre a peint, même fixé, relève ce qui était couché dans son ombre, et ne coûte rien. Attaque au sol : un avertissement ; une deuxième dans les six secondes : une vague lave tout le lieu.
- **Le compas** : en l'air, *coup* près d'un anneau de cuivre qui brille. Le stick donne de l'élan, *saut* pour s'élancer, *s'accroupir* pour se laisser tomber, *coup* encore pour passer droit à l'anneau suivant.

## Les maisons, les bancs
- **Toute porte qu'on voit répond.** Au bourg, dix-sept maisons, le théâtre et le moulin ont un intérieur (`outils/maisons.py`, `outils/chez.py`) ; ailleurs, la tour du vent, la ferme, l'observatoire et les trois
  phares. Certaines attendent une couleur ou une promesse tenue ; celle de la **maison timide** ne s'ouvre que si on lui tourne le dos. Les autres (Sépia, le Reflet, la Nuit étoilée) disent pourquoi elles restent fermées.
- **Les trois phares n'ont qu'un seul dedans** : une fois deux phares rallumés, on entre par l'un et on sort par l'autre.
- L'**atelier de Garance** est fermé à clé jusqu'à la fin de l'histoire.
- **S'asseoir** : *parler* devant un banc, une chaise, un tabouret, un fauteuil. Bouger ou sauter pour se relever.
- **D'un lieu à l'autre, à pied** : la porte du nord du bourg donne sur un long pont de pierre. Sous la tour du milieu, on change de lieu sans rideau ni arrêt : le pays d'à côté se prépare pendant qu'on marche.
- Dans une pièce, la caméra reste entre les murs. Les buissons et les parterres freinent Ocre, et s'écartent.

## L'île, la mer, l'horizon
Tout est dans `docs/ile.md`.
- **Le bourg est une île** : une plage à l'ouest, au sud et à l'est ; au nord, une muraille avec deux bastions où l'on monte, et la grande porte.
- **La mer n'a pas de bord.** Sans le bleu, c'est du papier : on marche dessus, mais les vagues s'effacent, tout devient blanc, et à 60 m Plume ramène Ocre sur la plage. Avec le bleu, on nage : à 35 m les vagues grossissent,
  à 50 m Ocre se fatigue, à 75 m il coule et se réveille sur la plage. **On n'y perd rien**, ni vie ni peinture.
- **Ce qu'on voit au loin existe** : du bourg, le Grand Pays et ses Collines, la Vallée et la Fête ; du Grand Pays, le bourg. Au crayon tant qu'on n'y est pas allé, puis avec les couleurs trouvées.
- **La Vallée se rejoint aussi à pied**, par un col au sud-est du Grand Pays. Une barre ferme le portail du côté de la Vallée : on la soulève en venant du pays, une fois pour toutes.

## Fusain, le rival
- **La course** (bourg, porte du nord ouverte) : suivre ses planches avant qu'elles s'effacent.
- **Le duel** (Mine, juste avant le rouge : il garde la forge) : 91 pavés, 40 secondes, deux manches gagnantes. Peindre un pavé le prend ; en faire le tour remplit l'intérieur ; un coup de pinceau l'étourdit et éclabousse.
  Il ralentit un peu à chaque duel perdu. On y gagne son bâton (un pinceau).
- **La poursuite** (Coulisses, juste avant le violet) : Fusain prête un contour, un trait de charbon autour d'Ocre, et on peut se coucher dans son ombre le temps de le suivre. Trois tronçons. Un projecteur efface l'ombre (la sienne aussi : il attend) ; un rideau se passe par-dessous ;
  sur sa trace de charbon, on glisse plus vite. Trop loin, on reprend au tronçon. Au bout, un éclat.

## Une couleur se mérite
Chacune a ses étapes, son gardien et son grand moment (`lot4.md`, 4.3 ; code : `objets_gardiens.gd`, `stands.gd`, `duel.gd`, `poursuite.gd`, `objets_marine.gd`).

**Les stands de la Fête** (`stands.gd`), un lampion allumé ouvre le sien :
- **Le tape-taches** : huit taches en carton, chacune avec la couleur qu'elle craint.
- **Le marteau** : retomber assis sur le plateau, de plus de six mètres. Du vert à côté, et le saut gardé appuyé.
- **Les palets** : un seul coup. Le palet suit un trait bleu, et file encore quatre mètres après le bout.

**La roue** : huit secondes à pleine vitesse. Trois à cinq taches s'y accrochent pour la freiner ; on se tourne vers elles et on les décroche, ou on leur barre la route avec du rouge.

## Les ennemis
Un ennemi se comprend sans explication, et il est mignon avant d'être méchant. **Chaque sorte a son histoire, et un des siens qu'on peut aider** : `recits.md`.
- La **tache** (un brouillon vexé) a six encres, une par lieu (`couleurs_combat.md`). Un coup de pinceau ou un saut dessus l'étourdit ; **sa couleur contraire, fraîche, la guérit** : elle tremble, puis éclate en lumière. Grise, elle attend qu'on ait cette couleur. Deux taches de couleurs contraires se battent l'une l'autre.
- La **gomme** marche sur le sol (rien ne tombe plus du ciel) et efface la peinture sous ses pieds. Quand elle voit Ocre, elle prend son
  élan, un rond rose montre où elle va tomber, et elle fait un plat. Debout, elle est en caoutchouc : on rebondit dessus. À plat ventre et
  sonnée (des étoiles), n'importe quel coup la bat. L'attaque au sol marche toujours.
- La **punaise** (Vallée, Grand Pays, Collines, Fête, Bibliothèque géante) a la pointe en l'air : on ne lui saute pas dessus. Un coup de pinceau la retourne, et elle fait la
  toupie cinq secondes : on rebondit dessus, très haut si on garde le saut. Un deuxième coup l'éclate. Elle ne quitte pas son coin.
- Le **taille-crayon** (Grand Pays, forêt des crayons) charge tout droit, lame en avant. On s'écarte : il se coince, et là, on le bat.
- Le **buvard** (Sépia, et les deux premiers étages du dernier tableau) ne prend pas de vie : il **boit** dans le pot le plus plein, gonfle, change de couleur et se sauve. On l'éclate, et
  tout revient dans les pots, avec un peu plus. De la peinture par terre l'attire encore mieux : c'est un bon leurre.
- Le **pot de colle** (Fête) ne fait pas mal : il adore Ocre et se colle à ses jambes. On court lentement, on ne saute presque plus. On l'amène à quelqu'un d'autre.
- Le **Faufil** (Coulisses) : une ombre énorme qu'on ne peut pas toucher. Dans un rond de jaune ou sous un projecteur, c'est une toute petite bête timide.
- L'**agrafeuse** (Livre animé) tire cinq agrafes, puis elle est vide. Une agrafe plantée dans un mur est un barreau d'échelle.
- Le **rouleau adhésif** (Sépia) laisse derrière lui un ruban qui colle. On le fait tourner autour d'une lanterne jusqu'au bout.
- Le **caméléon de carton** (Rêve) prend la couleur du sol. On peint sous lui, puis on lui donne la couleur contraire.

**Les grands combats** : deux dans le jeu, chacun une affaire de couleurs, et aucun ne se gagne en tapant plus fort.
- Le **Roi des taches** (Collines) : rouge, et rien ne l'arrête que le vert, qu'on n'a pas encore. Du bleu sur du jaune, sous lui, et le premier vert du jeu l'envoie en l'air.
- Le **Grand Buvard** (Sépia, place haute) : sa bulle montre ce qu'il veut boire. On le peint par terre, il roule dessus, il hoquette : on le touche. Une primaire, puis deux (peintes séparées ou déjà mélangées, c'est pareil
  dans son ventre), puis les trois : il devient **brun**, et seul le **couteau** le sépare. Une mauvaise couleur : beurk, il recrache en rond, et on saute par-dessus. Ce qu'il a reçu est gardé, même après une chute. Ensuite : un ami, un
  banc à bascule, et des pots plus grands.

## Les éclats et les lieux
- Les éclats **ne se montrent qu'avec le jaune** ; au premier, Plume explique à quoi ils servent.
- Un **éclat** repeint pour de bon un coin du lieu, **et il sert** : une chose s'y remet en marche (un courant d'air, un geyser, des nénuphars... `scripts/reveils.gd`), les
  gouttes y repoussent et les ennemis n'y reviennent plus. Un **pigment** rend une couleur au monde entier.
- Du bourg au Grand Pays, puis à la Mine et à la Vallée, **on va à pied** ; les Collines sont l'ouest du Grand Pays, sans chargement. Un lieu trouvé à pied dévoile son tableau dans la Galerie : c'est un raccourci. On peut
  aussi user le voile avec des éclats (8 pour le vert, 14 pour le rouge). **Le vert et le rouge se font dans l'ordre qu'on veut** : aucun des deux lieux ne demande l'autre couleur.
- Des **petits tableaux cachés** : une compétence pour y entrer, une compétence en récompense.
  - *Les Îles du Ciel* (derrière le dernier îlot du Jardin) → l'avion de papier.
  - *La Cuisine géante* (la cave de Mimosa, par la trappe ; loupe) → un point de vie. Plaques qui chauffent, grille-pain, vapeur, plateau pendu.
  - *La Bibliothèque géante* (chez Safran, derrière le livre qui brille ; loupe) → la carte des secrets : toutes les cartes montrent ce qui reste. On frappe un dos doré, et des livres
    sortent des rayons pour quelques secondes ; un livre rangé à l'envers cache un éclat ; une fois en haut, l'escalier du bas reste sorti.
  - *Le Reflet* (au fond du lac de la Vallée, sous la pointe du clocher à l'envers ; nager, loupe) → le **ricochet** : en saut en longueur, Ocre rebondit jusqu'à trois fois sur les lacs. Le même lac,
    le matin d'un côté de la toile, le soir de l'autre : en marchant, l'eau porte ; si on saute et qu'on y retombe, on passe de l'autre côté, et on ressort aussi haut qu'on est tombé (`docs/reflet.md`).
  - *Le Puits* (au fond du vieux puits du bourg ; nager, puis Miel et un ballon de Vermeil) → le **grand souffle** : sous l'eau, Ocre file comme une torpille, remonte les courants et ouvre les grosses
    huîtres de cinq autres lacs. On souffle dans une conque, et toute l'eau du puits monte ou descend jusqu'à elle (`docs/puits.md`).
- Au bourg, repeindre les sept maisons de la place donne un éclat.
- Un lieu n'est pas obligé de suivre un modèle (nombre d'éclats, gouttes rouges...) : il a les défis qui vont avec son idée.
- Les niveaux du mod sont des **idées**, pas des plans à recopier.

## Le dessin
- Les personnages sont **mignons et enfantins** : grosse tête, grands yeux, mains en moufles, corps court (`outils/personnages.py`).
- Toutes les couleurs sont des **couleurs d'écran** : jamais de conversion (`srgb_to_linear`, `pow(…, 2.2)`) dans les shaders ni les scripts.
- Tout est **sculpté, rond et lisse** (`outils/bati.py`) : plus rien en blocs. Les maisons sont à la taille d'Ocre (1,50 m) : une porte fait 2,15 m, un étage 3 m.
- Un lieu a une forme qu'on reconnaît vu du ciel. Le bourg est une palette ; le lac est le trou du pouce.
- Les couleurs dominantes d'un lieu sont celles déjà retrouvées à ce moment du jeu : une couleur qui manque reste grise.

## L'atelier du développeur
Il n'est plus dans les menus. Il s'ouvre avec le code secret (haut, haut, bas, bas, gauche, droite, gauche, droite, à l'écran titre ou en pause), ou quand tout est retrouvé : éclats, perles, coins oubliés (Plume donne la clé, `histoire.atelier_offert`). Tant que `Jeu.ESSAI` est vrai, F2 à F6 marchent toujours : à mettre à faux le jour où le jeu sort.
