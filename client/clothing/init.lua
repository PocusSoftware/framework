local BODY_COMPONENTS = {
    torso = 3,
    legs = 4,
    bags = 5,
    shoes = 6,
    accessories = 7,
    undershirt = 8,
    bodyArmor = 9,
    decals = 10,
    tops = 11,
}

local PROP_SLOTS = {
    hats = 0,
    glasses = 1,
    ears = 2,
    watches = 6,
    bracelets = 7,
}

local function initializeAppearance()
    local playerPed = PlayerPedId()
    local currentAppearance = {
        face = {
            shape = GetPedHeadBlendData(playerPed),
            features = {},
            overlays = {},
        },
        hair = {
            style = GetPedDrawableVariation(playerPed, 2),
            color = GetPedHairColor(playerPed),
            highlights = GetPedHairHighlightColor(playerPed),
        },
        body = {},
        props = {},
    }

    for name, id in pairs(BODY_COMPONENTS) do
        currentAppearance.body[name] = GetPedDrawableVariation(playerPed, id)
    end

    for name, id in pairs(PROP_SLOTS) do
        currentAppearance.props[name] = GetPedPropIndex(playerPed, id)
    end

    return currentAppearance
end

local function applyAppearance(appearance)
    local playerPed = PlayerPedId()
    print('Applying appearance to player:', playerPed)
    print('Appearance structure:', json.encode(appearance))

    local hair = appearance.hair
    if hair then
        print('Applying hair:', hair.style, hair.color, hair.highlights)
        SetPedHeadBlendData(playerPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        SetPedComponentVariation(playerPed, 2, hair.style, 0, 0)
        SetPedHairColor(playerPed, hair.color, hair.highlights)
    end

    local body = appearance.body
    if body then
        print('Applying body components...')
        for name, id in pairs(BODY_COMPONENTS) do
            local component = body[name]
            if component then
                SetPedComponentVariation(playerPed, id, component, 0, 0)
            end
        end
    end

    local props = appearance.props
    if props then
        print('Applying props...')
        for name, id in pairs(PROP_SLOTS) do
            local prop = props[name]
            if prop and prop >= 0 then
                SetPedPropIndex(playerPed, id, prop, 0, true)
            else
                ClearPedProp(playerPed, id)
            end
        end
    end

    print('Appearance application complete')
end
CreateThread(function()
    local appearance = lib.callback.await('enty_framework:server:getAppearance')
    if not appearance then
        local currentAppearance = initializeAppearance()
        applyAppearance(currentAppearance)
    else
        applyAppearance(appearance)
    end
end)

RegisterNetEvent('enty_framework:client:playerSpawned', function()
    local appearance = lib.callback.await('enty_framework:server:getAppearance')
    if not appearance then
        local currentAppearance = initializeAppearance()
        applyAppearance(currentAppearance)
    else
        applyAppearance(appearance)
    end
end)

-- kill all idle animations
-- https://discord.com/channels/192358910387159041/1219992387833561119/1378539475960991825
--[[ CreateThread(function()
    while true do
        SetIkTarget(PlayerPedId(), 1, PlayerPedId(), 12844, 0.0, 0.0, 0.0, 0, -1, -1) -- Kill head to cam heading movement
        ForcePedMotionState(PlayerPedId(), `MotionState_None`, false, 1, true)
        Wait(0)
    end
end) ]]
