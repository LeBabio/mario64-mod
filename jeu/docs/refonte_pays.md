# Refaire le Grand Pays, les Collines, la Mine, le terrain de la Vallée et la mer

Demande du joueur (25 décembre, après avoir joué). **Proposition validée le même jour : « C'est validé. Tu peux faire ça. » Il est partant pour la carte qu'on peint et le wagonnet.**
Pour le Grand Pays (avec les Collines) : « Tu gardes les idées et tu repars de zéro, ça sera plus simple. » Un plan écrit par lieu, envoyé avant de bâtir. « Si tu as d'autres idées incroyables, n'hésite pas. »

## Ce qu'il a dit
- « Je trouve le jeu très bien. » Trois zones légères, à revoir en profondeur, presque à régénérer : **le Grand Pays, les Collines, la Mine**. Trop simples, pas de mécanique drôle et unique, pas mal de bugs.
- **Grand Pays et Collines devraient être fusionnés** au même endroit.
- **L'entrée de la Vallée** est très laide (sa capture : le tableau de sortie perché en haut de la falaise) ; celles du Grand Pays et des Collines aussi. Les transitions sont laides.
- **La Vallée** : garder toutes les mécaniques (« c'est vraiment super »), refaire le terrain.
- **L'île** : on peut contourner la muraille, il ne faut vraiment pas. Le paysage au loin est moche, « ça fait cheap » : le mettre bien plus loin, quitte à une mini-téléportation. Le passage du pont n'est pas si fluide.
- « Le laboratoire vu de l'extérieur » est moche : c'est **l'observatoire de la Vallée** (il l'a confirmé). Tout ce qui vient des premières versions est à revoir.

## Ce que j'ai constaté
- Vallée et Collines : le même décor, un pré rond dans une cuvette de falaise (texture étirée, chemin qui bute dessus).
- Vallée : `sortie` posée à z = 84, sur la pente de la falaise : y = 18 pour une arrivée à y = 5. Un vrai bug (la falaise a été relevée après).
- Grand Pays : une grande pelouse avec des objets posés ; six points de vue, mais rien entre eux.

## Ce que j'ai proposé
1. **Un seul pays** (Collines = l'ouest du Grand Pays, sans chargement ni cuvette ; le Roi, le labyrinthe et le grand chêne restent ; le tableau de la Galerie devient un raccourci).
   **La carte qu'on peint** : à chaque point de vue, une petite maquette du coin ; ce qu'on y peint arrive au vrai pays. Bleu : la rivière coule. Vert : la colline gonfle. Jaune : le blé pousse. Rouge : la terre souffle de l'air chaud.
2. **La Mine : le wagonnet** qu'on conduit ; sa couleur change ce qu'il fait (jaune éclaire, bleu file, vert saute, rouge brûle), et choisit la voie aux aiguillages.
3. **La Vallée** : on arrive en haut, sous une arche, le lac en contrebas.
4. **La mer** : des récifs prolongent la muraille, le courant ramène ; paysage beaucoup plus loin, en silhouettes peintes dans la brume ; on passe **dans** la tour du pont, porte fermée, et on ressort de l'autre côté.

Ordre : finir le lot 5, puis la mer et la Vallée, puis le pays, puis la Mine.

## Où on en est
- **6c, le nouveau Grand Pays (Collines comprises) : fait** (25 décembre) : plan et chiffres dans `nouveau_pays.md` ; terrain `relief_pays.py`, objets `grandpays.py`, carte qu'on peint `scripts/parcelles.gd`, croquis `croquis_carte.py`, régions `scripts/regions.gd`, boule et corbeille `scripts/corbeille.gd`.
- **6b, la Vallée : fait** (25 décembre).
- **6d, la Mine autour du wagonnet : commencée** ; plan `nouvelle_mine.md` (envoyé au joueur le 25 décembre), réseau et reste à faire `mine_reseau.md`, conduite `scripts/wagonnet.gd`.
- **6a, la mer et le passage : fait** (25 décembre) : récifs, vague qui ramène, côte peinte, Tour du Pli (`docs/ile.md`).
