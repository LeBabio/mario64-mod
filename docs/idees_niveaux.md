# Idées de niveaux (réserve)

Concepts proposés pour le niveau secret de la mairie (décembre 2026). Le joueur les a tous aimés et veut
les **garder pour les prochains niveaux** : on peut les placer n'importe où dans le mod (un tableau, une
porte, une salle secrète...).

**Préférés du joueur** : les Deux Époques (fait, devenu les Trois Époques : `docs/trois_epoques_conception.md`), le Reflet,
le Rêve, les Coulisses, le Livre animé. Gardés en réserve aussi : le Château en maquette, la Télé.

L'esprit commun, c'est celui de la Galerie sans fin (« le tableau dans le tableau », le niveau préféré
du joueur) : une idée qui joue avec le jeu lui-même, avec deux mondes ou deux lectures d'un même lieu.

## 1. Le Rêve de Mario

**Le principe.** Dans le jeu d'origine, Mario s'endort tout seul quand on ne touche plus la manette. Ici, s'endormir sert de passage. À certains endroits (un lit, un hamac, un banc), on attend sans bouger, Mario s'endort, et on bascule dans le monde du rêve, au même endroit mais transformé.

**Comment on joue.**
- Dans le rêve : moutons-nuages sur lesquels on rebondit, escaliers qui flottent, gravité plus légère, objets géants.
- Se faire toucher ou tomber dans le rêve réveille Mario, là où il s'est endormi.
- Ce qu'on fait dans le rêve change parfois le monde réel : une porte ouverte en rêve est ouverte au réveil.

**Exemples d'étoiles.**
- Celle qu'on ne voit que les yeux fermés.
- Le cauchemar : un Bowser en peluche.
- Le rêve dans le rêve : s'endormir dans le rêve.

**Le moteur.** Faisable. On repère quand Mario s'endort, et on passe d'une zone à l'autre en gardant les pièces.

## 2. Les Coulisses du jeu

**Le principe.** Le niveau, c'est l'envers du décor : un studio de tournage où sont « filmés » les niveaux. De face, on voit un château, une forêt, une montagne. De derrière, ce sont des façades en carton tenues par des échafaudages, avec des projecteurs, des câbles et des cordes de théâtre.

**Comment on joue.**
- On passe derrière les décors pour trouver ce qu'on ne voit pas de face.
- On tire des cordes pour monter ou descendre des décors suspendus, qui deviennent des plateformes.
- Lakitu est le caméraman : quand il filme, les acteurs (les ennemis) jouent leur rôle ; entre deux prises, ils se reposent.

**Exemples d'étoiles.**
- Derrière la grande façade du château.
- Le décor volant : un nuage en carton monté avec des cordes.
- La dernière prise : finir un parcours pendant que la caméra tourne.

**Le moteur.** Très faisable. C'est surtout de la construction de décor, que le générateur sait faire.

## 3. Le Château en maquette

**Le principe.** Dans un grenier, sur une grande table, il y a une maquette de tout le mod : le château, la cour, la route, la Grand-Route, Bourg-Champignon, en miniature. On saute dedans, et Mario devient minuscule à l'intérieur de la maquette.

**Comment on joue.**
- Mario parcourt en petit tous les lieux qu'il connaît.
- Des objets du grenier deviennent géants à côté : une bobine de fil sert de pont, un dé à coudre sert de tour, une souris est un vrai danger.
- Comme dans l'Île Grande-Petite du jeu d'origine, des tuyaux font passer de la taille normale (le grenier) à la taille miniature (la maquette), et l'inverse.

**Exemples d'étoiles.**
- Le sommet de la mini-Tour.
- La mairie miniature, avec un tableau minuscule dedans : un clin d'œil.
- Ce qui est tombé derrière la table.

**Le moteur.** Faisable : deux zones à deux échelles différentes. C'est un bon niveau final, parce qu'il récapitule tout le mod.

## 4. Les Deux Époques

**Le principe.** Un même lieu à deux époques : le présent (des ruines envahies par la végétation) et le passé (le même endroit en construction, ou en pleine gloire). Un sablier géant, sur lequel on fait une attaque au sol, fait basculer d'une époque à l'autre. Mario reste au même endroit.

**Comment on joue.**
- Un pont cassé dans le présent est intact dans le passé.
- Une graine plantée dans le passé devient un grand arbre à escalader dans le présent.
- Un coffre enterré dans le passé se retrouve dans le présent.

**Exemples d'étoiles.**
- L'arbre qu'on a fait pousser.
- La statue achevée.
- Les pièces rouges, réparties entre les deux époques.

**Le moteur.** Faisable : deux zones aux mêmes coordonnées, avec le changement de zone qui garde les pièces. C'est l'idée la plus proche de l'esprit « le tableau dans le tableau ».

## 5. Le Reflet

**Le principe.** Un grand lac parfaitement calme reflète tout le niveau. Plonger dans le reflet fait passer dans le monde inversé, où ce qui était le plafond devient le sol.

**Comment on joue.**
- Les plafonds et le dessous des plateformes deviennent des chemins.
- Une île haute, inaccessible en haut, est au ras de l'eau dans le reflet.
- On ressort en replongeant.

**Exemples d'étoiles.**
- L'étoile du clocher, à la pointe du clocher retourné.
- Une étoile qui n'existe que dans le reflet.

**Le moteur.** Faisable : le générateur peut retourner le niveau. La gravité ne change pas, c'est le décor qui est retourné.

## 6. Le Livre animé

**Le principe.** Un livre géant posé au sol. Chaque double page est une zone, avec des décors en carton qui se dressent (« pop-up ») quand la page s'ouvre.

**Comment on joue.**
- Une attaque au sol sur le coin d'une page tourne la page, et le décor se déplie.
- Des ennemis plats, en papier, tombent d'un souffle.
- Des tirettes font bouger des parties de la page.

**Le moteur.** Faisable, mais l'animation de dépliage demande du travail.

## 7. La Télé

**Le principe.** Dans une pièce, une grande télévision. On saute dedans, et le niveau se joue de côté, en 2D : la caméra est fixe, et Mario ne peut avancer que de gauche à droite et sauter. Le décor est original, ce n'est pas la copie d'un jeu existant.

**Le moteur.** Faisable : on bloque Mario sur un plan et on fixe la caméra. Mais on sort un peu de l'esprit Mario 64.

## Une idée en plus, pour le tableau lui-même

Le 4ᵉ tableau de la mairie pourrait être **voilé ou vide** au départ. Son image se peindrait petit à petit à mesure qu'on trouve les étoiles du mod. Le joueur voit sa progression, et il sait qu'il se passera quelque chose.

## Une idée validée pour le 4ᵉ tableau de la mairie

Le 4ᵉ tableau (le niveau secret, ouvert avec **toutes** les étoiles du mod) est **voilé** au départ.
Son image se peint petit à petit à mesure qu'on trouve les étoiles du mod : le joueur voit sa
progression, et il sait qu'il se passera quelque chose.

## Combinaisons possibles

- une maquette dont les époques changent ;
- des coulisses où l'on s'endort entre deux prises.
