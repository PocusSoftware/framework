local function torsoClothingMenu()
    local torsoOptions = {}
    for i = 0, Clothing.GetDrawableCount(Clothing.Components.TORSO) - 1, 1 do
        table.insert(torsoOptions, {
            label = i,
            value = i,
        })
    end

    local data = {
        id = 'torso_clothing_menu',
        title = 'Torso Clothing',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Torso menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local currentComponent = Clothing.GetCurrentComponent(Clothing
                .Components.TORSO)
            SetPedComponentVariation(PlayerPedId(), Clothing.Components.TORSO,
                scrollIndex, currentComponent.texture, currentComponent.palette)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Torso',
                values = torsoOptions,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .TORSO).drawable,
            },
        },
    }
    return data
end

return torsoClothingMenu
