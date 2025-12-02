function ShowMenu(menuData, cb)
    lib.registerMenu(menuData, cb)
    lib.showMenu(menuData.id)
end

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
        body = {
            torso = GetPedDrawableVariation(playerPed, 3),
            legs = GetPedDrawableVariation(playerPed, 4),
            bags = GetPedDrawableVariation(playerPed, 5),
            shoes = GetPedDrawableVariation(playerPed, 6),
            accessories = GetPedDrawableVariation(playerPed, 7),
            undershirt = GetPedDrawableVariation(playerPed, 8),
            bodyArmor = GetPedDrawableVariation(playerPed, 9),
            decals = GetPedDrawableVariation(playerPed, 10),
            tops = GetPedDrawableVariation(playerPed, 11),
        },
        props = {
            hats = GetPedPropIndex(playerPed, 0),
            glasses = GetPedPropIndex(playerPed, 1),
            ears = GetPedPropIndex(playerPed, 2),
            watches = GetPedPropIndex(playerPed, 6),
            bracelets = GetPedPropIndex(playerPed, 7),
        },
    }
    return currentAppearance
end

local function applyAppearance(appearance)
    local playerPed = PlayerPedId()
    print('Applying appearance to player:', playerPed)
    print('Appearance structure:', json.encode(appearance))

    if appearance.hair then
        print('Applying hair:', appearance.hair.style, appearance.hair.color,
            appearance.hair.highlights)
        SetPedHeadBlendData(playerPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        SetPedComponentVariation(playerPed, 2, appearance.hair.style, 0, 0)
        SetPedHairColor(playerPed, appearance.hair.color,
            appearance.hair.highlights)
    end

    if appearance.body then
        print('Applying body components...')
        SetPedComponentVariation(playerPed, 3, appearance.body.torso, 0, 0)
        SetPedComponentVariation(playerPed, 4, appearance.body.legs, 0, 0)
        SetPedComponentVariation(playerPed, 5, appearance.body.bags, 0, 0)
        SetPedComponentVariation(playerPed, 6, appearance.body.shoes, 0, 0)
        SetPedComponentVariation(playerPed, 7, appearance.body.accessories, 0, 0)
        SetPedComponentVariation(playerPed, 8, appearance.body.undershirt, 0, 0)
        SetPedComponentVariation(playerPed, 9, appearance.body.bodyArmor, 0, 0)
        SetPedComponentVariation(playerPed, 10, appearance.body.decals, 0, 0)
        SetPedComponentVariation(playerPed, 11, appearance.body.tops, 0, 0)
    end

    if appearance.props then
        print('Applying props...')
        if appearance.props.hats >= 0 then
            SetPedPropIndex(playerPed, 0, appearance.props.hats, 0, true)
        else
            ClearPedProp(playerPed, 0)
        end

        if appearance.props.glasses >= 0 then
            SetPedPropIndex(playerPed, 1, appearance.props.glasses, 0, true)
        else
            ClearPedProp(playerPed, 1)
        end

        if appearance.props.ears >= 0 then
            SetPedPropIndex(playerPed, 2, appearance.props.ears, 0, true)
        else
            ClearPedProp(playerPed, 2)
        end

        if appearance.props.watches >= 0 then
            SetPedPropIndex(playerPed, 6, appearance.props.watches, 0, true)
        else
            ClearPedProp(playerPed, 6)
        end

        if appearance.props.bracelets >= 0 then
            SetPedPropIndex(playerPed, 7, appearance.props.bracelets, 0, true)
        else
            ClearPedProp(playerPed, 7)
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
