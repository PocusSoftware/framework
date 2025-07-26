local currentAppearance = {}
local isMenuOpen = false

local function initializeAppearance()
    local playerPed = PlayerPedId()
    currentAppearance = {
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
end

local function applyAppearance(appearance)
    local playerPed = PlayerPedId()

    if appearance.hair then
        SetPedHeadBlendData(playerPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        SetPedComponentVariation(playerPed, 2, appearance.hair.style, 0, 0)
        SetPedHairColor(playerPed, appearance.hair.color,
            appearance.hair.highlights)
    end

    if appearance.body then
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
end

local function ShowMenu(menuData, cb)
    lib.registerMenu(menuData, cb)
    lib.showMenu(menuData.id)
end

local function hairStylesMenu()
    local hairstyle = {}
    for i = 1, Clothing.GetDrawableCount(Clothing.Components.HAIR), 1 do
        table.insert(hairstyle, {
            label = i,
            value = i,
        })
    end
    local hairColors = {}
    for t = 0, GetNumHairColors() - 1 do
        table.insert(hairColors, {
            label = 'Color ' .. t,
            value = t,
        })
    end
    local data = {
        id = 'hair_menu',
        title = 'Hair Styling',
        position = 'top-left',
        onSideScroll = function(selected, scrollIndex, args)
            local currentHair = Clothing.GetCurrentComponent(Clothing.Components
                .HAIR)

            if selected == 2 then
                SetPedComponentVariation(PlayerPedId(), Clothing.Components.HAIR,
                    scrollIndex, currentHair.texture, currentHair.palette)
            elseif selected == 3 then
                SetPedHeadBlendData(PlayerPedId(), 0, 0, 0, 0, 0, 0, 0, 0, 0,
                    e)
                SetPedHairColor(PlayerPedId(),
                    hairColors[scrollIndex or 1].value,
                    GetPedHairHighlightColor(ped))
            end
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Hair Style',
                values = hairstyle,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .HAIR).drawable,
            },
            {
                label = 'Hair Color',
                values = hairColors,
                defaultIndex = GetPedHairColor(cache.ped) > 0 or 1,
            },
        },
    }
    return data
end

RegisterCommand('hair', function()
    ShowMenu(hairStylesMenu(), function()
        print('test')
    end)
end, false)

-- Initialize when resource starts
CreateThread(function()
    Wait(1000)
    local appearance = lib.callback.await('enty_framework:server:getAppearance')
    if not appearance then
        initializeAppearance()
    else
        applyAppearance(appearance)
    end
end)
