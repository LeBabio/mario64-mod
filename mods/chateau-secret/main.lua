-- name: Chateau Secret
-- description: Agrandit le château d'origine : une salle secrète, une nouvelle aile (Grande Galerie, cuisine, bibliothèque, labyrinthe, Tour) deux niveaux dans les tableaux de la Grande Galerie (les Îles du ciel, le Glacier) un niveau caché dans la fontaine de la cour, l'Arsenal des Bob-ombs, la route derrière la cour (et la grotte secrète de sa rivière), les Collines Sucrées (un vrai niveau en bonbons dans le troisième tableau : sélecteur d'étoiles, 6 missions et 100 pièces) et la Mine de Cristal (quatrième tableau, 25 étoiles : un grand niveau en deux parties, 7 étoiles en format libre, sans sélecteur). 31 nouvelles étoiles.\n\nCommandes : /secret pos, /secret go, /aile 1-5, /niveau iles|glacier|bonbons|mine|fontaine, /porte galerie|tour|arsenal|route|salon|essai3, /etage haut|bas|sous-sol|rdc|1|2

---------------------------------------------------------------------------
-- Objets posés par le mod : le jeu les crée en copiant l'orientation de Mario
-- (spawn_object(gMarioStates[0].marioObj, ...)). Le moulin, le pont, la cage de la mine… tournaient
-- donc selon le sens où Mario regardait en arrivant. On les pose toujours à angle nul (la fonction de
-- réglage de l'appelant peut ensuite donner son propre angle).
---------------------------------------------------------------------------
local function a_angle_nul(reglage)
    return function(o)
        o.oFaceAngleYaw, o.oFaceAnglePitch, o.oFaceAngleRoll = 0, 0, 0
        o.oMoveAngleYaw, o.oMoveAnglePitch, o.oMoveAngleRoll = 0, 0, 0
        if reglage ~= nil then reglage(o) end
    end
end
local spawn_non_sync_object_jeu, spawn_sync_object_jeu = spawn_non_sync_object, spawn_sync_object
function spawn_non_sync_object(comportement, modele, x, y, z, reglage)
    return spawn_non_sync_object_jeu(comportement, modele, x, y, z, a_angle_nul(reglage))
end
function spawn_sync_object(comportement, modele, x, y, z, reglage)
    return spawn_sync_object_jeu(comportement, modele, x, y, z, a_angle_nul(reglage))
end

---------------------------------------------------------------------------
-- Réglages
---------------------------------------------------------------------------

-- Endroit secret dans le hall du château (zone 1 du niveau LEVEL_CASTLE).
local SECRET_X      = -1024    -- sur l'emblème au sol, au centre du hall
local SECRET_Z      = 717
local SECRET_RAYON  = 250
local NB_FRAPPES    = 3
local DELAI_FRAPPES = 150   -- frames (30 par seconde)

-- L'étoile du cachot secret (cachot.lua) : bit 5 des étoiles secrètes du château. (Le bit 6 servait
-- à l'ancienne salle secrète, ses 8 pièces rouges : effacé une fois, voir migrer_cachot.)
local ETOILE_CACHOT = 5
local ANCIENNE_ETOILE_ROUGES = 6

-- Portes verrouillées à l'intérieur de la galerie : [zone][noeud] = étoiles nécessaires.
-- (plus aucune : seules trois portes demandent des étoiles, la Grande Galerie (1), la cour vers la
-- route du château (15) et la mairie de Bourg-Champignon (30, village.lua))
local PORTES_GALERIE = {}

-- Salles de la galerie : nom affiché et étoile (bit du cours « Aquarium secret »).
local SALLES = {
    [1] = { nom = "Grande Galerie" },
    [2] = { nom = "La Cuisine, vue par une souris",  etoile = 1 },     -- (géante : le mini-champignon)
    [3] = { nom = "La Bibliothèque, vue par une souris", etoile = 2 },
    [4] = { nom = "Labyrinthe aux secrets", etoile = 3 },
    [5] = { nom = "La Tour",                etoile = 4 },
    [6] = { nom = "La Cuisine du château",  etoile = 1 },              -- (taille normale)
    [7] = { nom = "La Bibliothèque",        etoile = 2 },
}

-- Nouveaux niveaux, dans les tableaux de la Grande Galerie (zone 1). On saute dans le tableau.
-- mur : x du mur ; centre : z du milieu du tableau ; bas/haut : hauteur de l'image ; etoiles : étoiles
-- nécessaires ; bits : étoiles du niveau dans son cours (le jeu d'origine n'y utilise que le bit 0).
local TABLEAUX = {
    -- retour : le noeud de la Grande Galerie devant le tableau (sortie par le menu Start, chute...)
    { nom = "Les Îles du ciel", cle = "iles",    mur = -900, sens = 1,  centre = -750, bas = 220, haut = 580, etoiles = 0,
      premier = 2, nb = 2, retour = 0x31 },          -- (le n°1, l'ancienne étoile du sommet, est libre)
    { nom = "Le Glacier",       cle = "glacier", mur = 900,  sens = -1, centre = -750, bas = 220, haut = 580, etoiles = 0,
      premier = 2, nb = 2, retour = 0x33 },          -- (le n°1, l'ancienne aiguille de glace, est libre)
    { nom = "Les Collines Sucrées", cle = "bonbons", mur = -900, sens = 1, centre = -2500, bas = 220, haut = 580, etoiles = 0,
      premier = 0, nb = 7, retour = 0x35 },
    { nom = "La Mine de Cristal", cle = "mine", mur = 900, sens = -1, centre = -2500, bas = 220, haut = 580, etoiles = 0,
      premier = 1, nb = 6, retour = 0x37 },
}
local DEMI_LARGEUR_TABLEAU = 180

---------------------------------------------------------------------------
-- Déclaration des niveaux (dossiers dans levels/)
---------------------------------------------------------------------------

LEVEL_SALLE_SECRETE = level_register("level_salle_secrete_entry", COURSE_NONE,
    "SALLE SECRETE", "secret", 20000, 0x28, 0x28, 0x28)

-- La galerie utilise le numéro de cours de l'Aquarium secret : le jeu d'origine
-- n'y utilise que l'étoile n°0, les n°1 à 4 sont donc libres et comptent dans le total.
LEVEL_GALERIE = level_register("level_galerie_entry", COURSE_SA,
    "GRANDE GALERIE", "galerie", 20000, 0x28, 0x28, 0x28)

-- Les niveaux des tableaux empruntent les cours des casquettes Vanish et Metal : le jeu
-- d'origine n'y utilise que l'étoile n°0, les n°1 à 3 sont libres et comptent dans le total.
LEVEL_ILES = level_register("level_iles_entry", COURSE_VCUTM,
    "LES ILES DU CIEL", "iles", 28000, 0x08, 0x08, 0x08)
LEVEL_GLACIER = level_register("level_glacier_entry", COURSE_COTMC,
    "LE GLACIER", "glacier", 28000, 0x08, 0x08, 0x08)

TABLEAUX[1].niveau, TABLEAUX[1].cours = LEVEL_ILES, COURSE_VCUTM
TABLEAUX[2].niveau, TABLEAUX[2].cours = LEVEL_GLACIER, COURSE_COTMC

local function est_tableau(niv)
    for _, tb in ipairs(TABLEAUX) do
        if tb.niveau == niv then return tb end
    end
    return nil
end

-- La fontaine de la cour emprunte le cours « Wing Mario over the Rainbow » (étoiles n°1 à 3).
LEVEL_FONTAINE = level_register("level_fontaine_entry", COURSE_WMOTR,
    "LA FONTAINE AUX ETOILES", "fontaine", 28000, 0x08, 0x08, 0x08)
COURS_FONTAINE = COURSE_WMOTR

-- Les annexes du château : l'Arsenal des Bob-ombs (zone 1), deux salles d'essai vides (zones 2 et 3)
-- et la route à l'extérieur du château (zone 4). Même cours que l'aile : l'Arsenal prend l'étoile n°5.
LEVEL_ANNEXES = level_register("level_annexes_entry", COURSE_SA,
    "LES ANNEXES DU CHATEAU", "annexes", 28000, 0x28, 0x28, 0x28)
local ETOILE_ARSENAL = 5
local ETOILE_GROTTE = 6     -- la grotte secrète de la rivière (zone 5 des annexes, par la buse ouest)

-- Les Collines Sucrées (troisième tableau de la galerie) : un vrai niveau, avec le sélecteur
-- d'étoiles du jeu. Elles prennent le cours n°25 (« The End », la scène du gâteau de fin) : son
-- emplacement de sauvegarde existe mais aucune étoile du jeu ne l'utilise, donc 7 étoiles libres
-- (6 missions, étoiles 0 à 5, et 100 pièces, étoile 6), comme les 15 niveaux du jeu.
-- (Déclaré en dernier : les numéros de niveaux suivent l'ordre des level_register.)
COURS_BONBONS = COURSE_CAKE_END
LEVEL_BONBONS = level_register("level_bonbons_entry", COURS_BONBONS,
    "LES COLLINES SUCREES", "bonbons", 28000, 0x28, 0x28, 0x28)
TABLEAUX[3].niveau, TABLEAUX[3].cours = LEVEL_BONBONS, COURS_BONBONS

-- Les missions, dans le sélecteur d'étoiles (police du jeu : sans accents).
local MISSIONS_BONBONS = { "La cerise sur le gateau", "Le Gros Bully du caramel", "L'epave du lac de chocolat",
                           "La sucette dans les nuages", "Les 8 pieces rouges", "Le toboggan de la maison" }
smlua_text_utils_course_name_replace(COURS_BONBONS, "LES COLLINES SUCREES")
for i, nom in ipairs(MISSIONS_BONBONS) do
    smlua_text_utils_act_name_replace(COURS_BONBONS, i, nom)
end
smlua_text_utils_act_name_replace(COURS_BONBONS, 7, "100 pieces")

-- La Mine de Cristal (quatrième tableau, mur est de la galerie). Plus aucun cours n'est entièrement
-- libre : les 6 missions prennent les étoiles n°1 à 6 du cours « Bowser dans la lave » (BITFS, dont le
-- jeu n'utilise que l'étoile n°0), et l'étoile des 100 pièces l'étoile n°1 de « Bowser dans les
-- ténèbres » (BITDW). La mine est en « format libre » : pas de sélecteur de missions, toutes ses
-- étoiles sont là en même temps (celles déjà prises sont transparentes). Voir docs/mine_conception.md.
COURS_MINE = COURSE_BITFS
COURS_MINE_100 = COURSE_BITDW
ETOILE_MINE_100 = 1
LEVEL_MINE = level_register("level_mine_entry", COURS_MINE,
    "LA MINE DE CRISTAL", "mine", 28000, 0x28, 0x28, 0x28)
TABLEAUX[4].niveau, TABLEAUX[4].cours = LEVEL_MINE, COURS_MINE
MISSIONS_MINE = { "Le sommet du chevalement", "Le Wagonnet Fou de la carrière", "Les cristaux chantants",
                  "Le haut fourneau", "Les 8 pépites rouges", "Le filon secret", "100 pièces" }

-- Le nom de chaque étoile : affiché quand on la prend, puis dans la liste du lieu (« ??? » tant
-- qu'elle n'est pas trouvée). [cours][numéro de l'étoile] ; COURSE_NONE : étoiles secrètes du château.
NOMS_ETOILES = {
    [COURSE_NONE]  = { [5] = "Le coffre qui mord" },
    [COURSE_SA]    = { [1] = "Le bocal à cookies", [2] = "Le plus haut rayon",
                       [3] = "Les secrets du labyrinthe", [4] = "Le sommet de la Tour",
                       [5] = "Les caisses de l'Arsenal", [6] = "Le trésor de la grotte de la rivière" },
    [COURSE_VCUTM] = { [2] = "Les pièces rouges des îles", [3] = "L'escalier caché" },
    [COURSE_COTMC] = { [2] = "Les pièces rouges du glacier", [3] = "Les secrets du glacier" },
    [COURSE_WMOTR] = { [1] = "Le sommet de la vasque", [2] = "Les pièces rouges du jardin", [3] = "La grotte engloutie" },
    [COURSE_CAKE_END] = { [0] = "La cerise sur le gâteau", [1] = "Le Gros Bully du caramel",
                          [2] = "L'épave du lac de chocolat", [3] = "La sucette dans les nuages",
                          [4] = "Les 8 pièces rouges", [5] = "Le toboggan de la maison", [6] = "100 pièces" },
    [COURSE_BITFS] = { [1] = "Le sommet du chevalement", [2] = "Le Wagonnet Fou de la carrière",
                       [3] = "Les cristaux chantants", [4] = "Le haut fourneau",
                       [5] = "Les 8 pépites rouges", [6] = "Le filon secret" },
    [COURSE_BITDW] = { [1] = "Les 100 pièces de la mine" },
}

---------------------------------------------------------------------------
-- Les nouvelles portes posées dans le château d'origine
---------------------------------------------------------------------------
-- x, y, z : milieu du bas de la porte, contre le mur ; angle : direction vers la pièce (degrés).
-- La porte est posée dans un encadrement de pierre (actors/cadre_porte) avec un fond noir.
-- vers : niveau et zone du mod où mène la porte ; etoiles : étoiles nécessaires.
-- Règle des portes (comme dans le jeu) : porte de bois = libre ; porte à étoile = il faut des
-- étoiles (le chiffre est affiché quand le jeu a le modèle : 1 ou 3) ; porte de métal = la Tour.
-- Les salles d'essai sont vides : elles servent à choisir l'emplacement de futures pièces.
PORTES = {
    { cle = "galerie", nom = "la Grande Galerie", niveau = LEVEL_CASTLE, zone = 1, x = -2120, y = 0, z = 950, angle = 135,
      modele = E_MODEL_CASTLE_DOOR_1_STAR, etoiles = 1, vers = { LEVEL_GALERIE, 1 } },
    { cle = "tour", nom = "la Tour", niveau = LEVEL_CASTLE, zone = 1, x = 72, y = 0, z = 951, angle = 225,
      modele = E_MODEL_CASTLE_METAL_DOOR, etoiles = 0, vers = { LEVEL_GALERIE, 5 } },
    { cle = "arsenal", nom = "L'Arsenal des Bob-ombs", niveau = LEVEL_CASTLE, zone = 1,
      x = -4200, y = 205, z = -1484, angle = 0, modele = E_MODEL_CASTLE_CASTLE_DOOR, etoiles = 0, vers = { LEVEL_ANNEXES, 1 } },
    -- Le Salon des Voyageurs : fermé de l'intérieur tant qu'on n'y est pas arrivé par le tableau du village.
    { cle = "salon", nom = "le Salon des Voyageurs", niveau = LEVEL_CASTLE, zone = 2, verrou = true,
      -- (sur le pan de mur nu du nord-ouest de la salle ronde, loin de la porte à étoile du couloir ouest)
      x = -2408, y = 1203, z = 896, angle = 60, modele = E_MODEL_CASTLE_CASTLE_DOOR, etoiles = 0, vers = { LEVEL_ANNEXES, 2 } },
    { cle = "essai3", nom = "Salle d'essai 3 : sous-sol, salle de l'est", niveau = LEVEL_CASTLE, zone = 3,
      x = 900, y = -1177, z = 154, angle = 180, modele = E_MODEL_CASTLE_CASTLE_DOOR, etoiles = 0, vers = { LEVEL_ANNEXES, 3 } },
    { cle = "route", nom = "La route du château", niveau = LEVEL_CASTLE_COURTYARD, zone = 1,
      x = 0, y = 0, z = -3839, angle = 0, modele = E_MODEL_CASTLE_DOOR_0_STARS, etoiles = 15, vers = { LEVEL_ANNEXES, 4 } },
}

-- Pour revenir dans le château d'origine, on arrive par une de ses portes (transition en cercle),
-- puis Mario est replacé devant la bonne porte. Noeud d'une porte du jeu dans chaque zone :
local NOEUD_ARRIVEE = {
    [LEVEL_CASTLE] = { [1] = 0x03, [2] = 0x00, [3] = 0x00 },
    [LEVEL_CASTLE_COURTYARD] = { [1] = 0x01 },
}

-- La fontaine de la cour : un pilonnage dans l'eau du bassin mène au niveau.
local FONTAINE = { x = 0, z = -1740, rayon = 560, etoiles = 0 }

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------

local function angle_sm64(degres)
    local a = math.floor(degres * 65536 / 360 + 0.5) % 65536
    if a >= 32768 then a = a - 65536 end
    return a
end

local lieu_force = nil   -- pendant HOOK_ON_WARP, gNetworkPlayers n'est pas encore à jour

local function niveau_actuel()
    if lieu_force ~= nil then return lieu_force[1], lieu_force[2] end
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

local function dans_le_hall()
    local niv, zone = niveau_actuel()
    return niv == LEVEL_CASTLE and zone == 1
end

local function fichier()
    return get_current_save_file_num() - 1
end

-- Le Salon des Voyageurs est ouvert (on y est arrivé une fois par le tableau de la mairie).
local function salon_ouvert()
    return mod_storage_load("salon_voyageurs_" .. fichier()) == "1"
end

local function a_le_bit(flags, bit)
    return flags & (1 << bit) ~= 0
end

-- Liste des étoiles d'un lieu : leur nom si elles sont trouvées, « ??? » sinon.
local function liste_etoiles(cours, bits)
    local flags = save_file_get_star_flags(fichier(), cours - 1)
    local lignes = {}
    for _, bit in ipairs(bits) do
        local nom = (flags & (1 << bit) ~= 0) and NOMS_ETOILES[cours][bit] or "???"
        table.insert(lignes, "Étoile : " .. nom)
    end
    return table.concat(lignes, "\n"), #lignes
end

local function annonce(titre, cours, bits, extra)
    local texte, n = liste_etoiles(cours, bits)
    local message = titre .. "\n" .. texte
    if extra then message, n = message .. "\n" .. extra, n + 1 end
    djui_popup_create(message, n + 1)
end

local function etoiles_salle_secrete()
    local flags = save_file_get_star_flags(fichier(), -1)
    local n = 0
    if a_le_bit(flags, ETOILE_CACHOT) then n = n + 1 end
    return n
end

local function etoiles_galerie()
    local flags = save_file_get_star_flags(fichier(), COURSE_SA - 1)
    local n = 0
    for zone = 2, 4 do   -- cuisine, bibliothèque, labyrinthe (la Tour s'ouvre depuis le hall, elle est comptée à part)
        if a_le_bit(flags, SALLES[zone].etoile) then n = n + 1 end
    end
    return n
end

local function etoiles_cours(cours)
    local flags = save_file_get_star_flags(fichier(), cours - 1)
    local n = 0
    for bit = 1, 3 do
        if a_le_bit(flags, bit) then n = n + 1 end
    end
    return n
end

local function etoiles_tableau(tb)
    local flags = save_file_get_star_flags(fichier(), tb.cours - 1)
    local n = 0
    local premier = tb.premier or 1
    for bit = premier, premier + (tb.nb or 3) - 1 do
        if a_le_bit(flags, bit) then n = n + 1 end
    end
    return n
end

local function son(m, s)
    play_sound(s, m.marioObj.header.gfx.cameraToObject)
end

---------------------------------------------------------------------------
-- Les nouvelles portes (encadrement + porte du jeu)
---------------------------------------------------------------------------

local E_MODEL_CADRE_PORTE = smlua_model_util_get_id("cadre_porte_geo")
local COL_CADRE_PORTE = smlua_collision_util_get("cadre_porte_collision")

local function cadre_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_CADRE_PORTE
    o.oCollisionDistance = 600
    o.oDrawingDistance = 20000
end

local function cadre_boucle(o)
    load_object_collision_model()
end

local id_bhvCadrePorte = hook_behavior(nil, OBJ_LIST_SURFACE, true, cadre_init, cadre_boucle, "bhvChateauCadrePorte")

local RECUL_PORTE = 20   -- la porte est posée 20 unités devant le mur, dans l'encadrement

-- Axes d'une porte : u le long du mur (vers la charnière : -u), f vers la pièce.
local function axes(p)
    local s, c = math.sin(math.rad(p.angle)), math.cos(math.rad(p.angle))
    return c, -s, s, c   -- ux, uz, fx, fz
end

-- Position de l'objet porte : le modèle de porte du jeu est centré sur son origine.
local function charniere(p)
    local ux, uz, fx, fz = axes(p)
    return p.x + RECUL_PORTE * fx, p.z + RECUL_PORTE * fz
end

local function portes_ici()
    local niv, zone = niveau_actuel()
    local liste = {}
    for _, p in ipairs(PORTES) do
        if p.niveau == niv and p.zone == zone then table.insert(liste, p) end
    end
    return liste
end

local function porte_de(o)
    if o == nil then return nil end
    for _, p in ipairs(portes_ici()) do
        local hx, hz = charniere(p)
        if math.abs(o.oPosX - hx) < 2 and math.abs(o.oPosZ - hz) < 2 and math.abs(o.oPosY - p.y) < 2 then
            return p
        end
    end
    return nil
end

local function objet_porte(p)
    local o = obj_get_first_with_behavior_id(id_bhvDoorWarp)
    while o ~= nil do
        if porte_de(o) == p then return o end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return nil
end

local function cadre_existe(p)
    local o = obj_get_first_with_behavior_id(id_bhvCadrePorte)
    while o ~= nil do
        if math.abs(o.oPosX - p.x) < 2 and math.abs(o.oPosZ - p.z) < 2 and math.abs(o.oPosY - p.y) < 2 then return true end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return false
end

-- Les plaques des portes à étoiles : une étoile et le nombre, au-dessus de la porte (acteurs
-- plaque_<n>, outils/generer_salle.py). Aussi utilisé par village.lua (la mairie).
local MODELES_PLAQUES = {}
local function plaque_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 20000
end
local id_bhvPlaque = hook_behavior(nil, OBJ_LIST_DEFAULT, true, plaque_init, nil, "bhvChateauPlaque")
function poser_plaque(n, x, y, z, yaw)
    if MODELES_PLAQUES[n] == nil then MODELES_PLAQUES[n] = smlua_model_util_get_id("plaque_" .. n .. "_geo") end
    local o = obj_get_first_with_behavior_id(id_bhvPlaque)
    while o ~= nil do
        if math.abs(o.oPosX - x) < 2 and math.abs(o.oPosZ - z) < 2 and math.abs(o.oPosY - y) < 2 then return end
        o = obj_get_next_with_same_behavior_id(o)
    end
    spawn_non_sync_object(id_bhvPlaque, MODELES_PLAQUES[n], x, y, z, function(p)
        p.oFaceAngleYaw, p.oMoveAngleYaw = yaw, yaw
    end)
end
PLAQUES_EXISTANTES = { [1] = true, [15] = true, [30] = true }
ETOILES_MAIRIE = 30

local function poser_portes()
    for _, p in ipairs(portes_ici()) do
        local yaw = angle_sm64(p.angle)
        if not cadre_existe(p) then
            spawn_non_sync_object(id_bhvCadrePorte, E_MODEL_CADRE_PORTE, p.x, p.y, p.z, function(o)
                o.oFaceAngleYaw, o.oMoveAngleYaw = yaw, yaw
            end)
        end
        -- le nombre d'étoiles, sur une plaque au-dessus de l'encadrement (la porte à 1 étoile l'affiche déjà)
        if p.etoiles > 1 and PLAQUES_EXISTANTES[p.etoiles] then
            local _, _, fx, fz = axes(p)
            poser_plaque(p.etoiles, p.x + 58 * fx, p.y + 335, p.z + 58 * fz, yaw)
        end
        if objet_porte(p) == nil then
            local hx, hz = charniere(p)
            spawn_non_sync_object(id_bhvDoorWarp, p.modele, hx, p.y, hz, function(o)
                o.oFaceAngleYaw, o.oMoveAngleYaw = yaw, yaw
                o.oBehParams = 0x0A << 16
                o.oBehParams2ndByte = 0x0A
            end)
        end
    end
end

local function porte_vers(niv, zone)
    for _, p in ipairs(PORTES) do
        if p.vers[1] == niv and p.vers[2] == zone then return p end
    end
    return nil
end

-- Mario ressort d'une porte : placé devant elle, dos à la porte, qui s'ouvre et se referme derrière lui.
local function sortir_par(m, o, distance)
    local yaw = o.oFaceAngleYaw
    local fx, fz = sins(yaw), coss(yaw)
    m.pos.x = o.oPosX + distance * fx
    m.pos.z = o.oPosZ + distance * fz
    m.pos.y = o.oPosY
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    m.faceAngle.y = yaw
    m.usedObj = o
    set_mario_action(m, ACT_WARP_DOOR_SPAWN, 1)
    if m.area ~= nil and m.area.camera ~= nil then reset_camera(m.area.camera) end
end

---------------------------------------------------------------------------
-- Redirection des warps
---------------------------------------------------------------------------

local retour = nil        -- porte du château d'origine par laquelle Mario doit ressortir
local arrivee = nil       -- { niveau, zone } : Mario doit ressortir de la porte 0x0A de cette zone du mod

-- Les scripts de niveau désignent nos niveaux par leur numéro attendu (voir NUMEROS dans
-- outils/generer_salle.py). Si un autre mod a décalé les numéros, on corrige ici.
local NUMEROS_PREVUS = { [50] = LEVEL_SALLE_SECRETE, [51] = LEVEL_GALERIE, [52] = LEVEL_ILES, [53] = LEVEL_GLACIER,
                         [54] = LEVEL_FONTAINE, [55] = LEVEL_ANNEXES, [56] = LEVEL_BONBONS,
                         [57] = LEVEL_MINE }
local NOS_NIVEAUX = {}
for prevu, reel in pairs(NUMEROS_PREVUS) do
    NOS_NIVEAUX[reel] = true
    if prevu ~= reel then
        log_to_console(string.format("Chateau Secret : niveau %d attendu, %d obtenu (corrige automatiquement)", prevu, reel))
    end
end

local function before_warp(destLevel, destArea, destWarpNode, arg)
    local niv, zone = niveau_actuel()

    -- Les vrais niveaux de la mairie (Fête Foraine, Galerie sans fin, Trois Époques) et les Coulisses
    -- (la toile du théâtre, zone 5) : après une étoile (0xF0 ->
    -- noeud 0x1E) ou une chute (0xF1 -> 0x1F), on ressort de leur tableau comme au château :
    -- en sautant (menu de sauvegarde) ou à plat ventre (une vie en moins).
    local sm = (niv == LEVEL_FETE and VILLAGE_DONNEES.sorties_mairie.fete)
        or (niv == LEVEL_LABYRINTHE and VILLAGE_DONNEES.sorties_mairie.labyrinthe)
        or (niv == LEVEL_EPOQUES and VILLAGE_DONNEES.sorties_mairie.epoques)
        or (niv == LEVEL_COULISSES and VILLAGE_DONNEES.sorties_theatre) or nil
    if sm ~= nil and destLevel == niv and (destWarpNode == 0x1E or destWarpNode == 0x1F) and arg ~= WARP_ARG_EXIT_COURSE then
        sortieEtoileFete = false
        warp_to_warpnode(LEVEL_VILLAGE, sm.zone or 3, 0, destWarpNode == 0x1E and sm.etoile or sm.mort)
        return { destLevel = niv, destArea = zone, destWarpNode = 0x0A }
    end

    -- « Quitter le niveau » du menu Start (les deux choix arrivent ici avec WARP_ARG_EXIT_COURSE) :
    -- un tableau ramène devant son tableau (Grande Galerie, mairie, auberge pour le Verger), la
    -- fontaine dans la cour ; le Village et la Grand-Route ramènent au début du niveau.
    if arg == WARP_ARG_EXIT_COURSE then
        local dest = nil
        local tb = est_tableau(niv)
        if tb ~= nil then dest = { LEVEL_GALERIE, 1, tb.retour }
        elseif niv == LEVEL_FONTAINE then dest = { LEVEL_CASTLE_COURTYARD, 1, 0x0B }
        elseif sm ~= nil then dest = { LEVEL_VILLAGE, sm.zone or 3, sm.mort }        -- (sans perdre de vie)
        elseif niv == LEVEL_VILLAGE then dest = { LEVEL_VILLAGE, 1, 0x0A }
        elseif niv == LEVEL_VALLEE then dest = { LEVEL_VALLEE, 1, 0x0A }
        elseif niv == LEVEL_ROUTE and zone == 3 then dest = { LEVEL_ROUTE, 2, 0x0B }    -- le Verger -> l'auberge
        elseif niv == LEVEL_GALERIE and (zone == 2 or zone == 3) then dest = { LEVEL_GALERIE, zone + 4, 0x21 }  -- salle géante -> salle normale
        elseif niv == LEVEL_ROUTE then dest = { LEVEL_ROUTE, 1, 0x0A } end
        if dest ~= nil then
            -- (un warp normal ne sait pas charger un niveau de mod : DynOS prend la main, comme plus bas)
            warp_to_warpnode(dest[1], dest[2], 0, dest[3])
            return { destLevel = niv, destArea = zone, destWarpNode = 0x0A }
        end
    end

    -- Sortie d'un niveau des tableaux (étoile ou chute) vers la Grande Galerie. Un warp normal ne
    -- sait pas charger un niveau de mod : on passe par DynOS, et le warp normal devient un simple
    -- déplacement sur place (DynOS l'annule en prenant la main).
    if est_tableau(niv) ~= nil and (destLevel == 51 or destLevel == LEVEL_GALERIE) then
        warp_to_warpnode(LEVEL_GALERIE, destArea, 0, destWarpNode)
        return { destLevel = niv, destArea = zone, destWarpNode = 0x0A }
    end

    -- Sortie par une porte du mod vers le château d'origine : on ressort par la bonne porte.
    if NOS_NIVEAUX[niv] and (destLevel == LEVEL_CASTLE or destLevel == LEVEL_CASTLE_COURTYARD) and destWarpNode == 0x03 then
        local p = porte_vers(niv, zone)
        if p ~= nil then
            retour = p
            return { destLevel = p.niveau, destArea = p.zone, destWarpNode = NOEUD_ARRIVEE[p.niveau][p.zone] }
        end
    end

    -- Passage vers un de nos niveaux, dont le numéro a été décalé par un autre mod.
    local reel = NUMEROS_PREVUS[destLevel]
    if reel ~= nil and reel ~= destLevel and NOS_NIVEAUX[niv] then
        return { destLevel = reel, destArea = destArea, destWarpNode = destWarpNode }
    end
    return nil
end

hook_event(HOOK_BEFORE_WARP, before_warp)

-- Juste après un changement de lieu : Mario ressort de la bonne porte.
local attenteSortie = 0

local function apres_warp(niv, zone)
    local m = gMarioStates[0]
    if retour == nil and arrivee == nil then return end
    attenteSortie = attenteSortie + 1
    if attenteSortie > 300 then retour, arrivee, attenteSortie = nil, nil, 0 return end
    if retour ~= nil then
        if retour.niveau == niv and retour.zone == zone then
            poser_portes()
            local o = objet_porte(retour)
            if o ~= nil then
                sortir_par(m, o, 300)
                retour, attenteSortie = nil, 0
            end
        end
    end
    if arrivee ~= nil then
        if arrivee[1] == niv and arrivee[2] == zone then
            local o = obj_get_first_with_behavior_id(id_bhvDoorWarp)
            while o ~= nil and o.oBehParams2ndByte ~= 0x0A do o = obj_get_next_with_same_behavior_id(o) end
            if o ~= nil then
                sortir_par(m, o, 300)
                play_transition(WARP_TRANSITION_FADE_FROM_CIRCLE, 16, 0, 0, 0)
                arrivee, attenteSortie = nil, 0
            end
        end
    end
end

-- (le niveau et la zone d'arrivée sont donnés par le jeu : gNetworkPlayers n'est pas encore à jour)
hook_event(HOOK_ON_WARP, function(typeWarp, niv, zone, noeud, arg)
    lieu_force = { niv, zone }
    apres_warp(niv, zone)
    lieu_force = nil
end)

---------------------------------------------------------------------------
-- Portes verrouillées par des étoiles, et ouverture des nouvelles portes
---------------------------------------------------------------------------

local delaiMessage = 0

local function etoiles_requises(o)
    local niv, zone = niveau_actuel()
    local p = porte_de(o)
    if p ~= nil then return p.etoiles end
    if niv == LEVEL_GALERIE then
        local t = PORTES_GALERIE[zone]
        return t and t[o.oBehParams2ndByte] or 0
    end
    -- la porte de la mairie du Bourg (la plaque « 30 » au-dessus, posée par village.lua)
    local pm = VILLAGE_DONNEES and VILLAGE_DONNEES.porte_mairie
    if niv == LEVEL_VILLAGE and zone == 1 and pm ~= nil
        and (o.oPosX - pm[1]) ^ 2 + (o.oPosZ - pm[3]) ^ 2 < 300 ^ 2 then
        return ETOILES_MAIRIE
    end
    return 0
end

-- Les nouvelles portes du château sont posées contre un mur plein : l'animation normale
-- (Mario pousse la porte et la traverse) le ferait sortir du château. On joue donc nous-mêmes
-- la séquence : la porte bascule vers le passage sombre, Mario s'avance, l'écran se ferme.
local ouverture = nil

local function allow_interact(m, o, interactType)
    if m.playerIndex ~= 0 or interactType ~= INTERACT_WARP_DOOR then return true end
    local requis = etoiles_requises(o)
    if requis > 0 and m.numStars < requis then
        if delaiMessage == 0 then
            djui_popup_create(string.format("Cette porte est scellée.\nIl faut %d étoile%s.", requis, requis > 1 and "s" or ""), 2)
            son(m, SOUND_MENU_CAMERA_BUZZ)
            delaiMessage = 150
        end
        return false
    end
    local p = porte_de(o)
    if p ~= nil and p.verrou and not salon_ouvert() then
        if delaiMessage == 0 then
            djui_popup_create("La porte est fermée de l'autre côté.\nOn entend un feu crépiter derrière...", 2)
            son(m, SOUND_MENU_CAMERA_BUZZ)
            delaiMessage = 150
        end
        return false
    end
    if p ~= nil then
        if ouverture == nil then
            ouverture = { porte = p, obj = o, t = 0 }
            o.oInteractStatus = o.oInteractStatus | 0x20000   -- la porte bascule vers le mur
        end
        return false
    end
    return true
end

local function animer_ouverture(m)
    local ov = ouverture
    ov.t = ov.t + 1
    local ux, uz, fx, fz = axes(ov.porte)
    -- Mario marche vers le milieu de la porte
    local cx, cz = ov.porte.x + 40 * fx, ov.porte.z + 40 * fz
    m.faceAngle.y = atan2s(cz - m.pos.z, cx - m.pos.x)
    if ov.t < 26 then
        if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end
        m.forwardVel = 7
    else
        m.forwardVel = 0
    end
    if ov.t == 10 then
        play_transition(WARP_TRANSITION_FADE_INTO_CIRCLE, 16, 0, 0, 0)
    elseif ov.t == 28 then
        -- Mario attend dans le passage sombre ; à l'arrivée, apres_warp() le fait ressortir.
        arrivee = { ov.porte.vers[1], ov.porte.vers[2] }
        attenteSortie = 0
        ouverture = nil
        set_mario_action(m, ACT_IDLE, 0)
        warp_to_warpnode(ov.porte.vers[1], ov.porte.vers[2], 0, 0x0A)
    end
end

hook_event(HOOK_ALLOW_INTERACT, allow_interact)

-- Quand on prend une étoile d'un de nos lieux : son nom s'affiche.
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or typeInteraction ~= INTERACT_STAR_OR_KEY then return end
    local niv = niveau_actuel()
    if not NOS_NIVEAUX[niv] then return end
    local cours = gNetworkPlayers[0].currCourseNum
    local noms = NOMS_ETOILES[cours]
    local nom = noms and noms[(o.oBehParams >> 24) & 0xFF]
    if nom then djui_popup_create("Étoile trouvée !\n" .. nom, 2) end
end)

---------------------------------------------------------------------------
-- Le plongeon dans un tableau (commun à tous les tableaux du mod, à la fontaine, au Verger...)
---------------------------------------------------------------------------
-- Comme un vrai tableau : Mario, figé devant la toile, rapetisse dans des étincelles pendant que
-- l'écran se colore, puis passe de l'autre côté. À l'arrivée, il est libre tout de suite (avant,
-- il restait bloqué 2 secondes, puis on le remettait de force à l'arrêt, même en pleine chute).
local DUREE_PLONGEON = 20
local plongeonCommun = nil   -- { t, aller, y } ; mis à jour une seule fois par frame (ici)

function plongeon_en_cours()
    return plongeonCommun ~= nil
end

function plonger_dans(m, aller, r, v, b)
    if plongeonCommun ~= nil then return end
    plongeonCommun = { t = 0, aller = aller, y = m.pos.y }
    son(m, SOUND_MENU_STAR_SOUND)
    play_transition(WARP_TRANSITION_FADE_INTO_COLOR, DUREE_PLONGEON + 4, r or 0xFF, v or 0xFF, b or 0xFF)
    m.squishTimer = 0xFF   -- le jeu ne remet plus l'échelle de Mario à 1 : on la règle nous-mêmes
end

-- Vrai pendant le plongeon (les autres mises à jour de Mario attendent).
local function plongeon_update(m)
    local p = plongeonCommun
    if p == nil then return false end
    p.t = p.t + 1
    if p.t <= DUREE_PLONGEON then
        vec3f_set(m.vel, 0, 0, 0)
        m.forwardVel = 0
        if m.action ~= ACT_DISAPPEARED then m.pos.y = p.y end
        local e = math.max(0.05, 1 - p.t / DUREE_PLONGEON)
        vec3f_set(m.marioObj.header.gfx.scale, e, e, e)
        m.particleFlags = m.particleFlags | PARTICLE_SPARKLES
        if p.t == DUREE_PLONGEON then set_mario_action(m, ACT_DISAPPEARED, 0) end
        return true
    end
    if p.t == DUREE_PLONGEON + 4 then
        m.squishTimer = 0
        vec3f_set(m.marioObj.header.gfx.scale, 1, 1, 1)
        p.aller()
        return true
    end
    -- arrivé de l'autre côté (le point d'arrivée a changé l'action) : on rend la main aussitôt
    if m.action ~= ACT_DISAPPEARED or p.t > 120 then
        if m.action == ACT_DISAPPEARED then set_mario_action(m, ACT_IDLE, 0) end
        plongeonCommun = nil
        return false
    end
    return true
end

-- Ne pas se cogner contre un tableau : quand Mario saute dans un tableau assez vite, le jeu le fait
-- rebondir contre le mur (« bonk ») avant que le plongeon ne parte. Chaque fichier inscrit ici une
-- fonction qui dit si Mario est contre un de ses tableaux, là où il y entrerait ; on annule alors le
-- rebond (Mario reste tourné vers la toile) et le plongeon part normalement.
TABLEAUX_DEVANT = {}
sortieEtoileFete = false   -- une étoile de la Fête vient d'être prise : sa sortie mène à la mairie
local CHOCS_MUR = { [ACT_AIR_HIT_WALL] = true, [ACT_BACKWARD_AIR_KB] = true, [ACT_SOFT_BONK] = true }
hook_event(HOOK_BEFORE_SET_MARIO_ACTION, function(m, action)
    if m.playerIndex ~= 0 or not CHOCS_MUR[action] then return nil end
    if plongeonCommun ~= nil then return 1 end
    for _, f in ipairs(TABLEAUX_DEVANT) do
        if f(m) then
            if action == ACT_AIR_HIT_WALL then
                -- le jeu a déjà retourné Mario (dos au mur) : on le remet face à la toile
                local a = (m.faceAngle.y + 0x8000) & 0xFFFF
                m.faceAngle.y = a >= 0x8000 and a - 0x10000 or a
            end
            m.vel.x, m.vel.z, m.forwardVel = 0, 0, 0
            return 1
        end
    end
    return nil
end)

---------------------------------------------------------------------------
-- Les tableaux de la Grande Galerie
---------------------------------------------------------------------------

local function tableau_touche(m)
    for _, tb in ipairs(TABLEAUX) do
        local devant = (m.pos.x - tb.mur) * tb.sens        -- distance au mur, côté salle
        if devant > -20 and devant < 70
            and math.abs(m.pos.z - tb.centre) < DEMI_LARGEUR_TABLEAU
            and m.pos.y + 150 > tb.bas and m.pos.y < tb.haut
            and (m.action & ACT_FLAG_AIR) ~= 0 then          -- comme au château : on saute dedans
            return tb
        end
    end
    return nil
end

-- Entrée dans le niveau d'un tableau. Les Collines Sucrées passent par un warp « normal » du jeu
-- (initiate_warp) : c'est lui qui affiche le sélecteur d'étoiles (les warps DynOS le sautent).
local function entrer_tableau(tb)
    if tb.niveau == LEVEL_BONBONS and gLevelValues.disableActs == 0 then
        initiate_warp(LEVEL_BONBONS, 1, 0x0A, 0)
    else
        warp_to_warpnode(tb.niveau, 1, 0, 0x0A)
    end
end

table.insert(TABLEAUX_DEVANT, function(m)
    local np = gNetworkPlayers[0]
    if np.currLevelNum ~= LEVEL_GALERIE or np.currAreaIndex ~= 1 then return false end
    local tb = tableau_touche(m)
    return tb ~= nil and m.numStars >= tb.etoiles
end)

local function tableaux(m)
    local tb = tableau_touche(m)
    if tb == nil then return end
    if m.numStars < tb.etoiles then
        if delaiMessage == 0 then
            djui_popup_create(string.format("%s\nIl faut %d étoile%s pour entrer.", tb.nom, tb.etoiles, tb.etoiles > 1 and "s" or ""), 2)
            son(m, SOUND_MENU_CAMERA_BUZZ)
            delaiMessage = 150
        end
        return
    end
    plonger_dans(m, function() entrer_tableau(tb) end)
end

---------------------------------------------------------------------------
-- Les Collines Sucrées : gaufrettes mobiles et gelées rebondissantes
---------------------------------------------------------------------------

-- Plateformes mobiles (gaufrettes des Collines Sucrées, plateaux de bois de la Tour).
-- Chacune va et vient entre deux points (douce accélération) ; y est le dessus.
-- periode en frames (30 par seconde), phase entre 0 et 1.
local MODELES_PLATEFORME = {
    gaufrette = { smlua_model_util_get_id("gaufrette_mobile_geo"), smlua_collision_util_get("gaufrette_mobile_collision") },
    plateau = { smlua_model_util_get_id("plateau_tour_geo"), smlua_collision_util_get("plateau_tour_collision") },
    poele = { smlua_model_util_get_id("poele_geo"), smlua_collision_util_get("poele_collision") },
    wagonnet = { smlua_model_util_get_id("wagonnet_geo"), smlua_collision_util_get("wagonnet_collision") },
}
-- niveau et zone sont remplis plus bas (les numéros de niveau ne sont connus qu'après level_register).
local GAUFRETTES = {
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { 3250, 0, 1500 }, b = { 4250, 0, 1500 }, periode = 300, phase = 0.0 },   -- vers le pilier
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { 4800, 0, 1000 }, b = { 4800, 0, 250 },  periode = 270, phase = 0.5 },   -- vers l'île du Bully
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { -1130, 1860, -4800 }, b = { -1130, 2460, -4800 }, periode = 240, phase = 0.0 }, -- ascenseur du gâteau
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { 3824, 2370, 1334 }, b = { 4426, 2370, 866 }, periode = 280, phase = 0.0 },  -- entre deux nuages
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { -3400, -60, -3800 }, b = { -4300, -60, -3800 }, periode = 240, phase = 0.0 },  -- lac, vers la fontaine
    { cle = "bonbons", zone = 1, modele = "gaufrette", a = { -4800, -60, -4500 }, b = { -4800, -60, -3100 }, periode = 260, phase = 0.5 },  -- lac, au pied de la fontaine
    -- La Tour (galerie, zone 5)
    { cle = "galerie", zone = 5, modele = "plateau", a = { -800, 600, -550 }, b = { -800, 1500, -550 }, periode = 240, phase = 0.0 },  -- ascenseur 1
    { cle = "galerie", zone = 5, modele = "plateau", a = { 0, 1500, -600 },   b = { 0, 1500, 600 },    periode = 300, phase = 0.0 },  -- navette 1
    { cle = "galerie", zone = 5, modele = "plateau", a = { -700, 2600, -100 }, b = { 600, 2600, -100 }, periode = 300, phase = 0.25 }, -- navette 2
    { cle = "galerie", zone = 5, modele = "plateau", a = { 450, 2800, 550 },  b = { 450, 3400, 550 },  periode = 210, phase = 0.5 },  -- ascenseur 2
    -- La Cuisine (galerie, zone 2) : les poêles du porte-casseroles (étagère -> buffet)
    { cle = "galerie", zone = 2, modele = "poele", a = { -1750, 1680, -3450 }, b = { -1150, 1680, -3450 }, periode = 240, phase = 0.0 },
    { cle = "galerie", zone = 2, modele = "poele", a = { -650, 1700, -3120 }, b = { -650, 2300, -3120 }, periode = 210, phase = 0.5 },
    -- La Mine de Cristal : la navette du chevalement (palier 2 -> palier 3), les wagonnets de la fonderie
    { cle = "mine", zone = 1, modele = "plateau", a = { -350, 1300, -2000 }, b = { -350, 1900, -2000 }, periode = 240, phase = 0.0 },
    { cle = "mine", zone = 2, modele = "wagonnet", a = { 6800, -1400, 1650 }, b = { 6800, -1400, 650 }, periode = 240, phase = 0.0 },
    { cle = "mine", zone = 2, modele = "wagonnet", a = { 4100, -1400, -1050 }, b = { 4100, -1400, -2050 }, periode = 220, phase = 0.5 },
}

local function position_gaufrette(g, t)
    local k = 0.5 - 0.5 * math.cos(2 * math.pi * ((t / g.periode) + g.phase))
    return g.a[1] + (g.b[1] - g.a[1]) * k, g.a[2] + (g.b[2] - g.a[2]) * k, g.a[3] + (g.b[3] - g.a[3]) * k
end

local function gaufrette_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = MODELES_PLATEFORME.gaufrette[2]
    o.oCollisionDistance = 800
    o.oDrawingDistance = 20000
end

local function gaufrette_boucle(o)
    local g = GAUFRETTES[o.oBehParams2ndByte]
    if g == nil then return end
    if o.oTimer == 0 then o.collisionData = MODELES_PLATEFORME[g.modele][2] end
    -- Le temps commun à tous les joueurs : les gaufrettes sont au même endroit pour tout le monde.
    local x, y, z = position_gaufrette(g, get_global_timer())
    -- La vitesse sert au jeu à déplacer Mario avec la plateforme.
    o.oVelX, o.oVelY, o.oVelZ = x - o.oPosX, y - o.oPosY, z - o.oPosZ
    o.oPosX, o.oPosY, o.oPosZ = x, y, z
    load_object_collision_model()
end

local id_bhvGaufrette = hook_behavior(nil, OBJ_LIST_SURFACE, true, gaufrette_init, gaufrette_boucle, "bhvChateauGaufrette")

local CLES_NIVEAU = {}
local function poser_gaufrettes(niv, zone)
    if obj_get_first_with_behavior_id(id_bhvGaufrette) ~= nil then return end
    for i, g in ipairs(GAUFRETTES) do
        if CLES_NIVEAU[g.cle] == niv and g.zone == zone then
            local x, y, z = position_gaufrette(g, get_global_timer())
            spawn_non_sync_object(id_bhvGaufrette, MODELES_PLATEFORME[g.modele][1], x, y, z, function(o)
                o.oBehParams2ndByte = i
                o.oBehParams = i << 16
                o.collisionData = MODELES_PLATEFORME[g.modele][2]
            end)
        end
    end
end

-- Gelée : sol de type SURFACE_NOISE_DEFAULT (voir SOL_GELEE dans le générateur). Mario rebondit
-- dès qu'il s'y pose ; plus haut après un pilonnage.
local function gelees(m, precedente)
    if m.floor == nil then return end
    local super = m.floor.type == SURFACE_NOISE_SLIPPERY      -- la super-gelée violette (vers les nuages)
    if m.floor.type ~= SURFACE_NOISE_DEFAULT and not super then return end
    if m.pos.y > m.floorHeight + 4 then return end
    local groupe = m.action & ACT_GROUP_MASK
    if groupe ~= ACT_GROUP_MOVING and groupe ~= ACT_GROUP_STATIONARY then return end
    if m.action == ACT_DISAPPEARED or (m.action & ACT_FLAG_INTANGIBLE) ~= 0 then return end
    local fort = precedente == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND
    -- Triple saut : sa hauteur ne dépend pas du bouton A (un double saut serait freiné si on ne tient pas A).
    set_mario_action(m, ACT_TRIPLE_JUMP, 0)
    m.vel.y = super and 150 or (fort and 105 or 82)
    son(m, SOUND_GENERAL_BOING1)
end

selecteurBonbons = false   -- vrai entre le sélecteur d'étoiles des Collines et l'arrivée dans le niveau
acteBonbons = 0            -- la mission choisie dans le sélecteur

-- Le sélecteur d'étoiles du jeu, pour les Collines Sucrées (le jeu ne l'affiche d'habitude que
-- pour les 15 niveaux principaux). On cache le numéro du niveau (25) et le record de pièces (le jeu
-- ne garde les records que pour les 15 niveaux). gLevelValues.disableActs le coupe (tests).
hook_event(HOOK_USE_ACT_SELECT, function(niv)
    if niv == LEVEL_MINE then return false end     -- la mine n'a pas de sélecteur (format libre)
    if niv ~= LEVEL_BONBONS then
        act_select_hud_show(ACT_SELECT_HUD_COURSE_NUM | ACT_SELECT_HUD_SCORE)
        return nil
    end
    act_select_hud_hide(ACT_SELECT_HUD_COURSE_NUM | ACT_SELECT_HUD_SCORE)
    if gLevelValues.disableActs ~= 0 then return false end
    selecteurBonbons = true
    return true
end)

-- Après le choix de l'étoile, le moteur ne sait pas charger un niveau ajouté par un mod : il
-- retombe sur le début du jeu (devant le château). On repart alors aussitôt dans les Collines
-- Sucrées (le sélecteur ne s'affiche pas pour les autres niveaux, donc pas de confusion possible).
hook_event(HOOK_ON_LEVEL_INIT, function()
    if not selecteurBonbons then return end
    selecteurBonbons = false
    local np = gNetworkPlayers[0]
    if np.currLevelNum ~= LEVEL_BONBONS then
        if np.currActNum >= 1 and np.currActNum <= 7 then acteBonbons = np.currActNum end
        warp_to_warpnode(LEVEL_BONBONS, 1, 0, 0x0A)
    end
end)

-- Les panneaux des Collines Sucrées (le texte s'affiche quand on s'approche).
local PANNEAUX_BONBONS = {
    { 450, 5550, "LES COLLINES SUCREES\nAu nord, le Grand Gâteau. À l'ouest, le lac de chocolat ;\nà l'est, la fosse de caramel." },
    { -450, 2350, "On raconte qu'une gelée violette, cachée parmi les sucettes,\nenvoie jusqu'aux nuages de barbe à papa..." },
    { -2850, 3100, "Un bateau en biscuit a coulé dans le lac.\nOn dit qu'on peut entrer dans sa cale par une brèche, au bas de la poupe...\nMais un courant de chocolat empêche d'en atteindre le fond." },
    { -2800, -3300, "LA FONTAINE DE CHOCOLAT\nLes gaufrettes vous y mènent. Il faut des doubles sauts pour en atteindre le sommet." },
    { 2800, -400, "Le Gros Bully de l'île déteste le caramel brûlant.\nPousse-le dedans !" },
    { -1000, 1900, "Maison de Mamie Praline.\nEntrez donc ! (Et attention au toboggan du grenier.)" },
}
local framesDansZone = 0   -- images depuis l'arrivée dans la zone actuelle

local panneauBonbons = nil
local function panneaux_bonbons(m)
    for i, p in ipairs(PANNEAUX_BONBONS) do
        local d = (m.pos.x - p[1]) ^ 2 + (m.pos.z - p[2]) ^ 2
        if d < 300 * 300 and m.pos.y < 600 and math.abs(m.pos.z - p[2]) < 300 then
            if panneauBonbons ~= i then
                local texte = p[3]
                djui_popup_create(texte, i == 1 and 4 or 3)
                panneauBonbons = i
            end
            return
        elseif panneauBonbons == i and d > 700 * 700 then
            panneauBonbons = nil
        end
    end
end

-- L'étoile des 100 pièces (le jeu ne la fait apparaître que dans les 15 niveaux principaux).
local etoile100Posee = false
local function cent_pieces(m)
    if not etoile100Posee and m.numCoins >= 100 then
        etoile100Posee = true
        bhv_spawn_star_no_level_exit(m.marioObj, 6, true)
    end
end

-- La cale de l'épave (zone 3 des Collines) : un courant de chocolat remonte du fond de la cale
-- (on ne peut pas y nager), sauf pour Mario de métal, qui y marche. La casquette de métal est dans
-- le bloc vert au-dessus de la table de la cabine du capitaine (le bloc revient tout seul).
-- Voir cale_epave() dans le générateur (mêmes coordonnées).
local CALE = { x0 = -1400, x1 = 1400, haut = 120 }
local function cale_epave(m)
    local metal = (m.flags & MARIO_METAL_CAP) ~= 0
    local dans_cale = m.pos.x > CALE.x0 and m.pos.x < CALE.x1 and m.pos.y < CALE.haut
    if not metal and dans_cale and (m.action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED then
        m.pos.y = m.pos.y + 34
        if m.vel.y < 0 then m.vel.y = 0 end
    end
    -- les bulles du courant
    if framesDansZone % 4 == 0 then
        spawn_non_sync_object(id_bhvObjectBubble, E_MODEL_BUBBLE, math.random(CALE.x0 + 100, CALE.x1 - 100), -1450,
            math.random(-850, 850), nil)
    end
end

-- Le toboggan (zone 2 des Collines) : si Mario tombe (trop longtemps en l'air, ou sous le
-- toboggan), il revient en haut, dans le grenier.
local enLairToboggan = 0
local rebondToboggan = 0

-- Les bonbons rebondissants du toboggan (côtés en gelée, SURFACE_NOISE_DEFAULT) : Mario qui s'y cogne
-- est renvoyé de côté (là où il n'y a pas de murs : gare au vide !).
local function rebonds_toboggan(m)
    if rebondToboggan > 0 then rebondToboggan = rebondToboggan - 1 return end
    local w = m.wall
    if w == nil or w.type ~= SURFACE_NOISE_DEFAULT then return end
    local nx, nz = w.normal.x, w.normal.z
    local l = math.sqrt(nx * nx + nz * nz)
    if l < 0.1 then return end
    nx, nz = nx / l, nz / l
    local vx, vz = m.vel.x, m.vel.z
    local v = math.sqrt(vx * vx + vz * vz)
    local fx, fz = 0, 0
    if v > 1 then fx, fz = vx / v, vz / v end
    -- de côté (le long de la normale du bonbon) et vers l'avant : on file vers le bord
    local dx, dz = 0.5 * nx + fx, 0.5 * nz + fz
    m.faceAngle.y = atan2s(dz, dx)
    set_mario_action(m, ACT_FREEFALL, 0)
    m.vel.y = 24
    m.forwardVel = math.min(55, math.max(30, v * 0.6))
    son(m, SOUND_GENERAL_BOING1)
    rebondToboggan = 12
end

local function toboggan(m)
    rebonds_toboggan(m)
    -- En l'air au-dessus du vide (plus de toboggan sous Mario) : il est tombé, il meurt.
    if (m.action & ACT_FLAG_AIR) ~= 0 and m.floorHeight < -6000 then
        enLairToboggan = enLairToboggan + 1
    else
        enLairToboggan = 0
    end
    if (enLairToboggan > 45 or m.pos.y < -2600) and m.health > 0xFF then
        enLairToboggan = 0
        m.health = 0xFF
        m.hurtCounter = 0
        level_trigger_warp(m, WARP_OP_DEATH)
    end
end

-- Le Gros Bully de l'île de caramel : son étoile apparaît sur l'île. Le jeu la met à une position
-- fixe, pensée pour la Lave lave land (et le Gros Bully seul prend celle du « trio ») : on la
-- change le temps d'être dans les Collines, et on remet les positions d'origine en sortant.
local P_BULLY = { gLevelValues.starPositions.BigBullyStarPos, gLevelValues.starPositions.BigBullyTrioStarPos }
local BULLY_ORIGINE = {}
for i, p in ipairs(P_BULLY) do BULLY_ORIGINE[i] = { p.x, p.y, p.z } end
local function position_etoile_bully(dans_bonbons)
    for i, p in ipairs(P_BULLY) do
        if dans_bonbons then
            p.x, p.y, p.z = 5200, 350, -1000
        else
            p.x, p.y, p.z = BULLY_ORIGINE[i][1], BULLY_ORIGINE[i][2], BULLY_ORIGINE[i][3]
        end
    end
end

-- (Il y avait ici une migration des anciennes Collines Sucrées, qui effaçait les étoiles n°1 à 5 de la
-- tour de la casquette ailée. Ces places sont aujourd'hui celles de la Grand-Route : elle est retirée.)

---------------------------------------------------------------------------
-- La Mine de Cristal
---------------------------------------------------------------------------
-- Coordonnées : voir carreau_mine() et galeries_mine() dans outils/generer_salle.py.


local CAGES_MINE = { [1] = { 700, 40, -1300, 700 }, [2] = { 600, 0, -3150, 2000 } }   -- par zone : x, y bas, z, y haut
local MUR_FISSURE = { -2300, 0, -2600 }
local ROUE_POULIE = { 0, 3030, -1300 }      -- sur l'axe du portique (générateur : bloc 3000-3060)
local PUITS_MINE = { x = 0, z = -1300, demi = 250 }

local E_MODEL_CAGE_MINE = smlua_model_util_get_id("cage_mine_geo")
local COL_CAGE_MINE = smlua_collision_util_get("cage_mine_collision")
local E_MODEL_ROUE_POULIE = smlua_model_util_get_id("roue_poulie_geo")
local E_MODEL_MUR_FISSURE = smlua_model_util_get_id("mur_fissure_geo")
local COL_MUR_FISSURE = smlua_collision_util_get("mur_fissure_collision")

local function mission_mine_trouvee(i)
    if i == 7 then
        return a_le_bit(save_file_get_star_flags(fichier(), COURS_MINE_100 - 1), ETOILE_MINE_100)
    end
    return a_le_bit(save_file_get_star_flags(fichier(), COURS_MINE - 1), i)
end

local function etoiles_mine()
    local n = 0
    for i = 1, 7 do if mission_mine_trouvee(i) then n = n + 1 end end
    return n
end

-- La cage d'ascenseur : elle part quand Mario monte dedans (il doit en être descendu depuis son
-- arrivée), et redescend toute seule si on la laisse en haut.
local etatCage = { etat = 0, arme = true, attente = 0, retour = 0 }

local function cage_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_CAGE_MINE
    o.oCollisionDistance = 1200
    o.oDrawingDistance = 20000
end

local function cage_boucle(o)
    local c = CAGES_MINE[o.oBehParams2ndByte]
    if c == nil then return end
    local m = gMarioStates[0]
    local dessus = m.marioObj.platform == o
    local e = etatCage
    local vy = 0
    if e.etat == 0 or e.etat == 2 then
        if not dessus then e.arme = true end
        if dessus and e.arme then
            e.attente = e.attente + 1
            if e.attente > 10 then
                e.etat, e.attente, e.arme, e.retour = e.etat + 1, 0, false, 0
                cur_obj_play_sound_2(SOUND_GENERAL_METAL_POUND)
            end
        else
            e.attente = 0
        end
        if e.etat == 2 and not dessus then
            e.retour = e.retour + 1
            if e.retour > 150 then e.etat, e.retour = 3, 0 end
        else
            e.retour = 0
        end
    elseif e.etat == 1 then
        vy = math.min(14, c[4] - o.oPosY)
        if o.oPosY + vy >= c[4] then e.etat = 2 end
    else
        vy = math.max(-14, c[2] - o.oPosY)
        if o.oPosY + vy <= c[2] then e.etat = 0 end
    end
    o.oVelX, o.oVelY, o.oVelZ = 0, vy, 0
    o.oPosY = o.oPosY + vy
    if vy ~= 0 then cur_obj_play_sound_1(SOUND_ENV_ELEVATOR1) end
    load_object_collision_model()
end

local id_bhvCageMine = hook_behavior(nil, OBJ_LIST_SURFACE, true, cage_init, cage_boucle, "bhvChateauCageMine")

-- La grande roue de la poulie, en haut du chevalement (décor).
local function roue_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance = 20000
end
local function roue_boucle(o)
    o.oFaceAnglePitch = (o.oFaceAnglePitch + 0x120) & 0xFFFF
end
local id_bhvRouePoulie = hook_behavior(nil, OBJ_LIST_DEFAULT, true, roue_init, roue_boucle, "bhvChateauRouePoulie")

-- Le mur fissuré devant le filon secret : il saute quand une explosion a lieu tout près.
local murSaute = false
local function mur_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_MUR_FISSURE
    o.oCollisionDistance = 1000
    o.oDrawingDistance = 20000
end
local function mur_boucle(o)
    local ex = obj_get_nearest_object_with_behavior_id(o, id_bhvExplosion)
    if ex ~= nil and math.abs(ex.oPosX - o.oPosX) < 650 and math.abs(ex.oPosZ - o.oPosZ) < 450 and ex.oPosY < o.oPosY + 900 then
        murSaute = true
        spawn_mist_particles()
        cur_obj_shake_screen(SHAKE_POS_MEDIUM)
        play_sound(SOUND_GENERAL_WALL_EXPLOSION, gMarioStates[0].marioObj.header.gfx.cameraToObject)
        play_puzzle_jingle()
        obj_mark_for_deletion(o)
        djui_popup_create("BOUM ! La roche fissurée a sauté.\nDerrière, une géode pleine de cristal...", 3)
        return
    end
    load_object_collision_model()
end
local id_bhvMurFissure = hook_behavior(nil, OBJ_LIST_SURFACE, true, mur_init, mur_boucle, "bhvChateauMurFissure")

---------------------------------------------------------------------------
-- Le Wagonnet Fou : le boss de la carrière (étoile n°2 de la mine). Un gros wagonnet de tôle
-- chargé de cristal (acteur « wagon_fou », généré par outils/generer_salle.py) qui vise Mario
-- puis fonce droit devant. S'il percute la roche (un bord de l'arène ou un rocher), il reste
-- sonné quelques secondes : il faut alors lui pilonner le dessus. Trois fois. À chaque coup, il
-- charge plus vite. Il est à la taille de l'arène (le Roi Whomp, lui, était trop grand).
---------------------------------------------------------------------------
local E_MODEL_WAGON_FOU = smlua_model_util_get_id("wagon_fou_geo")
local COL_WAGON_FOU = smlua_collision_util_get("wagon_fou_collision")
-- l'arène : le fond de la carrière (R3 du générateur, sans la rampe du sud), ses deux rochers
local ARENE = { x0 = 3500, x1 = 4900, z0 = -1900, z1 = 2000, y = -1600, cx = 4200, cz = 0 }
local ROCHERS_ARENE = { { 3750, -1500, 160 }, { 4640, 1400, 180 } }
local FOU_RAYON, FOU_HAUT, FOU_PV = 250, 290, 3
local FOU_DORT, FOU_VISE, FOU_CHARGE, FOU_SONNE, FOU_RECULE, FOU_FIN = 0, 1, 2, 3, 4, 5
local fouBattu = false          -- pendant la visite
local fouExplique = false

local function dans_arene(m)
    return m.pos.x > ARENE.x0 and m.pos.x < ARENE.x1 and m.pos.z > ARENE.z0 and m.pos.z < ARENE.z1 + 300
        and m.pos.y < ARENE.y + 700
end

local function fou_bloque(x, z)
    local r = FOU_RAYON
    if x < ARENE.x0 + r or x > ARENE.x1 - r or z < ARENE.z0 + r or z > ARENE.z1 - r then return true end
    for _, k in ipairs(ROCHERS_ARENE) do
        if (x - k[1]) ^ 2 + (z - k[2]) ^ 2 < (k[3] + r) ^ 2 then return true end
    end
    return false
end

local function fou_blesse_mario(m, o)
    m.hurtCounter = m.hurtCounter + 8          -- deux quartiers de vie
    m.invincTimer = 60
    m.faceAngle.y = obj_angle_to_object(m.marioObj, o)
    set_mario_action(m, ACT_HARD_BACKWARD_AIR_KB, 0)
    m.forwardVel, m.vel.y = -45, 30
    play_sound(SOUND_MARIO_ATTACKED, m.marioObj.header.gfx.cameraToObject)
end

local function fou_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.collisionData = COL_WAGON_FOU
    o.oCollisionDistance = 900
    o.oDrawingDistance = 20000
    o.oAction = FOU_DORT
    o.oHealth = FOU_PV
    o.oBehParams = 2 << 24                     -- spawn_default_star : l'étoile n°2 du cours de la mine
    o.oFaceAngleYaw, o.oMoveAngleYaw = 0x8000, 0x8000
end

local function fou_action(o, a)
    o.oAction, o.oTimer, o.oForwardVel = a, 0, 0
end

local function fou_boucle(o)
    local m = gMarioStates[0]
    local x0, z0, yaw0 = o.oPosX, o.oPosZ, o.oFaceAngleYaw
    local perdus = FOU_PV - o.oHealth
    if o.oAction == FOU_DORT then
        if dans_arene(m) then
            fou_action(o, FOU_VISE)
            cur_obj_play_sound_2(SOUND_OBJ_KING_BOBOMB)
            if not fouExplique then
                fouExplique = true
                djui_popup_create("LE WAGONNET FOU !\nIl fonce droit devant : fais-le percuter la roche,\npuis pilonne son chargement de cristal.", 5)
            end
        end
    elseif o.oAction == FOU_VISE then
        o.oFaceAngleYaw = approach_s16_symmetric(o.oFaceAngleYaw, obj_angle_to_object(o, m.marioObj), 0x600)
        o.oPosY = ARENE.y + ((o.oTimer % 4 < 2) and 4 or 0)              -- il tremble, moteur emballé
        if o.oTimer % 10 == 0 then cur_obj_play_sound_2(SOUND_ENV_METAL_BOX_PUSH) end
        if not dans_arene(m) and o.oTimer > 60 then
            fou_action(o, FOU_RECULE)
        elseif o.oTimer > 40 - 8 * perdus then
            fou_action(o, FOU_CHARGE)
            cur_obj_play_sound_2(SOUND_OBJ_BOWSER_WALK)
        end
    elseif o.oAction == FOU_CHARGE then
        o.oPosY = ARENE.y
        o.oForwardVel = math.min(38 + 9 * perdus, o.oForwardVel + 3)
        local nx = o.oPosX + sins(o.oFaceAngleYaw) * o.oForwardVel
        local nz = o.oPosZ + coss(o.oFaceAngleYaw) * o.oForwardVel
        if fou_bloque(nx, nz) then
            if o.oTimer > 10 then                  -- il avait pris de l'élan : le voilà sonné
                fou_action(o, FOU_SONNE)
                cur_obj_shake_screen(SHAKE_POS_SMALL)
                cur_obj_play_sound_2(SOUND_GENERAL_BIG_POUND)
                spawn_mist_particles()
            else
                fou_action(o, FOU_VISE)
            end
        else
            o.oPosX, o.oPosZ = nx, nz
            if o.oTimer % 6 == 0 then cur_obj_play_sound_2(SOUND_AIR_ROUGH_SLIDE) end
        end
        if o.oTimer > 150 then fou_action(o, FOU_VISE) end
        -- percuté de face ou de côté (pas quand on est dessus)
        local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
        local c, s_ = coss(o.oFaceAngleYaw), sins(o.oFaceAngleYaw)
        local lx, lz = dx * c - dz * s_, dx * s_ + dz * c
        if o.oForwardVel > 12 and math.abs(lx) < 230 and math.abs(lz) < 330 and m.pos.y < o.oPosY + FOU_HAUT - 40
            and m.invincTimer == 0 and m.marioObj.platform ~= o then
            fou_blesse_mario(m, o)
        end
    elseif o.oAction == FOU_SONNE then
        o.oFaceAnglePitch = (o.oTimer < 24) and math.floor(500 * math.sin(o.oTimer * 0.6)) or 0
        if o.oTimer % 30 == 1 then cur_obj_play_sound_2(SOUND_GENERAL_POUND_ROCK) end
        if o.oTimer == 20 and o.oHealth == FOU_PV and perdus == 0 then
            djui_popup_create("Il est sonné : vite, saute dessus et pilonne-le !", 2)
        end
        if m.marioObj.platform == o and m.action == ACT_GROUND_POUND_LAND then
            o.oHealth = o.oHealth - 1
            cur_obj_play_sound_2(SOUND_OBJ2_KING_BOBOMB_DAMAGE)
            cur_obj_shake_screen(SHAKE_POS_SMALL)
            set_mario_action(m, ACT_DOUBLE_JUMP, 0)
            m.vel.y, m.forwardVel = 52, -10
            o.oFaceAnglePitch = 0
            if o.oHealth <= 0 then
                fou_action(o, FOU_FIN)
                cur_obj_play_sound_2(SOUND_OBJ_KING_WHOMP_DEATH)
            else
                fou_action(o, FOU_RECULE)
            end
        elseif o.oTimer > 170 then
            o.oFaceAnglePitch = 0
            fou_action(o, FOU_RECULE)
        end
    elseif o.oAction == FOU_RECULE then
        -- il retourne vers le milieu de l'arène (en marche arrière), puis vise de nouveau
        local vers = atan2s(ARENE.cz - o.oPosZ, ARENE.cx - o.oPosX)
        local d = math.sqrt((ARENE.cx - o.oPosX) ^ 2 + (ARENE.cz - o.oPosZ) ^ 2)
        if d > 60 and o.oTimer < 120 then
            local nx, nz = o.oPosX + sins(vers) * 14, o.oPosZ + coss(vers) * 14
            if not fou_bloque(nx, nz) or fou_bloque(o.oPosX, o.oPosZ) then o.oPosX, o.oPosZ = nx, nz end
        elseif dans_arene(m) then
            fou_action(o, FOU_VISE)
        elseif o.oTimer > 120 then
            o.oAction = FOU_DORT
        end
    elseif o.oAction == FOU_FIN then
        obj_scale(o, math.max(0.05, 1 - o.oTimer / 30))
        if o.oTimer % 6 == 0 then spawn_mist_particles() end
        if o.oTimer == 30 then
            cur_obj_play_sound_2(SOUND_GENERAL2_BOBOMB_EXPLOSION)
            spawn_default_star(ARENE.cx, ARENE.y + 300, ARENE.cz)
            fouBattu = true
            obj_mark_for_deletion(o)
            return
        end
    end
    -- la vitesse (et la rotation) servent au jeu à emporter Mario quand il est dessus
    o.oVelX, o.oVelY, o.oVelZ = o.oPosX - x0, 0, o.oPosZ - z0
    local dyaw = o.oFaceAngleYaw - yaw0
    if dyaw > 0x7FFF then dyaw = dyaw - 0x10000 elseif dyaw < -0x8000 then dyaw = dyaw + 0x10000 end
    o.oAngleVelYaw = dyaw
    o.oMoveAngleYaw = o.oFaceAngleYaw
    load_object_collision_model()
end
local id_bhvWagonFou = hook_behavior(nil, OBJ_LIST_SURFACE, true, fou_init, fou_boucle, "bhvChateauWagonFou")

local function poser_objets_mine(niv, zone)
    if niv ~= LEVEL_MINE then return end
    local c = CAGES_MINE[zone]
    if c ~= nil and obj_get_first_with_behavior_id(id_bhvCageMine) == nil then
        etatCage = { etat = 0, arme = true, attente = 0, retour = 0 }
        spawn_non_sync_object(id_bhvCageMine, E_MODEL_CAGE_MINE, c[1], c[2], c[3], function(o)
            o.oBehParams2ndByte = zone
            o.oBehParams = zone << 16
        end)
    end
    if zone == 1 and not fouBattu and obj_get_first_with_behavior_id(id_bhvWagonFou) == nil then
        spawn_non_sync_object(id_bhvWagonFou, E_MODEL_WAGON_FOU, ARENE.cx, ARENE.y, ARENE.cz, nil)
    end
    if zone == 1 and obj_get_first_with_behavior_id(id_bhvRouePoulie) == nil then
        spawn_non_sync_object(id_bhvRouePoulie, E_MODEL_ROUE_POULIE, ROUE_POULIE[1], ROUE_POULIE[2], ROUE_POULIE[3], nil)
    end
    if zone == 2 and not murSaute and obj_get_first_with_behavior_id(id_bhvMurFissure) == nil then
        spawn_non_sync_object(id_bhvMurFissure, E_MODEL_MUR_FISSURE, MUR_FISSURE[1], MUR_FISSURE[2], MUR_FISSURE[3], nil)
    end
end


-- L'étoile des 100 pièces : le jeu la rangerait dans le cours de la mine (BITFS), à la place d'une
-- étoile du jeu. On la fait apparaître comme étoile n°0 puis, quand on la prend, on remet l'étoile
-- n°0 comme avant et on coche l'étoile n°1 de BITDW.
local etoile100Mine = false
local avant100 = nil
local function est_etoile_100_mine(o)
    return gNetworkPlayers[0].currLevelNum == LEVEL_MINE and get_id_from_behavior(o.behavior) == id_bhvSpawnedStarNoLevelExit
        and (o.oBehParams >> 24) & 0xFF == 0
end
local function cent_pieces_mine(m)
    if not etoile100Mine and m.numCoins >= 100 then
        etoile100Mine = true
        bhv_spawn_star_no_level_exit(m.marioObj, 0, true)
    end
    local o = obj_get_first_with_behavior_id(id_bhvSpawnedStarNoLevelExit)
    while o ~= nil do
        if (o.oBehParams >> 24) & 0xFF == 0 then
            obj_set_model_extended(o, mission_mine_trouvee(7) and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR)
        end
        o = obj_get_next_with_same_behavior_id(o)
    end
end
hook_event(HOOK_ALLOW_INTERACT, function(m, o, typeInteraction)
    if m.playerIndex == 0 and typeInteraction == INTERACT_STAR_OR_KEY and est_etoile_100_mine(o) then
        avant100 = save_file_get_star_flags(fichier(), COURS_MINE - 1)
    end
    -- (pas de valeur de retour : le jeu garde la réponse du dernier crochet, celui des portes compte)
end)
hook_event(HOOK_ON_INTERACT, function(m, o, typeInteraction, valeur)
    if m.playerIndex ~= 0 or typeInteraction ~= INTERACT_STAR_OR_KEY or avant100 == nil then return end
    if not a_le_bit(avant100, 0) then
        save_file_remove_star_flags(fichier(), COURS_MINE - 1, 1)
    end
    avant100 = nil
    save_file_set_star_flags(fichier(), COURS_MINE_100 - 1, 1 << ETOILE_MINE_100)
    save_file_do_save(fichier(), true)
    m.numStars = save_file_get_total_star_count(fichier(), COURSE_MIN - 1, COURSE_MAX - 1)
    djui_popup_create("Étoile trouvée !\n" .. NOMS_ETOILES[COURS_MINE_100][ETOILE_MINE_100], 2)
end)

-- Les chutes : dans le puits du chevalement, on tombe jusqu'au fond de la mine (dans l'eau, bien
-- plus bas que les galeries : il faut remonter). Au fond du ravin ou du gouffre : la lave, qui tue.
local chuteMine = 0
-- Les failles : de la lave au fond (le ravin dehors, le gouffre de la caverne). La toucher tue.
local FAILLES_MINE = {
    [1] = { x0 = -3600, x1 = -2900, z0 = -3400, z1 = 5800, lave = -1300 },   -- RAVIN, RAVIN_LAVE
    [2] = { x0 = -3600, x1 = 3600, z0 = 200, z1 = 1400, lave = -1500 },      -- GOUFFRE, GOUFFRE_LAVE
}
local function lave_mine(m, zone)
    local f = FAILLES_MINE[zone]
    if f == nil or m.pos.y > f.lave + 40 or m.health < 0x100 then return end
    if m.pos.x < f.x0 or m.pos.x > f.x1 or m.pos.z < f.z0 or m.pos.z > f.z1 then return end
    chuteMine = 90
    m.health = 0xFF
    m.hurtCounter = 0
    m.particleFlags = m.particleFlags | PARTICLE_FIRE
    play_sound(SOUND_MARIO_ON_FIRE, m.marioObj.header.gfx.cameraToObject)
    set_mario_action(m, ACT_LAVA_BOOST, 0)      -- le saut du derrière brûlé, pendant le fondu
    level_trigger_warp(m, WARP_OP_DEATH)
end
local function chutes_mine(m, zone)
    if chuteMine > 0 then chuteMine = chuteMine - 1 return end
    lave_mine(m, zone)
    if chuteMine > 0 then return end
    if zone == 1 and math.abs(m.pos.x - PUITS_MINE.x) < PUITS_MINE.demi + 60
        and math.abs(m.pos.z - PUITS_MINE.z) < PUITS_MINE.demi + 60 and m.pos.y < -700 then
        chuteMine = 90
        djui_popup_create("Plouf ! Tu es tombé dans le puits...\njusqu'au fond de la mine !", 2)
        -- changement de zone dans le même niveau (comme le tunnel) : on garde ses pièces
        -- (warp_to_warpnode recharge tout le niveau, et remettait le compteur à zéro)
        initiate_warp(LEVEL_MINE, 2, 0x20, 0)
    end
end

-- Les panneaux de la mine (le texte s'affiche quand on s'approche).
local PANNEAUX_MINE = {
    [1] = {
        { 450, 5000, "LA MINE DE CRISTAL\nAu nord, le chevalement et l'entrée des galeries. À l'est, la carrière ;\nà l'ouest, le ravin et les terrils. La cage d'ascenseur part quand on monte dedans." },
        { -1350, -2900, "L'ENTRÉE DES GALERIES\nAttention : Bob-ombs, chauves-souris et lave.\nOn dit que le puits du chevalement descend jusqu'au fond de la mine..." },
        { 2350, 0, "LA CARRIÈRE\nAu fond, un wagonnet s'est emballé : il fonce sur tout ce qui bouge !\nQuand il percute la roche, il reste sonné un moment..." },
    },
    [2] = {
        { 400, 3300, "LES GALERIES\nÀ l'ouest, le lac de cristal ; à l'est, la fonderie ; au nord, le fond du puits.\nCinq cristaux cachés chantent quand on les touche..." },
        { -1650, -2300, "DANGER : DYNAMITE !\nDerrière cette roche fissurée, les mineurs ont trouvé un filon de cristal.\nIl faudrait une bonne explosion pour passer..." },
        { 4200, 2500, "LA FONDERIE\nLes wagonnets traversent la lave : sautez de l'un à l'autre.\nAu fond, le haut fourneau. Ne traînez pas sous les Thwomps !" },
    },
}
local panneauMine = nil
local function panneaux_mine(m, zone)
    for i, p in ipairs(PANNEAUX_MINE[zone] or {}) do
        local d = (m.pos.x - p[1]) ^ 2 + (m.pos.z - p[2]) ^ 2
        if d < 300 * 300 and math.abs(m.pos.y) < 400 then
            if panneauMine ~= i then
                local texte = p[3]
                djui_popup_create(texte, 4)
                panneauMine = i
            end
            return
        elseif panneauMine == i and d > 700 * 700 then
            panneauMine = nil
        end
    end
end

local function annoncer_mine(zone)
    if zone == 2 then
        djui_popup_create("Les galeries de la mine\n" .. etoiles_mine() .. " / 7 étoiles", 2)
        return
    end
    djui_popup_create("La Mine de Cristal\n" .. etoiles_mine() .. " / 7 étoiles", 3)
end

local function mine_par_image(m, zone)
    poser_objets_mine(LEVEL_MINE, zone)
    cent_pieces_mine(m)
    chutes_mine(m, zone)
    panneaux_mine(m, zone)
end

---------------------------------------------------------------------------
-- Boucle principale
---------------------------------------------------------------------------

local SEUIL_BULLY_GLACE = gBehaviorValues.ChillBullyDeathPosY
local frappes, minuteur, actionPrecedente = 0, 0, 0
local scintillement, verifPortes = 0, 0
local dernierNiveau, derniereZone = -1, -1

local function secret_du_hall(m)
    if minuteur > 0 then
        minuteur = minuteur - 1
        if minuteur == 0 then frappes = 0 end
    end

    if m.action == ACT_GROUND_POUND_LAND and actionPrecedente ~= ACT_GROUND_POUND_LAND then
        local dx, dz = m.pos.x - SECRET_X, m.pos.z - SECRET_Z
        if dx * dx + dz * dz <= SECRET_RAYON * SECRET_RAYON then
            frappes = frappes + 1
            minuteur = DELAI_FRAPPES
            if frappes < NB_FRAPPES then
                son(m, SOUND_GENERAL_SHORT_STAR)
            else
                frappes = 0
                son(m, SOUND_MENU_COLLECT_SECRET)
                ouvrir_trappe(m, SECRET_X, SECRET_Z)          -- (cachot.lua : la trappe s'ouvre, Mario tombe)
            end
        else
            frappes = 0
        end
    end

    scintillement = scintillement + 1
    if scintillement >= 90 and etoiles_salle_secrete() < 1 then
        scintillement = 0
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE,
            SECRET_X + math.random(-120, 120), m.floorHeight + 20, SECRET_Z + math.random(-120, 120), nil)
    end
end

local function annoncer_bonbons(zone)
    if zone == 2 then
        djui_popup_create("Le grenier de Mamie Praline\nAttention au toboggan : si tu tombes, retour en haut !", 3)
        return
    end
    if zone == 3 then
        djui_popup_create("La cale de l'épave\nUn courant de chocolat remonte du fond...\nIl faudrait être bien plus lourd pour y descendre.", 4)
        return
    end
    local acte = gNetworkPlayers[0].currActNum
    if acte < 1 then acte = acteBonbons end
    acteBonbons = 0
    local flags = save_file_get_star_flags(fichier(), COURS_BONBONS - 1)
    local n = 0
    for b = 0, 6 do if a_le_bit(flags, b) then n = n + 1 end end
    local texte = "Les Collines Sucrées\n" .. n .. " / 7 étoiles"
    if acte >= 1 and acte <= 6 then
        texte = texte .. "\nMission : " .. NOMS_ETOILES[COURS_BONBONS][acte - 1]
    end
    djui_popup_create(texte, 3)
end

local function annoncer_salle(niv, zone)
    if niv == LEVEL_SALLE_SECRETE then
        annonce("Le cachot secret", COURSE_NONE, { ETOILE_CACHOT })
    elseif niv == LEVEL_BONBONS then
        annoncer_bonbons(zone)
    elseif niv == LEVEL_MINE then
        annoncer_mine(zone)
    elseif est_tableau(niv) ~= nil then
        local tb = est_tableau(niv)
        local bits = {}
        for b = tb.premier or 1, (tb.premier or 1) + (tb.nb or 3) - 1 do table.insert(bits, b) end
        annonce(tb.nom, tb.cours, bits)
    elseif niv == LEVEL_FONTAINE then
        annonce("La Fontaine aux étoiles", COURS_FONTAINE, { 1, 2, 3 })
    elseif niv == LEVEL_ANNEXES then
        local p = porte_vers(niv, zone)
        if zone == 1 then
            local trouvee = a_le_bit(save_file_get_star_flags(fichier(), COURSE_SA - 1), ETOILE_ARSENAL)
            annonce("L'Arsenal des Bob-ombs", COURSE_SA, { ETOILE_ARSENAL }, (not trouvee) and "Cinq caisses cachent un secret..." or nil)
        elseif zone == 4 then
            local trouvee = a_le_bit(save_file_get_star_flags(fichier(), COURSE_SA - 1), ETOILE_GROTTE)
            djui_popup_create("La route du château" .. ((not trouvee) and "\nLa rivière cache un secret..." or ""), 3)
        elseif zone == 5 then
            annonce("La grotte de la rivière", COURSE_SA, { ETOILE_GROTTE })
        elseif zone == 2 then
            if not salon_ouvert() then
                mod_storage_save("salon_voyageurs_" .. fichier(), "1")
                save_file_set_flags(SAVE_FLAG_FILE_EXISTS)
                djui_popup_create("Le Salon des Voyageurs\nTu as déverrouillé la porte du château !", 4)
            else
                djui_popup_create("Le Salon des Voyageurs", 2)
            end
        else
            djui_popup_create((p and p.nom or "Salle d'essai") .. "\n(salle vide : emplacement à valider)", 3)
        end
    elseif niv == LEVEL_GALERIE and SALLES[zone] ~= nil then
        local s = SALLES[zone]
        local texte = s.nom
        if s.etoile then
            local extra = nil
            if (zone == 6 or zone == 7) and not a_le_bit(save_file_get_star_flags(fichier(), COURSE_SA - 1), s.etoile) then
                extra = "Quelque chose de tout petit se cache ici..."
            end
            annonce(s.nom, COURSE_SA, { s.etoile }, extra)
            return
        else
            texte = texte .. "\n" .. etoiles_galerie() .. " / 3 étoiles des salles trouvées\n(la Tour, à droite du hall, en cache une autre)"
        end
        djui_popup_create(texte, 2)
    end
end

-- La fontaine de la cour : des étincelles dans le bassin, et un pilonnage dans l'eau mène au niveau.

local function fontaine(m)
    local dx, dz = m.pos.x - FONTAINE.x, m.pos.z - FONTAINE.z
    local dans_bassin = dx * dx + dz * dz <= FONTAINE.rayon * FONTAINE.rayon and m.pos.y < 100
    -- On entre dans le niveau par un pilonnage dans l'eau du bassin (ou en touchant le fond à la nage).
    local sous_eau = (m.action & ACT_GROUP_MASK) == ACT_GROUP_SUBMERGED
    local pilonnage = (m.action == ACT_GROUND_POUND_LAND and actionPrecedente ~= ACT_GROUND_POUND_LAND)
        or (sous_eau and actionPrecedente == ACT_GROUND_POUND)
        or (sous_eau and m.pos.y - m.floorHeight < 25)
    if dans_bassin and pilonnage and m.numStars < FONTAINE.etoiles then
        if delaiMessage == 0 then
            djui_popup_create(string.format("Le fond de la fontaine scintille...\nIl faut %d étoiles pour plonger.", FONTAINE.etoiles), 2)
            delaiMessage = 150
        end
        dans_bassin = false
    end
    if dans_bassin and pilonnage then
        plonger_dans(m, function() warp_to_warpnode(LEVEL_FONTAINE, 1, 0, 0x0A) end, 0x60, 0xA0, 0xFF)
        return
    end
    scintillement = scintillement + 1
    if scintillement >= 60 then
        scintillement = 0
        local a = math.random() * math.pi * 2
        local r = math.random(150, FONTAINE.rayon - 60)
        spawn_non_sync_object(id_bhvSparkleSpawn, E_MODEL_NONE,
            FONTAINE.x + r * math.cos(a), -20, FONTAINE.z + r * math.sin(a), nil)
    end
end

-- Le panneau au bout de la route (on lit le message en s'approchant)
local panneauLu = false
-- Arsenal : une caisse cassée par une Bob-omb (ou par un autre joueur) compte aussi comme un
-- secret trouvé. Le secret (bhvHiddenStarTrigger) est posé sous la caisse ; quand elle a disparu,
-- on l'amène sur Mario, qui le « touche » comme s'il était passé dessus.
local function caisses_arsenal(m)
    if framesDansZone < 30 then return end
    local t = obj_get_first_with_behavior_id(id_bhvHiddenStarTrigger)
    while t ~= nil do
        local suivant = obj_get_next_with_same_behavior_id(t)
        local caisse = obj_get_nearest_object_with_behavior_id(t, id_bhvBreakableBox)
        if caisse == nil or dist_between_objects(t, caisse) > 80 then
            t.oPosX, t.oPosY, t.oPosZ = m.pos.x, m.pos.y + 20, m.pos.z
        end
        t = suivant
    end
end

local function panneau_route(m)
    local d = (m.pos.x - 330) ^ 2 + (m.pos.z + 7300) ^ 2
    if d < 250 * 250 then
        if not panneauLu then
            local n = save_file_get_total_star_count(fichier(), COURSE_MIN - 1, COURSE_MAX - 1)
            if n >= (ETOILES_PORTAIL_ROUTE or 30) then
                djui_popup_create("LA GRAND-ROUTE\nPrenez le tunnel : Bourg-Champignon est au bout de la route !", 4)
            else
                djui_popup_create(string.format("LA GRAND-ROUTE\nLe tunnel s'ouvre à %d étoiles (vous en avez %d).", ETOILES_PORTAIL_ROUTE or 30, n), 4)
            end
            panneauLu = true
        end
    elseif d > 600 * 600 then
        panneauLu = false
    end
end

---------------------------------------------------------------------------
-- Easter egg : le couloir de Bowser (derrière la porte à 8 étoiles du hall). Dans le jeu, un mur
-- invisible coupe le couloir au-dessus de la trappe : on ne peut pas atteindre le tableau de Bowser
-- au fond. Ici, celui qui saute par-dessus la trappe (saut en longueur) passe à travers ce mur, et
-- le tableau du fond l'envoie directement au combat contre Bowser.
-- Le couloir suit la diagonale : u = (x + z) / √2 (le long, vers le hall), v = x - z (en travers).
---------------------------------------------------------------------------
local RAC2 = math.sqrt(2)
local COULOIR = {
    v0 = -1696, v1 = -682,           -- les deux murs du couloir (v = x - z)
    mur = -10270 / RAC2,             -- le mur invisible (x + z = -10270), au-dessus de la trappe
    fond = -13166 / RAC2,            -- le mur du fond, avec le tableau de Bowser
    sol = 717,
}
local tableauBowser = false

local function dans_couloir(m)
    local v = m.pos.x - m.pos.z
    return gNetworkPlayers[0].currLevelNum == LEVEL_CASTLE and gNetworkPlayers[0].currAreaIndex == 1
        and v > COULOIR.v0 and v < COULOIR.v1 and m.pos.y > COULOIR.sol - 150 and m.pos.y < COULOIR.sol + 900
end

-- Avant chaque pas de physique : si Mario (au-dessus du sol du couloir, pas tombé dans la trappe) va
-- traverser le mur invisible vers le tableau, on le pose de l'autre côté (sa vitesse ne change pas).
hook_event(HOOK_BEFORE_PHYS_STEP, function(m, typePas)
    if m.playerIndex ~= 0 or not dans_couloir(m) or m.pos.y < COULOIR.sol - 60 then return end
    local u = (m.pos.x + m.pos.z) / RAC2
    local du = (m.vel.x + m.vel.z) / RAC2
    if du < -1 and u > COULOIR.mur and u + du < COULOIR.mur + 70 then
        local saut = (COULOIR.mur - 70) - u
        m.pos.x = m.pos.x + saut / RAC2
        m.pos.z = m.pos.z + saut / RAC2
    end
end)

local function couloir_bowser(m)
    if not dans_couloir(m) then tableauBowser = false return end
    local u = (m.pos.x + m.pos.z) / RAC2
    if u < COULOIR.fond + 130 and not tableauBowser and m.pos.y < COULOIR.sol + 700 then
        tableauBowser = true
        son(m, SOUND_MENU_ENTER_HOLE)
        warp_to_level(LEVEL_BOWSER_1, 1, 0)
    end
end

-- Deux des cinq secrets du Glacier sont de petites missions. Leurs déclencheurs (bhvHiddenStarTrigger)
-- attendent sous le niveau (y = -3000) ; quand la mission est faite, on pose le bon sur Mario : il le
-- prend tout de suite (son, chiffre), comme un secret ordinaire.
--   - les trois Bullies des glaces de l'arène (au bord ouest) sont tous tombés dans le vide ;
--   - le petit pingouin est posé dans sa maison (plateau sud-ouest).
bulliesVus = false
local MAISON_PINGOUIN = { -1660, -1340, 2140, 2410 }     -- x0, x1, z0, z1 (l'intérieur)
local function declencheur_cache(cote)
    local o = obj_get_first_with_behavior_id(id_bhvHiddenStarTrigger)
    while o ~= nil do
        if o.oPosY < -2000 and ((cote < 0 and o.oPosX < -2500) or (cote > 0 and o.oPosX > -2500)) then return o end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return nil
end
local function poser_sur_mario(o, m)
    o.oPosX, o.oPosY, o.oPosZ = m.pos.x, m.pos.y + 40, m.pos.z
end
function glacier_secrets(m)
    -- les Bullies : on attend de les avoir vus (le niveau est chargé), puis qu'il n'en reste aucun
    local nb = obj_count_objects_with_behavior_id(id_bhvSmallChillBully)
    if nb > 0 then bulliesVus = true end
    if bulliesVus and nb == 0 then
        local o = declencheur_cache(-1)
        if o ~= nil then poser_sur_mario(o, m) end
    end
    -- le pingouin : posé (pas tenu) dans sa maison
    local p = obj_get_first_with_behavior_id(id_bhvSmallPenguin)
    if p ~= nil and p.oHeldState == HELD_FREE and p.oPosY < 200
        and p.oPosX > MAISON_PINGOUIN[1] and p.oPosX < MAISON_PINGOUIN[2]
        and p.oPosZ > MAISON_PINGOUIN[3] and p.oPosZ < MAISON_PINGOUIN[4] then
        local o = declencheur_cache(1)
        if o ~= nil then poser_sur_mario(o, m) end
    end
end

local function mario_update(m)
    if m.playerIndex ~= 0 then return end
    if delaiMessage > 0 then delaiMessage = delaiMessage - 1 end
    if plongeon_update(m) then return end

    local niv, zone = niveau_actuel()
    if niv ~= dernierNiveau or zone ~= derniereZone then
        dernierNiveau, derniereZone = niv, zone
        framesDansZone = 0
        verifPortes = 0
        ouverture = nil
        annoncer_salle(niv, zone)
    end
    -- Sortie par une porte après un changement de lieu (les warps de DynOS n'appellent pas
    -- HOOK_ON_WARP : on vérifie donc aussi ici).
    apres_warp(niv, zone)

    if niv == LEVEL_GALERIE and zone == 1 then
        tableaux(m)
    end

    if ouverture ~= nil then
        if porte_de(ouverture.obj) == ouverture.porte then
            animer_ouverture(m)
            actionPrecedente = m.action
            return
        end
        ouverture = nil
    end

    -- (Re)pose les nouvelles portes si besoin (au chargement et toutes les secondes).
    if verifPortes <= 0 then
        poser_portes()
        verifPortes = 30
        -- un fichier de sauvegarde vide (effacé dans le menu) : le Salon redevient fermé
        if fichier_vide() and salon_ouvert() then mod_storage_save("salon_voyageurs_" .. fichier(), "0") end
    end
    verifPortes = verifPortes - 1

    framesDansZone = framesDansZone + 1
    if niv == LEVEL_ANNEXES and zone == 4 then
        panneau_route(m)
    elseif niv == LEVEL_ANNEXES and zone == 1 then
        caisses_arsenal(m)
    end

    -- Les Bullies des glaces meurent sous une hauteur fixe, pensée pour leur niveau d'origine
    -- (1030) : dans le Glacier, le sol est à 0, on baisse ce seuil le temps d'y être.
    if niv == LEVEL_GLACIER then
        gBehaviorValues.ChillBullyDeathPosY = -1500
        glacier_secrets(m)
    else
        bulliesVus = false
        gBehaviorValues.ChillBullyDeathPosY = SEUIL_BULLY_GLACE
    end

    if verifPortes == 29 then
        CLES_NIVEAU.bonbons, CLES_NIVEAU.galerie, CLES_NIVEAU.mine = LEVEL_BONBONS, LEVEL_GALERIE, LEVEL_MINE
        poser_gaufrettes(niv, zone)
    end
    position_etoile_bully(niv == LEVEL_BONBONS)
    if niv == LEVEL_MINE then
        mine_par_image(m, zone)
    else
        etoile100Mine, murSaute, fouBattu = false, false, false
    end
    if niv == LEVEL_BONBONS then
        gelees(m, actionPrecedente)
        cent_pieces(m)
        if zone == 1 then panneaux_bonbons(m) end
        if zone == 2 then toboggan(m) end
        if zone == 3 then cale_epave(m) end
    else
        etoile100Posee = false
    end

    if dans_le_hall() then
        secret_du_hall(m)
        couloir_bowser(m)
    elseif niv == LEVEL_CASTLE_COURTYARD then
        fontaine(m)
    end

    actionPrecedente = m.action
end

hook_event(HOOK_MARIO_UPDATE, mario_update)

---------------------------------------------------------------------------
-- Commandes de test
---------------------------------------------------------------------------

local function commande_secret(msg)
    local m = gMarioStates[0]
    if msg == "pos" then
        local niv, zone = niveau_actuel()
        djui_chat_message_create(string.format("Niveau %d, zone %d : X=%d  Y=%d  Z=%d  angle=%d",
            niv, zone, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z),
            math.floor((m.faceAngle.y % 65536) * 360 / 65536)))
        return true
    elseif msg == "go" then
        warp_to_level(LEVEL_SALLE_SECRETE, 1, 0)
        return true
    end
    djui_chat_message_create("Utilisation : /secret pos  ou  /secret go")
    return true
end

local function commande_aile(msg)
    local n = tonumber(msg)
    if n == nil or SALLES[n] == nil then
        djui_chat_message_create("Utilisation : /aile 1 à 7  (1 galerie, 2 cuisine géante, 3 bibliothèque géante, 4 labyrinthe, 5 tour, 6 cuisine, 7 bibliothèque)")
        return true
    end
    warp_to_warpnode(LEVEL_GALERIE, n, 0, 0x09)
    return true
end

hook_chat_command("secret", "[pos|go] Position de Mario, ou aller à la salle secrète", commande_secret)
hook_chat_command("aile", "[1-7] Aller dans une salle de la nouvelle aile", commande_aile)

hook_chat_command("niveau", "[iles|glacier|bonbons|mine|fontaine] Aller dans un des nouveaux niveaux", function(msg)
    for _, tb in ipairs(TABLEAUX) do
        if msg == tb.cle then
            entrer_tableau(tb)
            return true
        end
    end
    if msg == "fontaine" then
        warp_to_warpnode(LEVEL_FONTAINE, 1, 0, 0x0A)
        return true
    end
    djui_chat_message_create("Utilisation : /niveau iles, glacier, bonbons, mine ou fontaine")
    return true
end)

-- Aller devant une des nouvelles portes du château (pour vérifier leur emplacement).
hook_chat_command("porte", "[galerie|tour|arsenal|route|salon|essai3] Aller devant une des nouvelles portes du château", function(msg)
    for _, p in ipairs(PORTES) do
        if msg == p.cle then
            retour = p
            warp_to_warpnode(p.niveau, p.zone, 0, NOEUD_ARRIVEE[p.niveau][p.zone])
            return true
        end
    end
    djui_chat_message_create("Utilisation : /porte galerie, tour, arsenal, route, salon ou essai3")
    return true
end)

-- /etage : aller à un étage du château (sous-sol, rez-de-chaussée, 1er, 2e), ou monter / descendre
-- d'un étage. Mario arrive au milieu de l'étage.
local ETAGES = {
    [-1] = { nom = "le sous-sol",        zone = 3, x = 0,     y = -1177, z = 0 },
    [0]  = { nom = "le rez-de-chaussée", zone = 1 },
    [1]  = { nom = "le 1er étage",       zone = 2, x = 0,     y = 1203,  z = 1000 },
    [2]  = { nom = "le 2e étage",        zone = 2, x = -1000, y = 2970,  z = 4250 },
}
local NOMS_ETAGES = { ["sous-sol"] = -1, ["-1"] = -1, ["rdc"] = 0, ["0"] = 0, ["1"] = 1, ["2"] = 2 }
local etageCible = nil
local etageAttente = 0

local function etage_actuel()
    local niv, zone = niveau_actuel()
    if niv ~= LEVEL_CASTLE then return 0 end
    if zone == 3 then return -1 end
    if zone == 2 then return gMarioStates[0].pos.y > 2500 and 2 or 1 end
    return 0
end

hook_chat_command("etage", "[haut|bas|sous-sol|rdc|1|2] Aller à un étage du château", function(msg)
    local cible = NOMS_ETAGES[msg]
    if msg == "haut" then cible = math.min(2, etage_actuel() + 1) end
    if msg == "bas" then cible = math.max(-1, etage_actuel() - 1) end
    if cible == nil then
        djui_chat_message_create("Utilisation : /etage haut, bas, sous-sol, rdc, 1 ou 2")
        return true
    end
    local e = ETAGES[cible]
    local niv, zone = niveau_actuel()
    if e.x == nil then
        warp_to_level(LEVEL_CASTLE, 1, 0)
    elseif niv == LEVEL_CASTLE and zone == e.zone then
        etageCible = e; etageAttente = 0          -- même zone : pas besoin de warp
    else
        warp_to_warpnode(LEVEL_CASTLE, e.zone, 0, 0x00)
        etageCible = e; etageAttente = 5          -- on laisse le warp finir avant de placer Mario
    end
    djui_chat_message_create("En route pour " .. e.nom .. ".")
    return true
end)

-- Une fois dans la bonne zone du château, on pose Mario au milieu de l'étage demandé.
hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 or etageCible == nil then return end
    local np = gNetworkPlayers[0]
    if np.currLevelNum == LEVEL_CASTLE and np.currAreaIndex == etageCible.zone and (m.action & ACT_GROUP_MASK) ~= ACT_GROUP_CUTSCENE then
        if etageAttente > 0 then etageAttente = etageAttente - 1; return end
        m.pos.x, m.pos.y, m.pos.z = etageCible.x, etageCible.y, etageCible.z
        vec3f_set(m.vel, 0, 0, 0)
        m.forwardVel = 0
        set_mario_action(m, ACT_IDLE, 0)
        reset_camera(m.area.camera)
        etageCible = nil
    end
end)
