local Config = elib.require('client.config')

local LEADERBOARD_MODEL = `mp_m_freemode_01`
local LEADERBOARD_ANIM_DICT = 'amb@world_human_cheering@male_a'
local LEADERBOARD_ANIM_NAME = 'base'
local GAMER_TAG_DISTANCE = 20
local LOAD_TIMEOUT = 5000

local PROP_MAPPING = {
    { key = 'hats', index = 0 },
    { key = 'glasses', index = 1 },
    { key = 'ears', index = 2 },
    { key = 'watches', index = 6 },
    { key = 'bracelets', index = 7 },
}

local inZone = false
local leaderboardData = { kills = {}, deaths = {} }
local leaderboardPeds = {}
local invisiblePeds = {}
local gamerTags = {}

---@param model integer
---@return boolean
local function loadModel(model)
    if HasModelLoaded(model) then return true end
    RequestModel(model)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(10)
    end
    return HasModelLoaded(model)
end

---@param dict string
---@return boolean
local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return true end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(10)
    end
    return HasAnimDictLoaded(dict)
end

---@param ped integer
local function configurePed(ped)
    SetEntityInvincible(ped, true)
    SetEntityCanBeDamaged(ped, false)
    SetPedCanRagdoll(ped, false)
    SetPedCanBeTargetted(ped, false)
    SetPedCanBeDraggedOut(ped, false)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 17, true)
    SetPedCombatAttributes(ped, 46, true)
    SetPedCombatAttributes(ped, 5, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
end

---@param coords vector4
---@return integer ped
local function createVisiblePed(coords)
    local ped = CreatePed(4, LEADERBOARD_MODEL, coords.x, coords.y, coords.z - 1.0, coords.w, false, true)
    configurePed(ped)
    TaskPlayAnim(ped, LEADERBOARD_ANIM_DICT, LEADERBOARD_ANIM_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
    return ped
end

---@param coords vector4
---@return integer ped
local function createInvisiblePed(coords)
    local ped = CreatePed(4, LEADERBOARD_MODEL, coords.x, coords.y, coords.z - 2.0, coords.w, false, true)
    configurePed(ped)
    SetEntityAlpha(ped, 0, false)
    SetEntityCollision(ped, false, false)
    return ped
end

---@param ped integer
---@param name string
---@param stat string
---@param type string
local function createGamerTag(ped, name, stat, type)
    if not DoesEntityExist(ped) then return end
    gamerTags[type] = CreateFakeMpGamerTag(ped, name .. '\n' .. stat, false, false, '', 0)
    SetMpGamerTagsVisibleDistance(GAMER_TAG_DISTANCE)
end

---@param entity integer
local function safeDeleteEntity(entity)
    if DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

---@return nil
local function cleanupLeaderboard()
    for _, ped in pairs(leaderboardPeds) do
        safeDeleteEntity(ped)
    end
    leaderboardPeds = {}

    for _, ped in pairs(invisiblePeds) do
        safeDeleteEntity(ped)
    end
    invisiblePeds = {}

    for _, tag in pairs(gamerTags) do
        if tag then RemoveMpGamerTag(tag) end
    end
    gamerTags = {}
end

---@param appearance table
---@param ped integer
local function applyAppearanceToPed(appearance, ped)
    if not appearance or not ped then return end

    if appearance.hair then
        SetPedHeadBlendData(ped, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        SetPedComponentVariation(ped, 2, appearance.hair.style, 0, 0)
        SetPedHairColor(ped, appearance.hair.color, appearance.hair.highlights)
    end

    if appearance.body then
        SetPedComponentVariation(ped, 3, appearance.body.torso, 0, 0)
        SetPedComponentVariation(ped, 4, appearance.body.legs, 0, 0)
        SetPedComponentVariation(ped, 5, appearance.body.bags, 0, 0)
        SetPedComponentVariation(ped, 6, appearance.body.shoes, 0, 0)
        SetPedComponentVariation(ped, 7, appearance.body.accessories, 0, 0)
        SetPedComponentVariation(ped, 8, appearance.body.undershirt, 0, 0)
        SetPedComponentVariation(ped, 9, appearance.body.bodyArmor, 0, 0)
        SetPedComponentVariation(ped, 10, appearance.body.decals, 0, 0)
        SetPedComponentVariation(ped, 11, appearance.body.tops, 0, 0)
    end

    if not appearance.props then return end

    for i = 1, #PROP_MAPPING do
        local prop = PROP_MAPPING[i]
        local value = appearance.props[prop.key]
        if value and value >= 0 then
            SetPedPropIndex(ped, prop.index, value, 0, true)
        else
            ClearPedProp(ped, prop.index)
        end
    end
end

---@param type string
---@param playerData table
---@return string
local function formatStatDisplay(type, playerData)
    if type == 'kills' then
        return playerData.kills .. ' KILLS'
    end
    return playerData.deaths .. ' DEATHS'
end

---@return nil
local function createLeaderboard()
    cleanupLeaderboard()
    if not inZone then return end
    ---@diagnostic disable-next-line: param-type-mismatch
    if not loadModel(LEADERBOARD_MODEL) then return end
    if not loadAnimDict(LEADERBOARD_ANIM_DICT) then return end

    CreateThread(function()
        for type, config in pairs(Config.Leaderboard) do
            if not inZone then return end

            local topPlayer = leaderboardData[type] and leaderboardData[type][1]
            if not topPlayer then goto continue end

            local ped = createVisiblePed(config.coords)
            local invisPed = createInvisiblePed(config.coords)

            leaderboardPeds[type] = ped
            invisiblePeds[type] = invisPed

            createGamerTag(invisPed, topPlayer.name, formatStatDisplay(type, topPlayer), type)

            local appearanceData = lib.callback.await('pocus_framework:server:requestAppearance', false, topPlayer.license)

            if inZone and DoesEntityExist(ped) and appearanceData then
                Wait(100)
                if inZone and DoesEntityExist(ped) then
                    applyAppearanceToPed(appearanceData, ped)
                end
            end

            Wait(50)
            ::continue::
        end
    end)
end

---@return nil
local function onLeaderboardsUpdated()
    local data = GlobalState.leaderboards
    if not data then return end

    leaderboardData = data
    if inZone then
        createLeaderboard()
    end
end

AddStateBagChangeHandler('leaderboards', '', onLeaderboardsUpdated)

AddEventHandler('pocus_framework:client:zoneEntered', function()
    inZone = true
    SetTimeout(0, onLeaderboardsUpdated)
end)

AddEventHandler('pocus_framework:client:zoneExited', function()
    inZone = false
    cleanupLeaderboard()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= cache.resource then return end
    cleanupLeaderboard()
end)

CreateThread(function()
    ---@diagnostic disable-next-line: param-type-mismatch
    loadModel(LEADERBOARD_MODEL)
    loadAnimDict(LEADERBOARD_ANIM_DICT)
end)
