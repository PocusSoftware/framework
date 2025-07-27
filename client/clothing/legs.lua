local function legsClothingMenu()
    local legsOptions = {}
    for i = 0, Clothing.GetDrawableCount(Clothing.Components.LEGS) - 1, 1 do
        table.insert(legsOptions, {
            label = i,
            value = i,
        })
    end

    local data = {
        id = 'legs_clothing_menu',
        title = 'Legs Clothing',
        position = 'top-left',

        onSelected = function(selected, scrollIndex, args)
            print(('Legs menu selected: %s'):format(selected))
        end,
        onSideScroll = function(selected, scrollIndex, args)
            local currentComponent = Clothing.GetCurrentComponent(Clothing
                .Components.LEGS)
            SetPedComponentVariation(PlayerPedId(), Clothing.Components.LEGS,
                scrollIndex, currentComponent.texture, currentComponent.palette)
        end,
        options = {
            {
                label = 'Go Back',
                description = 'Go back to the main page',
            },
            {
                label = 'Legs',
                values = legsOptions,
                defaultIndex = Clothing.GetCurrentComponent(Clothing.Components
                    .LEGS).drawable,
            },
        },
    }
    return data
end

return legsClothingMenu
