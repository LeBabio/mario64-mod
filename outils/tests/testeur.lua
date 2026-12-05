-- name: Testeur automatique
-- description: Parcourt toutes les portes du mod Chateau Secret et journalise le resultat.

LEVEL_SALLE_SECRETE = 50
LEVEL_GALERIE = 51
LEVEL_ILES = 52
LEVEL_GLACIER = 53
LEVEL_FONTAINE = 54
LEVEL_ANNEXES = 55

local function log(msg)
    print("TEST: " .. msg)
end

local function capture(nom)
    print("CAPTURE " .. nom)
end

local function niv()
    local np = gNetworkPlayers[0]
    return np.currLevelNum, np.currAreaIndex
end

-- Cherche une porte : dans le chateau par position, ailleurs par numero de noeud.
local function trouver_porte(noeud, px, pz)
    local o = obj_get_first_with_behavior_id(id_bhvDoorWarp)
    while o ~= nil do
        if px ~= nil then
            if math.abs(o.oPosX - px) < 3 and math.abs(o.oPosZ - pz) < 3 then return o end
        elseif o.oBehParams2ndByte == noeud then
            return o
        end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return nil
end

local marche = nil   -- { yaw = ... } pendant qu'on avance vers une porte

local function aller_vers(o)
    local m = gMarioStates[0]
    local yaw = o.oFaceAngleYaw
    local fx, fz = sins(yaw), coss(yaw)
    local cx, cz = o.oPosX, o.oPosZ   -- le modele de porte est centre sur son origine
    -- Choisit le cote de la porte le plus proche du centre de la salle (pas le couloir).
    local l = niv()
    local rx, rz = 0, -1000
    if l == LEVEL_CASTLE then rx, rz = -1024, 717 end
    local meilleur, dmin = nil, 1e9
    for _, s in ipairs({ 1, -1 }) do
        local x, z = cx + s * 260 * fx, cz + s * 260 * fz
        local h = find_floor_height(x, o.oPosY + 100, z)
        local d = (x - rx) ^ 2 + (z - rz) ^ 2
        if h > -10000 and math.abs(h - o.oPosY) < 60 and d < dmin then meilleur, dmin = { x = x, z = z, y = h }, d end
    end
    if meilleur == nil then
        log("ERREUR aucun sol devant la porte " .. o.oBehParams2ndByte)
        return false
    end
    m.pos.x, m.pos.y, m.pos.z = meilleur.x, meilleur.y, meilleur.z
    vec3f_set(m.vel, 0, 0, 0)
    marche = { yaw = atan2s(cz - meilleur.z, cx - meilleur.x) }
    m.faceAngle.y = marche.yaw
    set_mario_action(m, ACT_IDLE, 0)
    return true
end

local etapes = {}
local etape, timer = 1, 0
local attente = nil      -- function() -> true quand l'etape est validee
local delai_max = 0

local function ajouter(nom, action, condition, limite)
    table.insert(etapes, { nom = nom, action = action, condition = condition, limite = limite or 600 })
end

local function dans(level, area)
    return function() local l, a = niv(); return l == level and (area == nil or a == area) end
end

local function pres_de(px, pz, rayon, level, area)
    return function()
        local m = gMarioStates[0]
        local l, a = niv()
        return l == (level or LEVEL_CASTLE) and a == (area or 1) and math.abs(m.pos.x - px) < rayon and math.abs(m.pos.z - pz) < rayon
    end
end

local function porte_noeud(n) return function() local o = trouver_porte(n); if o then return aller_vers(o) end log("ERREUR porte " .. n .. " introuvable"); return false end end
local function porte_pos(x, z) return function() local o = trouver_porte(nil, x, z); if o then return aller_vers(o) end log("ERREUR porte du hall introuvable"); return false end end
local function reste_ici() local l, a = niv(); return function() local l2, a2 = niv(); return false end end

