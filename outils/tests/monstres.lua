-- name: Verif monstres
-- description: Visite chaque lieu du mod Chateau Secret et vérifie que les ennemis apparaissent sur un sol (pas dans le vide, pas dans un mur) et y restent.

local LIEUX = {  -- { niveau, zone, noeud d'arrivée, nom }
    { 51, 1, 0x09, "galerie" }, { 51, 2, 0x09, "lave" }, { 51, 3, 0x09, "arene" }, { 51, 4, 0x09, "labyrinthe" },
    { 51, 5, 0x09, "tour" }, { 52, 1, 0x0A, "iles" }, { 53, 1, 0x0A, "glacier" }, { 54, 1, 0x0A, "fontaine" },
    { 55, 1, 0x09, "arsenal" }, { 55, 4, 0x09, "route" }, { 55, 5, 0x0A, "grotte" }, { 56, 1, 0x0A, "bonbons" },
    { 57, 1, 0x0A, "mine (carreau)" }, { 57, 2, 0x21, "mine (galeries)" },
}
local ENNEMIS = {
    bhvGoomba = true, bhvBobomb = true, bhvFlyGuy = true, bhvCirclingAmp = true, bhvSmallBully = true, bhvBigBully = true,
    bhvMrBlizzard = true, bhvSmallPenguin = true, bhvTweester = true, bhvSpindrift = true, bhvBub = true, bhvChuckya = true,
    bhvKoopa = true, bhvMontyMole = true, bhvSkeeter = true, bhvSmallChillBully = true, bhvChillBully = true,
    bhvBobombBuddy = true, bhvHomingAmp = true, bhvScuttlebug = true, bhvSnufit = true, bhvMoneybag = true, bhvSwoop = true, bhvSmallWhomp = true, bhvWhompKingBoss = true,
}

local function s(v) return math.floor(v) end
local i, t, suivis = 0, 0, nil
local function log(m) print("MONSTRES: " .. m) end

local function relever()
    local liste = {}
    for l = 0, NUM_OBJ_LISTS - 1 do
        local o = obj_get_first(l)
        while o ~= nil do
            local nom = get_behavior_name_from_id(get_id_from_behavior(o.behavior))
            if ENNEMIS[nom] then table.insert(liste, { o = o, nom = nom, x = o.oPosX, y = o.oPosY, z = o.oPosZ }) end
            o = obj_get_next(o)
        end
    end
    return liste
end

hook_event(HOOK_MARIO_UPDATE, function(m)
    if m.playerIndex ~= 0 then return end
    t = t + 1
    -- Mario reste à l'abri, invincible, pendant le relevé
    m.invincTimer = 30
    if i == 0 then if t > 150 then i, t = 1, 0 end return end
    local L = LIEUX[i]
    if L == nil then if t == 30 then log("FIN") end return end
    local np = gNetworkPlayers[0]
    if t == 1 then warp_to_warpnode(L[1], L[2], 0, L[3]) return end
    if np.currLevelNum ~= L[1] or np.currAreaIndex ~= L[2] then
        if t > 600 then log("ECHEC arrivee " .. L[4]); i, t = i + 1, 0 end
        return
    end
    if suivis == nil then t = 2; suivis = relever(); log(string.format("%s : %d ennemis", L[4], #suivis)) return end
    if t == 300 then
        for _, e in ipairs(suivis) do
            local sol = find_floor_height(e.x, e.y + 100, e.z)
            local o = e.o
            local vivant = o.activeFlags ~= 0
            local fx, fy, fz = o.oPosX, o.oPosY, o.oPosZ
            local alerte = ""
            if sol < -10000 then alerte = alerte .. " PAS-DE-SOL" end
            if e.nom ~= "bhvFlyGuy" and e.nom ~= "bhvCirclingAmp" and e.nom ~= "bhvHomingAmp" and e.nom ~= "bhvBub" and sol > -10000 and e.y - sol > 150 then
                alerte = alerte .. string.format(" EN-L-AIR(%d)", s(e.y - sol))
            end
            if not vivant then alerte = alerte .. " DISPARU"
            else
                local sol2 = find_floor_height(fx, fy + 100, fz)
                if fy < e.y - 400 then alerte = alerte .. string.format(" TOMBE(%d)", s(fy - e.y)) end
                if sol2 < -10000 then alerte = alerte .. " SORTI-DU-SOL" end
            end
            log(string.format("  %-16s (%d, %d, %d) sol=%d -> (%d, %d, %d)%s", e.nom, s(e.x), s(e.y), s(e.z), s(sol), s(fx), s(fy), s(fz), alerte))
        end
        suivis = nil
        i, t = i + 1, 0
    end
end)
