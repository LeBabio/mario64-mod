-- Les trois types de lieux du mod, et ce qu'on attend de chacun (voir aussi CLAUDE.md à la racine
-- du dépôt). Un nouveau lieu se range dans un type ; ses règles sont alors celles du type, sauf les
-- exceptions notées ici. Les autres fichiers lisent ces paramètres au lieu de les recoder.
--
--   hub    : lieux de passage (la nouvelle aile, la Grand-Route, la route du château,
--            Bourg-Champignon). Pas de sortie après une étoile ; une chute ramène au début du lieu.
--   niveau : les vrais niveaux, derrière un tableau (Mine, Collines Sucrées, Fête Foraine, Galerie
--            sans fin). Comme le jeu d'origine : 100 pièces (étoile, qui ne fait pas sortir : on
--            continue à explorer), pièces gardées dans tout le
--            niveau (toutes ses zones), une étoile fait ressortir du tableau avec le menu de
--            sauvegarde, une chute tue (une vie en moins) et fait ressortir du tableau à plat ventre.
--   bonus  : les petits niveaux (tableaux du château, fontaine, Verger, Nuit étoilée, Mer de nuages, la
--            Cuisine et la Bibliothèque géantes où mène le mini-champignon...).
--            Comme un vrai niveau en miniature : une étoile fait sortir, une chute tue. Pas
--            d'étoile des 100 pièces.

TYPES_NIVEAUX = {
    hub = { etoile_sort = false, chute = "debut", cent_pieces = false, pieces_gardees = true },
    niveau = { etoile_sort = true, chute = "mort", cent_pieces = true, pieces_gardees = true },
    bonus = { etoile_sort = true, chute = "mort", cent_pieces = false, pieces_gardees = true },
}

-- [niveau] = type, ou [niveau] = { [zone] = type, defaut = type }. (Construit à la première
-- lecture : les numéros des niveaux sont donnés par plusieurs fichiers.)
local classement = nil
-- Exceptions aux règles du type : [niveau] = { paramètre = valeur }
local exceptions = nil

local function construire()
    classement = {
        [LEVEL_ANNEXES] = "hub",
        [LEVEL_GALERIE] = { [2] = "bonus", [3] = "bonus", defaut = "hub" },  -- cuisine et bibliothèque géantes
        [LEVEL_SALLE_SECRETE] = "hub",
        [LEVEL_ROUTE] = { [3] = "bonus", defaut = "hub" },      -- zone 3 : le Verger Volant
        [LEVEL_VILLAGE] = "hub",
        [LEVEL_VALLEE] = "hub",
        [LEVEL_MINE] = "niveau",
        [LEVEL_BONBONS] = "niveau",
        [LEVEL_FETE] = "niveau",
        [LEVEL_LABYRINTHE] = "niveau",
        [LEVEL_EPOQUES] = "niveau",
        [LEVEL_COULISSES] = "niveau",
        [LEVEL_ILES] = "bonus",
        [LEVEL_GLACIER] = "bonus",
        [LEVEL_FONTAINE] = "bonus",
        [LEVEL_NUIT] = "bonus",
        [LEVEL_NUAGES] = "bonus",
    }
    exceptions = {
        -- la Mer de nuages : une chute ramène devant le tableau, sans mourir (demandé)
        [LEVEL_NUAGES] = { chute = "sortie" },
    }
end

-- Le type d'un lieu : "hub", "niveau", "bonus" (nil : pas un lieu du mod)
function type_niveau(niv, zone)
    if classement == nil then construire() end
    local t = classement[niv]
    if type(t) == "table" then return t[zone] or t.defaut end
    return t
end

-- Un paramètre du lieu (voir TYPES_NIVEAUX), exceptions comprises
function regle_niveau(niv, zone, nom)
    local t = type_niveau(niv, zone)
    if t == nil then return nil end
    local e = exceptions[niv]
    if e ~= nil and e[nom] ~= nil then return e[nom] end
    return TYPES_NIVEAUX[t][nom]
end

-- Passer d'une zone à une autre. Dans le même niveau, c'est un vrai changement de zone du jeu
-- (les pièces ramassées et le compteur de pièces sont gardés, comme dans le jeu d'origine) ;
-- warp_to_warpnode, lui, recharge tout le niveau (pièces remises à zéro). Vers un autre niveau
-- du mod, il faut warp_to_warpnode (un warp normal ne sait pas charger un niveau de mod).
function changer_zone(niv, zone, noeud)
    if gNetworkPlayers[0].currLevelNum == niv and gNetworkPlayers[0].currAreaIndex ~= zone then
        initiate_warp(niv, zone, noeud, 0)
    else
        warp_to_warpnode(niv, zone, 0, noeud)
    end
end