ajouter("aller au hall", function() warp_to_level(LEVEL_CASTLE, 1, 0); return true end, dans(LEVEL_CASTLE, 1))
ajouter("verrou Tour (0 etoile)", porte_pos(58, 937), nil, 240)        -- doit rester dans le hall
ajouter("porte Galerie", porte_pos(-2106, 936), dans(LEVEL_GALERIE, 1))
ajouter("verrou lave (0 etoile)", porte_noeud(0x0B), nil, 240)
ajouter("donner 20 etoiles", function() return true end, function() return true end, 5)
ajouter("galerie -> lave", porte_noeud(0x0B), dans(LEVEL_GALERIE, 2))
ajouter("lave -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> arene", porte_noeud(0x0C), dans(LEVEL_GALERIE, 3))
ajouter("arene -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> labyrinthe", porte_noeud(0x0D), dans(LEVEL_GALERIE, 4))
ajouter("labyrinthe -> galerie", porte_noeud(0x0A), dans(LEVEL_GALERIE, 1))
ajouter("galerie -> hall", porte_noeud(0x0A), dans(LEVEL_CASTLE, 1))
ajouter("retour devant porte Galerie", function() return true end, pres_de(-1894, 724, 60), 200)
ajouter("hall -> Tour", porte_pos(58, 937), dans(LEVEL_GALERIE, 5))
ajouter("Tour -> hall", porte_noeud(0x0A), dans(LEVEL_CASTLE, 1))
ajouter("retour devant porte Tour", function() return true end, pres_de(-154, 725, 60), 200)
for i, nom in ipairs({ "galerie", "lave", "arene", "labyrinthe", "tour" }) do
    ajouter("visite " .. nom, function() warp_to_warpnode(LEVEL_GALERIE, i, 0, 0x09); return true end, dans(LEVEL_GALERIE, i))
end
ajouter("salle secrete", function() warp_to_level(LEVEL_SALLE_SECRETE, 1, 0); return true end, function() return gNetworkPlayers[0].currLevelNum == LEVEL_SALLE_SECRETE end)

-- Les tableaux de la Grande Galerie et les nouveaux niveaux
local function placer(x, y, z, yaw, action)
    local m = gMarioStates[0]
    m.pos.x, m.pos.y, m.pos.z = x, y, z
    vec3f_set(m.vel, 0, 0, 0)
    m.forwardVel = 0
    m.faceAngle.y = yaw or m.faceAngle.y
    set_mario_action(m, action or ACT_FREEFALL, 0)
    return true
end
local function devant_galerie(x, z)
    return function()
        local m = gMarioStates[0]
        local l, a = niv()
        return l == LEVEL_GALERIE and a == 1 and math.abs(m.pos.x - x) < 200 and math.abs(m.pos.z - z) < 200
    end
end
local function bit_etoile(cours, bit)
    return function() return save_file_get_star_flags(get_current_save_file_num() - 1, cours - 1) & (1 << bit) ~= 0 end
end
local function blocs_visibles()
    local n, o = 0, obj_get_first_with_behavior_id(id_bhvHiddenObject)
    while o ~= nil do
        if o.oAction > 0 then n = n + 1 end
        o = obj_get_next_with_same_behavior_id(o)
    end
    return n
end

