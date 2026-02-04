local Config = lib.require('client.config')

local InZone = false
local leaderboardData = {
    kills = {},
    deaths = {},
}

local leaderboardPeds = {}
local leaderboardInvisiblePeds = {}

local LEADERBOARD_MODEL = `mp_m_freemode_01`
local LEADERBOARD_ANIM_DICT = 'amb@world_human_cheering@male_a'
local LEADERBOARD_ANIM_NAME = 'base'

local function ensureModelLoaded(model)
    if HasModelLoaded(model) then return true end
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(10)
    end
    return HasModelLoaded(model)
end

local function ensureAnimDictLoaded(animDict)
    if HasAnimDictLoaded(animDict) then return true end
    RequestAnimDict(animDict)
    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(animDict) and GetGameTimer() < timeout do
        Wait(10)
    end
    return HasAnimDictLoaded(animDict)
end

local function createLeaderboardPed(coords, heading, model, animDict, animName)
    local ped = CreatePed(4, model, coords.x, coords.y, coords.z - 1.0, heading,
        false,
        true)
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

    if animDict and animName then
        TaskPlayAnim(ped, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false,
            false)
    end

    local invisiblePed = CreatePed(4, model, coords.x, coords.y, coords.z - 2.0,
        heading,
        false,
        true)
    SetEntityInvincible(invisiblePed, true)
    SetEntityCanBeDamaged(invisiblePed, false)
    SetPedCanRagdoll(invisiblePed, false)
    SetPedCanBeTargetted(invisiblePed, false)
    SetPedCanBeDraggedOut(invisiblePed, false)
    SetPedFleeAttributes(invisiblePed, 0, false)
    SetPedCombatAttributes(invisiblePed, 17, true)
    SetPedCombatAttributes(invisiblePed, 46, true)
    SetPedCombatAttributes(invisiblePed, 5, true)
    FreezeEntityPosition(invisiblePed, true)
    SetBlockingOfNonTemporaryEvents(invisiblePed, true)
    SetEntityAlpha(invisiblePed, 0, false)
    SetEntityCollision(invisiblePed, false, false)

    return ped, invisiblePed
end

local leaderboardGamerTags = {}

local function createGamerTag(ped, name, count, type)
    if ped and DoesEntityExist(ped) then
        leaderboardGamerTags[type] = CreateFakeMpGamerTag(
            ped,
            name .. '\n' .. count,
            false, false, '', 0
        )
        SetMpGamerTagsVisibleDistance(20)
    end
end

local function cleanupLeaderboard()
    for _, ped in pairs(leaderboardPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    leaderboardPeds = {}

    for _, invisiblePed in pairs(leaderboardInvisiblePeds) do
        if DoesEntityExist(invisiblePed) then
            DeleteEntity(invisiblePed)
        end
    end
    leaderboardInvisiblePeds = {}

    for _, gamerTag in pairs(leaderboardGamerTags) do
        if gamerTag then
            RemoveMpGamerTag(gamerTag)
        end
    end
    leaderboardGamerTags = {}
end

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

    if appearance.props then
        local propMapping = {
            { key = 'hats', index = 0 },
            { key = 'glasses', index = 1 },
            { key = 'ears', index = 2 },
            { key = 'watches', index = 6 },
            { key = 'bracelets', index = 7 },
        }

        for i = 1, #propMapping do
            local prop = propMapping[i]
            if appearance.props[prop.key] and appearance.props[prop.key] >= 0 then
                SetPedPropIndex(ped, prop.index, appearance.props[prop.key], 0, true)
            else
                ClearPedProp(ped, prop.index)
            end
        end
    end
end

local function createLeaderboard()
    cleanupLeaderboard()
    if not InZone then return end
    if not ensureModelLoaded(LEADERBOARD_MODEL) then return end
    if not ensureAnimDictLoaded(LEADERBOARD_ANIM_DICT) then return end

    CreateThread(function()
        for type, config in pairs(Config.Leaderboard) do
            if not InZone then return end
            local playerData = leaderboardData[type][1]
            if playerData then
                local ped, invisiblePed = createLeaderboardPed(
                    config.coords,
                    config.coords.w,
                    LEADERBOARD_MODEL,
                    LEADERBOARD_ANIM_DICT,
                    LEADERBOARD_ANIM_NAME
                )

                leaderboardPeds[type] = ped
                leaderboardInvisiblePeds[type] = invisiblePed

                createGamerTag(invisiblePed, playerData.name,
                    type == 'kills' and playerData.kills .. ' KILLS' or
                    playerData.deaths .. ' DEATHS', type)

                lib.callback('enty_framework:server:requestAppearance', false,
                    function(appearanceData)
                        if not InZone or not DoesEntityExist(ped) then return end
                        if appearanceData then
                            CreateThread(function()
                                Wait(100)
                                if not InZone or not DoesEntityExist(ped) then return end
                                applyAppearanceToPed(appearanceData, ped)
                            end)
                        end
                    end, playerData.license)

                Wait(50)
            end
        end
    end)
end

local function onLeaderboardsUpdated()
    local data = GlobalState.leaderboards
    if data then
        leaderboardData = data
        if InZone then
            createLeaderboard()
        end
    end
end

AddStateBagChangeHandler('leaderboards', '', onLeaderboardsUpdated)

RegisterNetEvent('enty_framework:client:zoneEntered', function()
    InZone = true
    SetTimeout(0, onLeaderboardsUpdated)
end)

RegisterNetEvent('enty_framework:client:zoneExited', function()
    InZone = false
    cleanupLeaderboard()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= cache.resource then return end
    cleanupLeaderboard()
end)

CreateThread(function()
    ensureModelLoaded(LEADERBOARD_MODEL)
    ensureAnimDictLoaded(LEADERBOARD_ANIM_DICT)
end)
