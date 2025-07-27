local InZone = false
local leaderboardData = {
    kills = {},
    deaths = {},
}

local leaderboardConfig = {
    kills = {
        coords = vec3(954.9576, -3076.6150, 340.4130),
        heading = 276.3727,
        title = 'TOP KILLS',
        color = { r = 255, g = 215, b = 0, a = 255 },
    },
    deaths = {
        coords = vec3(957.0828, -3069.3525, 340.4130),
        heading = 228.8048,
        title = 'TOP DEATHS',
        color = { r = 255, g = 0, b = 0, a = 255 },
    },
}

local leaderboardPeds = {}
local leaderboardInvisiblePeds = {}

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
        RequestAnimDict(animDict)
        while not HasAnimDictLoaded(animDict) do
            Wait(0)
        end
        TaskPlayAnim(ped, animDict, animName, 8.0, -8.0, -1, 1, 0, false, false,
            false)
    end

    -- Create invisible ped for gamer tag positioning
    local invisiblePed = CreatePed(4, model, coords.x, coords.y, coords.z - 2.0,
        ing,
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

local function updateLeaderboards()
    local data = lib.callback.await('enty_framework:server:getLeaderboards',
        false)
    if data then
        leaderboardData = data
    end
end

local function cleanupLeaderboard()
    for type, ped in pairs(leaderboardPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    leaderboardPeds = {}

    for type, invisiblePed in pairs(leaderboardInvisiblePeds) do
        if DoesEntityExist(invisiblePed) then
            DeleteEntity(invisiblePed)
        end
    end
    leaderboardInvisiblePeds = {}

    for type, gamerTag in pairs(leaderboardGamerTags) do
        if gamerTag then
            RemoveMpGamerTag(gamerTag)
        end
    end
    leaderboardGamerTags = {}
end

local function applyAppearanceToPed(appearance, ped)
    if not appearance or not ped then
        print('Invalid appearance or ped for applyAppearanceToPed')
        return
    end

    print('Applying appearance to leaderboard ped:', ped)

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
        if appearance.props.hats >= 0 then
            SetPedPropIndex(ped, 0, appearance.props.hats, 0, true)
        else
            ClearPedProp(ped, 0)
        end

        if appearance.props.glasses >= 0 then
            SetPedPropIndex(ped, 1, appearance.props.glasses, 0, true)
        else
            ClearPedProp(ped, 1)
        end

        if appearance.props.ears >= 0 then
            SetPedPropIndex(ped, 2, appearance.props.ears, 0, true)
        else
            ClearPedProp(ped, 2)
        end

        if appearance.props.watches >= 0 then
            SetPedPropIndex(ped, 6, appearance.props.watches, 0, true)
        else
            ClearPedProp(ped, 6)
        end

        if appearance.props.bracelets >= 0 then
            SetPedPropIndex(ped, 7, appearance.props.bracelets, 0, true)
        else
            ClearPedProp(ped, 7)
        end
    end

    print('Appearance application complete for leaderboard ped:', ped)
end

local function createLeaderboard()
    cleanupLeaderboard()
    if not InZone then return end
    for type, config in pairs(leaderboardConfig) do
        local playerData = leaderboardData[type][1]
        if playerData then
            print('Creating leaderboard for', type, 'player:', playerData.name,
                'license:', playerData.license)
            local appearanceData = lib.callback.await(
                'enty_framework:server:requestAppearance', false,
                playerData.license)
            print('Appearance data received for', playerData.name, ':',
                appearanceData)

            local ped, invisiblePed = createLeaderboardPed(
                config.coords,
                config.heading,
                `mp_m_freemode_01`,
                'amb@world_human_cheering@male_a',
                'base'
            )

            if appearanceData then
                applyAppearanceToPed(appearanceData, ped)
            else
                print('No appearance data for', playerData.name)
            end

            leaderboardPeds[type] = ped
            leaderboardInvisiblePeds[type] = invisiblePed

            createGamerTag(invisiblePed, playerData.name,
                type == 'kills' and playerData.kills .. ' KILLS' or
                playerData.deaths .. ' DEATHS', type)
        end
    end
end



CreateThread(function()
    Wait(1000)
    updateLeaderboards()
    createLeaderboard()

    while true do
        Wait(30000)
        updateLeaderboards()
        if InZone then
            createLeaderboard()
        end
    end
end)

RegisterNetEvent('enty_framework:client:zoneEntered', function()
    InZone = true
    updateLeaderboards()
    createLeaderboard()
end)

RegisterNetEvent('enty_framework:client:zoneExited', function()
    InZone = false
    updateLeaderboards()
    cleanupLeaderboard()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        cleanupLeaderboard()
    end
end)
