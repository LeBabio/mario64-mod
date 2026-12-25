# Quatrième lot : chaque couleur agit, chaque gardien se mérite

Tout ce qui est ici découle de `couleurs_combat.md` et de `audit_refonte.md`, validés par le joueur le 24 décembre. On ne crée pas de lieu. On livre en trois fois, pour que le joueur puisse corriger entre deux.

## 4.1 Les couleurs au sol, et les encres
Un seul endroit décide de ce que fait le sol à ce qui marche dessus : `scripts/sol.gd` (`Sol`). Les ennemis et Ocre s'en servent.

| Fraîche | Un ennemi | Ocre |
|---|---|---|
| Jaune | les violettes s'arrêtent devant ; touchées, elles tremblent et explosent | éclaire dans le noir (fait) |
| Bleu | il glisse, **suit le trait**, et part en l'air au bout ; dans une grande flaque, il file tout droit et sort | il court plus vite (fait) ; un saut pris au bout porte plus loin |
| Rouge | il recule d'un bond, en criant ; les rouges ne sentent rien | il se brûle : un petit bond et un quart de pastille. Le trait ne chauffe qu'une seconde après avoir été posé |
| Vert | il rebondit, et continue sur son élan | il rebondit (fait) |
| Orange | l'étincelle le renverse, de loin ; le bruit attire les autres | (elle ne le blesse pas) |
| Violet | il devient un **monstre des ombres** : il mord toujours, on ne peut plus le toucher ; du jaune le ramène | se couche dans son ombre (fait) |

**Les six encres** (`Objets.Tache`) :
- **violette**, **orange** : faites.
- **rouge** (Collines) : elle gratte le sol, puis charge tout droit en laissant des braises quelques secondes. Du vert sur sa route : elle s'envole, et elle explose en l'air. Contre un mur, elle s'assomme.
- **verte** (Mine) : elle avance par bonds et retombe sur nous ; son ombre montre où. Elle passe par-dessus les traits. Du rouge là où elle retombe.
- **bleue** (Fête) : elle patine autour de nous et fonce en travers. Trop rapide pour le trait : l'étincelle, de loin ; ou une flaque d'orange.
- **jaune** (Coulisses) : trop claire, elle éblouit si on la regarde de près, et notre ombre disparaît. Son ombre à elle s'étire derrière : du violet dessus.

**Deux encres contraires qui se touchent** se battent l'une l'autre, dans un grand éclat. D'où l'intérêt d'une glissade bleue qui en envoie une dans l'autre.

**Chacun à sa place** : le tableau de l'audit, § 4. Les anciennes taches reviennent, mêlées aux nouvelles.

## 4.2 Le violet sur n'importe quoi
- On peint l'ombre au pied d'une chose (ou on en fait le tour) : elle se couche par terre, son ombre à la place d'elle. On passe à travers, et avec le violet on marche dessus.
- Du jaune sur l'ombre la relève. Une goutte jaune repousse toujours à côté.
- État gardé dans la partie (`Jeu.partie["ombres"]`), même après avoir quitté.
- Ce qui reste debout : le sol, les falaises, les murs qui ferment un lieu, ce qui porte une porte ou un éclat.

## 4.3 Les gardiens
| Couleur | Les étapes | Le gardien | Le grand moment |
|---|---|---|---|
| Vert | trois terriers du Roi, dans les Collines, où il a caché ce qu'il aime | le Roi des taches, rouge : du bleu sur du jaune sous lui | **le premier vert du jeu** l'envoie en l'air |
| Rouge | les trois soufflets | le duel avec Fusain, avant d'allumer la forge | la forge s'allume, la Mine sort du noir |
| Orange | gagner les trois quarts de la roue dans la Fête | la roue des couleurs, lancée à la main | l'orange, et le feu d'artifice |
| Violet | les trois projecteurs | la poursuite de Fusain | les deux voiles l'un sur l'autre |

La Mine est vraiment sombre tant que la forge est éteinte : la peinture jaune y sert de lampe.

*État : 4.1, 4.2 et 4.3 sont faits.* Dans la Fête : `scripts/stands.gd` (les trois stands, les freineuses), la roue dans `objets_melanges.gd` ; essais `stands roue`.

## 4.4 Les nouveaux ennemis
Le Pot de colle (Fête), le Faufil (Coulisses), le Caméléon de carton (Rêve), l'Agrafeuse (Livre animé), le Rouleau adhésif (Sépia). Description : `couleurs_combat.md`. Chacun a son histoire (`recits.md`).

*État : faits.* `scripts/objets_betes.gd`, `shaders/faufil.gdshader` ; essais `colle faufil agrafeuse ruban cameleon` ; un raccourci chacun dans l'atelier (F2, Histoire).

## 4.5 Les deux dernières idées du joueur
- **Le flacon de Fusain** (fixatif), après Sépia : accroupi sur de la peinture fraîche + coup de pinceau. `Trace.fixer`, `Trace.fixees`, `Heros._flacon`, `Histoire.fusain_ami`.
- **L'eau claire**, après la fin : au bout de la palette. `Heros._lave_ici`, `Heros._grand_seau`, `Trace.laver` (la vague : `lavage` dans `couleurs.gdshaderinc`), `Finale.garance_chez_elle`.
- `Trace.effacer(p, rayon, tout)` : une gomme ou un buvard laisse ce qui est fixé ; une scène, un gardien ou l'eau passent `true`.

*État : fait.* Essais `fixatif eau_claire`.

## Avant de livrer
Aucun ennemi ne ferme le chemin de l'histoire avant qu'on ait sa couleur. On rejoue tout avec un seul bocal, au plus dur. La série complète passe.