ajouter("galerie (tableaux)", function() warp_to_warpnode(LEVEL_GALERIE, 1, 0, 0x09); return true end, dans(LEVEL_GALERIE, 1))
ajouter("vue des tableaux", function() return placer(0, 0, 300, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("saut dans le tableau des Iles", function() return placer(-860, 260, -750, 0xC000) end, dans(LEVEL_ILES, 1))
ajouter("vue Iles : depart", function() return placer(0, 0, 450, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("vue Iles : sommet", function() return placer(1400, 400, -1700, 0xA000, ACT_IDLE) end, nil, 60)
ajouter("interrupteur violet", function() return placer(-2000, 150, 300, 0x8000) end, function() return blocs_visibles() >= 4 end, 200)
ajouter("vue escalier cache", function() return placer(-2000, 0, -400, 0x8000, ACT_IDLE) end, nil, 40)
ajouter("etoile du sommet -> retour devant le tableau", function() return placer(-400, 1700, -4350, 0) end,
    devant_galerie(-650, -750), 900)
ajouter("etoile n1 des Iles enregistree", function() return true end, bit_etoile(COURSE_VCUTM, 1), 30)
ajouter("saut dans le tableau du Glacier", function() return placer(860, 260, -750, 0x4000) end, dans(LEVEL_GLACIER, 1))
ajouter("vue Glacier : depart", function() return placer(0, 0, 2100, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("vue Glacier : lac", function() return placer(-1250, 0, 400, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("chute du bord : pas de mort immediate", function() return placer(-1500, 0, 2560, 0, ACT_FREEFALL) end,
    function() local m = gMarioStates[0]; return gNetworkPlayers[0].currLevelNum == LEVEL_GLACIER and m.pos.y < -1200 end, 300)
ajouter("chute dans la crevasse -> retour devant le tableau", function() return placer(1350, -500, 1250, 0) end,
    devant_galerie(650, -750), 900)

-- Annexes (Arsenal, salles d'essai, route) : on entre par la porte du chateau, on ressort devant elle.
local ESSAIS = {  -- { niveau, zone, x et z de l'objet porte, x et z ou Mario ressort }
    { LEVEL_CASTLE, 1, -4200, -1464, -4200, -1164 },
    { LEVEL_CASTLE, 2, -2553, 2483, -2293, 2333 },
    { LEVEL_CASTLE, 3, 900, 134, 900, -166 },
    { LEVEL_CASTLE_COURTYARD, 1, 0, -3819, 0, -3519 },
}
for i, e in ipairs(ESSAIS) do
    ajouter("aller vers annexe " .. i, function()
        warp_to_level(e[1], e[2], 0); return true end, dans(e[1], e[2]))
    ajouter("porte annexe " .. i, porte_pos(e[3], e[4]), dans(LEVEL_ANNEXES, i))
    ajouter("annexe " .. i .. " -> chateau", porte_noeud(0x0A), dans(e[1], e[2]))
    ajouter("retour devant porte annexe " .. i, function() return true end, pres_de(e[5], e[6], 60, e[1], e[2]), 200)
end

-- La fontaine de la cour : pilonnage dans le bassin, etoile de la vasque, retour dans la cour.
ajouter("aller dans la cour", function() warp_to_level(LEVEL_CASTLE_COURTYARD, 1, 0); return true end, dans(LEVEL_CASTLE_COURTYARD, 1))
ajouter("pilonnage dans la fontaine", function() return placer(0, 400, -1400, 0, ACT_GROUND_POUND) end, dans(LEVEL_FONTAINE, 1), 900)
ajouter("vue fontaine", function() return placer(0, 0, 2700, 0x8000, ACT_IDLE) end, nil, 60)
ajouter("etoile de la vasque -> cour", function() return placer(0, 1500, 0, 0) end, dans(LEVEL_CASTLE_COURTYARD, 1), 900)
ajouter("etoile n1 de la fontaine enregistree", function() return true end, bit_etoile(COURSE_WMOTR, 1), 30)

local suiviL, suiviA, frame = -1, -1, 0
hook_event(HOOK_ON_WARP, function(t, l, a, n, arg) log(string.format("  (warp type=%d niveau=%d zone=%d noeud=0x%X arg=%d)", t, l, a, n, arg)) end)
hook_event(HOOK_BEFORE_WARP, function(l, a, n, arg) log(string.format("  (avant warp vers niveau=%d zone=%d noeud=0x%X arg=%d)", l, a, n, arg)); return nil end)

local etoilesDonnees = false
local debut = 0

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    frame = frame + 1
    local l0, a0 = niv()
    if l0 ~= suiviL or a0 ~= suiviA then
        log(string.format("  [frame %d] niveau %d zone %d  X=%d Y=%d Z=%d action=0x%X", frame, l0, a0, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        suiviL, suiviA = l0, a0
    end
    debut = debut + 1
    if debut < 150 then return end
    if etoilesDonnees then m.numStars = 20 end

    -- Marche automatique vers la porte visee
    if marche ~= nil then
        if m.action == ACT_IDLE or m.action == ACT_WALKING or m.action == ACT_DECELERATING or m.action == ACT_BRAKING then
            m.faceAngle.y = marche.yaw
            if m.action ~= ACT_WALKING then set_mario_action(m, ACT_WALKING, 0) end
            m.forwardVel = 14
        end
        if frame % 8 == 0 then
            local u = m.usedObj
            log(string.format("    marche X=%d Y=%d Z=%d action=0x%X used=%s inter=0x%X", math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action,
                u and string.format("bp2=0x%X it=0x%X", u.oBehParams2ndByte, u.oInteractType) or "nil", m.interactObj and m.interactObj.oInteractType or 0))
        end
    end

    timer = timer + 1
    if timer == -40 then capture(string.format("%02d", etape - 1)) end
    if etape > #etapes then
        if timer == -30 then log("FIN") end
        return
    end
    local e = etapes[etape]

    if timer == 1 then
        log(string.format("ETAPE %d : %s", etape, e.nom))
        if e.nom == "donner 20 etoiles" then etoilesDonnees = true end
        if not e.action() then log("ECHEC (action) " .. e.nom); etape = etape + 1; timer = 0; marche = nil end
        return
    end

    if timer < 20 then return end
    local ok = e.condition ~= nil and e.condition()
    if ok then
        marche = nil
        local l, a = niv()
        log(string.format("OK %s  (niveau %d zone %d, X=%d Y=%d Z=%d, action=0x%X)", e.nom, l, a, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        etape = etape + 1
        timer = -90
    elseif timer > e.limite then
        marche = nil
        local l, a = niv()
        if e.condition == nil then
            log(string.format("OK %s : bloque comme prevu (niveau %d zone %d)", e.nom, l, a))
        else
            log(string.format("ECHEC %s  (niveau %d zone %d, X=%d Y=%d Z=%d, action=0x%X)", e.nom, l, a, math.floor(m.pos.x), math.floor(m.pos.y), math.floor(m.pos.z), m.action))
        end
        etape = etape + 1
        timer = -90
    end

end)
